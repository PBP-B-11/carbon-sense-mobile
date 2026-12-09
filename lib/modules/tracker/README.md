# Modul 1 · Carbon Tracker

Mencatat aktivitas (mobil, listrik, daging) dan menampilkan emisi CO₂e-nya.
Data dari API `/api/v1/tracker/` di backend Django.

```
tracker/
├── models/      Data dari API: Activity, TrackerDashboard, jenis dan kategori
├── services/    TrackerApi, satu-satunya tempat yang memanggil server
├── utils/       Warna dan gaya teks (theme), format angka/tanggal, parsing isian
├── screens/     Layar utuh
│   ├── tracker_page.dart          Tab Tracker (dashboard)
│   ├── history_page.dart          Riwayat lengkap, geser untuk hapus
│   └── activity_form_sheet.dart   Sheet tambah/ubah aktivitas
└── widgets/     Potongan tampilan
    ├── (umum)     kartu, tombol, chip, snackbar, baris aktivitas, dialog hapus
    ├── dashboard/ kartu ringkasan, rincian kategori, riwayat terbaru, dll.
    ├── history/   kelompok per hari, petunjuk geser
    └── form/      kolom jumlah, tanggal, kotak perkiraan emisi
```

Alur data: `screens` memanggil `services/tracker_api.dart`, yang mengubah JSON
menjadi `models`, lalu `screens` meneruskannya ke `widgets` untuk ditampilkan.
