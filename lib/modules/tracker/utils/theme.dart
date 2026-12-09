import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

// Warna, ukuran, dan gaya teks Carbon Tracker. Sebagian besar warna diambil
// dari design system Carbon Sense (cs_theme.dart) agar sama dengan modul lain.

/// Teks utama, garis tebal, dan bayangan tombol.
const trackerInk = csInk;

/// Latar kartu dan sheet.
const trackerPaper = csSurface;

/// Latar layar riwayat.
const trackerCream = csCanvas;

/// Teks sekunder, misalnya tanggal dan petunjuk.
const trackerMuted = csMuted;

/// Garis tipis kartu dan pemisah baris.
const trackerLine = csBorderSubtle;

/// Latar pil kecil dan batang grafik yang kosong.
const trackerSand = csSunken;

/// Hijau muda untuk latar ikon.
const trackerMint = Color(0xFFE1EEDC);

/// Warna tombol utama dan chip.
const trackerGreen = csPrimary;

/// Hijau merek untuk tautan, ikon, dan catatan positif.
const trackerBrand = csBrand;

/// Hijau tua untuk kartu "Sumber terbesar" dan snackbar.
const trackerForest = Color(0xFF1A3F2A);

/// Warna sorotan, misalnya chip terpilih.
const trackerLime = csLichen;

/// Tombol hapus dan pesan galat.
const trackerDanger = csDanger;

/// Garis kartu galat.
const trackerDangerLine = Color(0xFFF5B7AD);

/// Garis kolom isian pada form.
const trackerFieldBorder = csBorderDefault;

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
