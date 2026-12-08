import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import 'tracker_api.dart';
import 'tracker_models.dart';
import 'tracker_style.dart';
import 'tracker_widgets.dart';

const _danger = Color(0xFFA9231D);

/// Hasil sheet: aktivitas yang disimpan, atau yang diminta untuk dihapus.
typedef ActivitySheetResult = ({Activity activity, bool deleted});

/// Membuka sheet "Catat aktivitas", atau "Ubah aktivitas" jika [editing] diisi.
///
/// Mengembalikan hasilnya, atau `null` jika sheet ditutup. Penghapusan
/// dikerjakan pemanggil agar tiap layar bisa menyediakan "Urungkan".
Future<ActivitySheetResult?> showActivitySheet(
  BuildContext context, {
  required TrackerApi api,
  ActivityType initialType = ActivityType.carTravel,
  Activity? editing,
}) => showModalBottomSheet<ActivitySheetResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: trackerPaper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) =>
      ActivitySheet(api: api, initialType: initialType, editing: editing),
);

/// Ubah teks seperti "12,5" atau "12.5" menjadi angka, atau `null` jika salah.
double? parseQuantity(String text) {
  final value = text.trim();
  if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(value)) return null;
  return double.parse(value.replaceAll(',', '.'));
}

/// Validasi kuantitas sesuai DecimalField server (maks. 2 desimal).
String? validateQuantity(String? text) {
  final value = text?.trim() ?? '';
  if (value.isEmpty) return 'Isi jumlahnya dulu.';
  final quantity = parseQuantity(value);
  if (quantity == null) return 'Masukkan angka, misalnya 12,5.';
  if (quantity <= 0) return 'Jumlah harus lebih dari nol.';
  if (RegExp(r'[.,]\d{3,}$').hasMatch(value)) {
    return 'Maksimal dua angka di belakang koma.';
  }
  if (quantity >= 100000000) return 'Jumlahnya terlalu besar.';
  return null;
}

/// Pilihan jenis untuk tiap kategori. Listrik tidak punya pilihan jenis.
const _typesByCategory = {
  ActivityCategory.transport: [ActivityType.carTravel],
  ActivityCategory.electricity: [ActivityType.electricity],
  ActivityCategory.food: [ActivityType.chicken, ActivityType.beef],
};

class ActivitySheet extends StatefulWidget {
  const ActivitySheet({
    super.key,
    required this.api,
    this.initialType = ActivityType.carTravel,
    this.editing,
  });

  final TrackerApi api;
  final ActivityType initialType;

  /// Aktivitas yang sedang diubah; `null` untuk aktivitas baru.
  final Activity? editing;

  @override
  State<ActivitySheet> createState() => _ActivitySheetState();
}

class _ActivitySheetState extends State<ActivitySheet> {
  final _form = GlobalKey<FormState>();
  late final _quantity = TextEditingController(
    text: switch (widget.editing) {
      final editing? => formatQuantity(editing.quantity),
      null => '',
    },
  );
  late final _note = TextEditingController(text: widget.editing?.description);
  late ActivityType _type = widget.editing?.type ?? widget.initialType;
  late DateTime _date =
      widget.editing?.date ?? DateUtils.dateOnly(DateTime.now());
  bool _saving = false;
  String? _saveError;

  // Perkiraan emisi diminta setelah pengguna berhenti mengetik sebentar.
  static const _estimateDelay = Duration(milliseconds: 500);
  Timer? _estimateTimer;
  int _estimateId = 0;
  // Saat mengubah, emisi tersimpan tampil sampai isian diganti.
  late double? _estimate = widget.editing?.emissionKg;
  bool _estimating = false;
  String? _estimateError;

