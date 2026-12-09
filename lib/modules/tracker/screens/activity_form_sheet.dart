import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../models/activity.dart';
import '../models/activity_type.dart';
import '../services/tracker_api.dart';
import '../utils/format.dart';
import '../utils/parse.dart';
import '../utils/theme.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/form/date_field.dart';
import '../widgets/form/estimate_box.dart';
import '../widgets/form/form_style.dart';
import '../widgets/form/quantity_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/tracker_chip.dart';

/// Hasil sheet: aktivitas yang disimpan, atau yang diminta untuk dihapus.
typedef ActivitySheetResult = ({Activity activity, bool deleted});

/// Membuka sheet "Catat aktivitas", atau "Ubah aktivitas" jika [editing] diisi.
///
/// Mengembalikan hasilnya, atau `null` jika sheet ditutup. Sheet ini tidak
/// menghapus sendiri; pemanggil yang menghapus agar tiap layar bisa
/// menyediakan "Urungkan".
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

/// Form aktivitas: kategori, jenis, jumlah, tanggal, catatan, dan perkiraan
/// emisi yang diperbarui otomatis.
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
  // ---- Isian form ----------------------------------------------------------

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

  // ---- Perkiraan emisi -----------------------------------------------------

  /// Perkiraan diminta setelah pengguna berhenti mengetik sebentar.
  static const _estimateDelay = Duration(milliseconds: 500);
  Timer? _estimateTimer;

  /// Naik tiap kali isian berubah, agar jawaban lama bisa diabaikan.
  int _estimateId = 0;

  /// Saat mengubah, emisi tersimpan tampil sampai isian diganti.
  late double? _estimate = widget.editing?.emissionKg;
  bool _estimating = false;
  String? _estimateError;

  // ---- Simpan --------------------------------------------------------------

  bool _saving = false;
  String? _saveError;

  bool get _isEditing => widget.editing != null;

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
      _type = category.types.first;
      // Satuan berubah, jadi angka lama tidak lagi berarti.
      _quantity.clear();
    });
    _scheduleEstimate();
  }

  void _selectType(ActivityType type) {
    setState(() => _type = type);
    _scheduleEstimate();
  }

  void _setQuantity(String text) {
    _quantity.text = text;
    _scheduleEstimate();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final oneYearAgo = DateTime(today.year - 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Aktivitas lama yang sedang diubah tetap bisa dipilih.
      firstDate: _date.isBefore(oneYearAgo) ? _date : oneYearAgo,
      lastDate: today,
      helpText: 'Tanggal aktivitas',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) setState(() => _date = picked);
  }

  /// Menjadwalkan permintaan perkiraan, atau mengosongkannya bila jumlahnya
  /// belum valid.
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

  @override
  Widget build(BuildContext context) {
    final category = _type.category;

    return Padding(
      // Geser form ke atas saat keyboard muncul.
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
                _titleRow(),
                const SizedBox(height: 18),
                _categoryPicker(category),
                // Listrik hanya punya satu jenis, jadi pilihan jenis disembunyikan.
                if (category != ActivityCategory.electricity) ...[
                  const SizedBox(height: 18),
                  _typePicker(category),
                ],
                const SizedBox(height: 18),
                _quantityAndDate(),
                if (_type.isMeat) ...[
                  const SizedBox(height: 10),
                  _meatPresets(),
                ],
                const SizedBox(height: 16),
                _noteField(),
                const SizedBox(height: 18),
                EstimateBox(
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
                      color: trackerDanger,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _saveButton(),
                if (widget.editing case final editing?) ...[
                  const SizedBox(height: 12),
                  _deleteButton(editing),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleRow() => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            _isEditing ? 'Ubah aktivitas' : 'Catat aktivitas',
            style: trackerHeading(24),
          ),
        ),
      ),
      IconButton.filled(
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Tutup',
        style: IconButton.styleFrom(
          backgroundColor: trackerSand,
          foregroundColor: trackerInk,
        ),
        icon: const Icon(Icons.close),
      ),
    ],
  );

  Widget _categoryPicker(ActivityCategory selected) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FormLabel('Kategori'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in ActivityCategory.values)
            TrackerChip(
              label: option.label,
              icon: option.icon,
              strong: true,
              selected: option == selected,
              onTap: () => _selectCategory(option),
            ),
        ],
      ),
    ],
  );

  /// "Jenis kendaraan" atau "Jenis daging".
  Widget _typePicker(ActivityCategory category) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FormLabel(
        category == ActivityCategory.food ? 'Jenis daging' : 'Jenis kendaraan',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in category.types)
            TrackerChip(
              label: option.label,
              icon: option.icon,
              selected: option == _type,
              onTap: () => _selectType(option),
            ),
        ],
      ),
    ],
  );

  /// Kolom jumlah dan tanggal berdampingan, lalu petunjuk selebar sheet
  /// agar tidak terpotong.
  Widget _quantityAndDate() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: QuantityField(
              controller: _quantity,
              type: _type,
              onChanged: (_) => _scheduleEstimate(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ActivityDateField(date: _date, onTap: _pickDate),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        QuantityFieldText.of(_type).helper,
        style: const TextStyle(fontSize: 12, height: 1.4, color: trackerMuted),
      ),
    ],
  );

  /// Pilihan cepat berat daging: 100, 150, atau 200 g.
  Widget _meatPresets() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final grams in const [100, 150, 200])
        TrackerChip(
          label: '$grams g',
          selected: parseQuantity(_quantity.text) == grams,
          onTap: () => _setQuantity('$grams'),
        ),
    ],
  );

  Widget _noteField() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FormLabel('Catatan (opsional)'),
      TextFormField(
        controller: _note,
        style: const TextStyle(fontFamily: 'Figtree', fontSize: 15),
        maxLength: 255,
        textCapitalization: TextCapitalization.sentences,
        decoration: trackerInputDecoration(hint: 'Contoh: perjalanan ke kampus')
            .copyWith(counterText: ''),
      ),
    ],
  );

  Widget _saveButton() {
    final String label;
    if (_saving) {
      label = 'Menyimpan…';
    } else if (_isEditing) {
      label = 'Simpan perubahan';
    } else {
      label = 'Simpan aktivitas';
    }
    return TrackerPrimaryButton(
      label: label,
      expand: true,
      onPressed: _saving ? null : _save,
    );
  }

  Widget _deleteButton(Activity editing) => OutlinedButton.icon(
    onPressed: _saving ? null : () => _delete(editing),
    icon: const Icon(Icons.delete_outline, size: 20),
    label: const Text('Hapus aktivitas'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(49),
      foregroundColor: trackerDanger,
      side: const BorderSide(color: trackerDanger, width: 2),
      textStyle: const TextStyle(
        fontFamily: 'Figtree',
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
