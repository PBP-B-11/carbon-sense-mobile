import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/activity_type.dart';
import '../../utils/parse.dart';
import 'form_style.dart';

/// Teks kolom jumlah untuk tiap jenis aktivitas.
class QuantityFieldText {
  const QuantityFieldText(this.label, this.hint, this.helper);

  /// Label di atas kolom, misalnya "Jarak tempuh".
  final String label;

  /// Contoh di dalam kolom kosong, misalnya "Misalnya 12,5".
  final String hint;

  /// Petunjuk di bawah kolom.
  final String helper;

  static QuantityFieldText of(ActivityType type) => switch (type) {
    ActivityType.carTravel => const QuantityFieldText(
      'Jarak tempuh',
      'Misalnya 12,5',
      'Perkiraan juga boleh.',
    ),
    ActivityType.electricity => const QuantityFieldText(
      'Pemakaian listrik',
      'Misalnya 3,5',
      'Lihat meteran, atau daya (kW) × jam pemakaian.',
    ),
    ActivityType.chicken || ActivityType.beef => const QuantityFieldText(
      'Berat daging mentah',
      'Misalnya 150',
      'Perkiraan berat mentah, bukan berat seluruh hidangan.',
    ),
  };
}

/// Kolom angka dengan satuan (km, kWh, atau g) di kanan.
///
/// Hanya angka, titik, dan koma yang bisa diketik; isiannya diperiksa
/// dengan [validateQuantity].
class QuantityField extends StatelessWidget {
  const QuantityField({
    super.key,
    required this.controller,
    required this.type,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ActivityType type;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = QuantityFieldText.of(type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pembaca layar membaca label lengkap dari Semantics di bawah.
        ExcludeSemantics(child: FormLabel(text.label)),
        Semantics(
          label: '${text.label} dalam ${type.unit}',
          child: TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            validator: validateQuantity,
            onChanged: onChanged,
            style: const TextStyle(fontFamily: 'Figtree', fontSize: 15),
            decoration: trackerInputDecoration(
              hint: text.hint,
              suffix: type.unit,
            ),
          ),
        ),
      ],
    );
  }
}
