// Membaca nilai dari JSON server dan dari isian pengguna.

/// Angka dari JSON. Dashboard mengirim angka JSON, sedangkan aktivitas
/// mengirim string desimal seperti "12.50"; keduanya diterima.
double parseJsonNumber(Object? value) => switch (value) {
  final num number => number.toDouble(),
  final String text => double.parse(text),
  _ => throw const FormatException('Angka tidak valid.'),
};

/// Tanggal `YYYY-MM-DD` dari JSON.
DateTime parseJsonDate(Object? value) => DateTime.parse(value as String);

/// Ubah teks seperti "12,5" atau "12.5" menjadi angka, atau `null` jika salah.
double? parseQuantity(String text) {
  final value = text.trim();
  if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(value)) return null;
  return double.parse(value.replaceAll(',', '.'));
}

/// Validasi kolom jumlah. Aturannya sama dengan DecimalField di server
/// (lebih dari nol, maksimal dua angka di belakang koma).
///
/// Mengembalikan pesan galat, atau `null` jika isian benar.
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