  @override
  void dispose() {
    _estimateTimer?.cancel();
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  void _selectCategory(ActivityCategory category) {
    if (category == _type.category) return;
    setState(() {
      _type = _typesByCategory[category]!.first;
      // Satuan berubah, jadi angka lama tidak lagi berarti.
      _quantity.clear();
    });
    _scheduleEstimate();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final input = ActivityInput(
      type: _type,
      quantity: parseQuantity(_quantity.text)!,
      date: _date,
      description: _note.text,
    );
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final editing = widget.editing;
      final saved = editing == null
          ? await widget.api.create(input)
          : await widget.api.update(editing.id, input);
      if (mounted) {
        Navigator.of(context).pop((activity: saved, deleted: false));
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      // Sesi berakhir: tutup sheet, halaman Tracker meminta masuk lagi.
      if (error.statusCode == 401) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _saving = false;
        _saveError = error.message;
      });
    }
  }

  Future<void> _delete(Activity activity) async {
    if (!await confirmDeleteActivity(context, activity) || !mounted) return;
    Navigator.of(context).pop((activity: activity, deleted: true));
  }

  void _selectType(ActivityType type) {
    setState(() => _type = type);
    _scheduleEstimate();
  }

  void _scheduleEstimate() {
    _estimateTimer?.cancel();
    final id = ++_estimateId;
    final text = _quantity.text;
    final quantity = validateQuantity(text) == null
        ? parseQuantity(text)
        : null;
    if (quantity == null) {
      setState(() {
        _estimate = null;
        _estimating = false;
        _estimateError = null;
      });
      return;
    }
    setState(() {
      _estimating = true;
      _estimateError = null;
    });
    _estimateTimer = Timer(
      _estimateDelay,
      () => _fetchEstimate(id, _type, quantity),
    );
  }

  Future<void> _fetchEstimate(
    int id,
    ActivityType type,
    double quantity,
  ) async {
    try {
      final kg = await widget.api.estimate(
        ActivityInput(type: type, quantity: quantity, date: _date),
      );
      // Abaikan jawaban lama bila isian sudah berubah lagi.
      if (!mounted || id != _estimateId) return;
      setState(() {
        _estimate = kg;
        _estimating = false;
      });
    } on ApiException catch (error) {
      if (!mounted || id != _estimateId) return;
      setState(() {
        _estimate = null;
        _estimating = false;
        _estimateError = error.message;
      });
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.isBefore(DateTime(today.year - 1))
          ? _date
          : DateTime(today.year - 1),
      lastDate: today,
      helpText: 'Tanggal aktivitas',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final category = _type.category;
    final types = _typesByCategory[category]!;
    final field = _QuantityCopy.of(_type);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Figtree', color: trackerInk),
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.editing == null
                              ? 'Catat aktivitas'
                              : 'Ubah aktivitas',
                          style: trackerHeading(24),
                        ),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup',
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFE6DCC6),
                        foregroundColor: trackerInk,
                      ),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const _Label('Kategori'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in ActivityCategory.values)
                      TrackerChip(
                        label: option.label,
                        icon: option.icon,
                        strong: true,
                        selected: option == category,
                        onTap: () => _selectCategory(option),
                      ),
                  ],
                ),
                if (types.length > 1 ||
                    category == ActivityCategory.transport) ...[
                  const SizedBox(height: 18),
                  _Label(
                    category == ActivityCategory.food
                        ? 'Jenis daging'
                        : 'Jenis kendaraan',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in types)
                        TrackerChip(
                          label: option.label,
                          icon: option.icon,
                          selected: option == _type,
                          onTap: () => _selectType(option),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _QuantityField(
                        controller: _quantity,
                        copy: field,
                        unit: _type.unit,
                        // Chip berat daging dan perkiraan ikut diperbarui.
                        onChanged: (_) => _scheduleEstimate(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DateField(date: _date, onTap: _pickDate),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Petunjuk dibuat selebar sheet agar tidak terpotong.
                Text(
                  field.helper,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: trackerMuted,
                  ),
                ),
                if (_type.isMeat) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final grams in const [100, 150, 200])
                        TrackerChip(
                          label: '$grams g',
                          selected: parseQuantity(_quantity.text) == grams,
                          onTap: () {
                            _quantity.text = '$grams';
                            _scheduleEstimate();
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                const _Label('Catatan (opsional)'),
                TextFormField(
                  controller: _note,
                  style: const TextStyle(fontFamily: 'Figtree', fontSize: 15),
                  maxLength: 255,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    hint: 'Contoh: perjalanan ke kampus',
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 18),
                _EstimateBox(
                  estimate: _estimate,
                  estimating: _estimating,
                  error: _estimateError,
                ),
                if (_saveError case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: _danger,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TrackerPrimaryButton(
                  label: _saving
                      ? 'Menyimpan…'
                      : widget.editing == null
                      ? 'Simpan aktivitas'
                      : 'Simpan perubahan',
                  expand: true,
                  onPressed: _saving ? null : _save,
                ),
                if (widget.editing case final editing?) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _delete(editing),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: const Text('Hapus aktivitas'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(49),
                      foregroundColor: _danger,
                      side: const BorderSide(color: _danger, width: 2),
                      textStyle: const TextStyle(
                        fontFamily: 'Figtree',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Teks label, petunjuk, dan contoh untuk kolom jumlah per jenis aktivitas.
class _QuantityCopy {
  const _QuantityCopy(this.label, this.hint, this.helper);

  final String label;
  final String hint;
  final String helper;

  static _QuantityCopy of(ActivityType type) => switch (type) {
    ActivityType.carTravel => const _QuantityCopy(
      'Jarak tempuh',
      'Misalnya 12,5',
      'Perkiraan juga boleh.',
    ),
    ActivityType.electricity => const _QuantityCopy(
      'Pemakaian listrik',
      'Misalnya 3,5',
      'Lihat meteran, atau daya (kW) × jam pemakaian.',
    ),
    ActivityType.chicken || ActivityType.beef => const _QuantityCopy(
      'Berat daging mentah',
      'Misalnya 150',
      'Perkiraan berat mentah, bukan berat seluruh hidangan.',
    ),
  };
}

InputDecoration _inputDecoration({String? hint, String? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontFamily: 'Figtree', color: trackerMuted),
    suffixText: suffix,
    suffixStyle: const TextStyle(
      fontFamily: 'Figtree',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: trackerInk,
    ),
    isDense: true,
    filled: true,
    fillColor: trackerPaper,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    enabledBorder: border(const Color(0xFF8A7D60)),
    focusedBorder: border(trackerInk, 2),
    errorBorder: border(_danger),
    focusedErrorBorder: border(_danger, 2),
    errorStyle: const TextStyle(
      fontFamily: 'Figtree',
      color: _danger,
      fontSize: 12,
    ),
    errorMaxLines: 2,
    helperMaxLines: 2,
    helperStyle: const TextStyle(
      fontFamily: 'Figtree',
      color: trackerMuted,
      fontSize: 12,
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.copy,
    required this.unit,
    required this.onChanged,
  });

  final TextEditingController controller;
  final _QuantityCopy copy;
  final String unit;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: _Label(copy.label)),
      Semantics(
        label: '${copy.label} dalam $unit',
        child: TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          validator: validateQuantity,
          onChanged: onChanged,
          style: const TextStyle(fontFamily: 'Figtree', fontSize: 15),
          decoration: _inputDecoration(hint: copy.hint, suffix: unit),
        ),
      ),
    ],
  );
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  String get _label {
    final today = DateUtils.dateOnly(DateTime.now());
    if (date == today) return 'Hari ini';
    if (date == today.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${formatShortDate(date)} ${date.year}';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ExcludeSemantics(child: _Label('Tanggal')),
      Semantics(
        button: true,
        label: 'Tanggal aktivitas, $_label',
        excludeSemantics: true,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: trackerInk,
            backgroundColor: trackerPaper,
            side: const BorderSide(color: Color(0xFF8A7D60)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _label,
                  style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const Icon(Icons.expand_more, size: 20),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Kotak "Perkiraan emisi" yang diperbarui saat isian berubah.
class _EstimateBox extends StatelessWidget {
  const _EstimateBox({
    required this.estimate,
    required this.estimating,
    required this.error,
  });

  final double? estimate;
  final bool estimating;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final estimate = this.estimate;
    final error = this.error;
    final Widget content;
    if (estimating) {
      content = const Row(
        children: [
          SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: trackerGreen,
            ),
          ),
          SizedBox(width: 8),
          Text('Menghitung…', style: TextStyle(fontSize: 14)),
        ],
      );
    } else if (error != null) {
      content = Text(
        error,
        style: const TextStyle(fontSize: 13, height: 1.4, color: _danger),
      );
    } else if (estimate != null) {
      content = Text(
        '${formatKg(estimate)} kg CO₂e',
        style: trackerHeading(20),
      );
    } else {
      content = const Text(
        'Isi jumlah untuk melihat perkiraan.',
        style: TextStyle(fontSize: 13, color: trackerMuted),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
        decoration: BoxDecoration(
          color: error == null
              ? const Color(0xFFDCEBD6)
              : const Color(0xFFF8E1DD),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perkiraan emisi',
                    style: TextStyle(fontSize: 11, color: trackerMuted),
                  ),
                  const SizedBox(height: 4),
                  content,
                ],
              ),
            ),
            if (estimate != null && !estimating) ...[
              const SizedBox(width: 8),
              EmissionBadge(EmissionLevel.of(estimate)),
            ],
          ],
        ),
      ),
    );
  }
}
