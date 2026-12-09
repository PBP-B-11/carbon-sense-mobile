import 'package:flutter/material.dart';

// Warna, ukuran, dan gaya teks Carbon Tracker. Warnanya mengikuti design
// system Carbon Sense (sama dengan modul Profil).

/// Teks utama, garis tebal, dan bayangan tombol.
const trackerInk = Color(0xFF14301F);

/// Latar kartu dan sheet.
const trackerPaper = Color(0xFFFFFAF0);

/// Latar layar riwayat.
const trackerCream = Color(0xFFF1E9D8);

/// Teks sekunder, misalnya tanggal dan petunjuk.
const trackerMuted = Color(0xFF55604F);

/// Garis tipis kartu dan pemisah baris.
const trackerLine = Color(0xFFDCCFB4);

/// Latar pil kecil dan batang grafik yang kosong.
const trackerSand = Color(0xFFE6DCC6);

/// Hijau muda untuk latar ikon.
const trackerMint = Color(0xFFE1EEDC);

/// Warna aksi utama.
const trackerGreen = Color(0xFF2C7A4B);

/// Hijau tua untuk kartu "Sumber terbesar" dan snackbar.
const trackerForest = Color(0xFF1A3F2A);

/// Warna sorotan, misalnya chip terpilih.
const trackerLime = Color(0xFFD3E86A);

/// Tombol hapus dan pesan galat.
const trackerDanger = Color(0xFFA9231D);

/// Garis kartu galat.
const trackerDangerLine = Color(0xFFF5B7AD);

/// Garis kolom isian pada form.
const trackerFieldBorder = Color(0xFF8A7D60);

/// Lebar maksimum konten agar tetap nyaman dibaca di tablet dan web.
const trackerMaxWidth = 480.0;

/// Judul tebal berhuruf Fraunces.
TextStyle trackerHeading(double size, {Color color = trackerInk}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  fontWeight: FontWeight.w800,
  fontVariations: const [FontVariation('wght', 800)],
  height: 1.07,
  color: color,
);

/// Label kecil bergaya miring, misalnya "Hari ini" di atas angka kartu.
TextStyle trackerEyebrow({Color color = trackerGreen}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: 14,
  fontStyle: FontStyle.italic,
  color: color,
);
