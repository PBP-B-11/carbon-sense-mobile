import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../shared/auth_session.dart';
import '../models/activity.dart';
import '../models/activity_type.dart';
import '../services/tracker_api.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/error_card.dart';
import '../widgets/history/day_group.dart';
import '../widgets/history/gesture_hint.dart';
import '../widgets/tracker_chip.dart';
import '../widgets/tracker_snack_bar.dart';
import 'activity_form_sheet.dart';

/// Membuka layar riwayat. Mengembalikan `true` bila ada aktivitas yang diubah
/// atau dihapus, agar dashboard tahu harus memuat ulang.
Future<bool> showTrackerHistory(BuildContext context, TrackerApi api) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TrackerHistoryPage(api: api)),
    ) ??
    false;

/// Riwayat aktivitas lengkap, dikelompokkan per hari.
///
/// Halaman berikutnya dimuat saat pengguna menggulir mendekati bawah.
/// Ketuk baris untuk mengubah; geser ke kiri untuk menghapus.
class TrackerHistoryPage extends StatefulWidget {
  const TrackerHistoryPage({super.key, required this.api});

  final TrackerApi api;

  @override
  State<TrackerHistoryPage> createState() => _TrackerHistoryPageState();
}

class _TrackerHistoryPageState extends State<TrackerHistoryPage> {
  final _scroll = ScrollController();

  // ---- Daftar dan halaman --------------------------------------------------

  /// Semua aktivitas yang sudah dimuat, terbaru dulu (urutan dari server).
  final List<Activity> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  /// Naik tiap kali daftar dimuat ulang, agar respons lama diabaikan.
  int _generation = 0;

  /// Filter kategori; `null` berarti Semua. API belum punya filter kategori,
  /// jadi penyaringan dilakukan pada aktivitas yang sudah dimuat.
  ActivityCategory? _filter;

  // ---- Perubahan -----------------------------------------------------------

  /// Dikirim ke dashboard saat layar ditutup agar ia memuat ulang.
  bool _changed = false;

  /// Penghapusan yang masih menunggu snackbar "Urungkan" ditutup.
  final List<Future<void>> _pendingDeletes = [];

  @override
  void initState() {
    super.initState();
    AuthSession.token.addListener(_onSessionChanged);
    _scroll.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onSessionChanged);
    _scroll.dispose();
    super.dispose();
  }

  /// Sesi berakhir (misalnya token ditolak): kembali ke dashboard.
  void _onSessionChanged() {
    if (AuthSession.token.value == null && mounted) {
      Navigator.of(context).pop(_changed);
    }
  }

  /// Tombol kembali. Penghapusan yang tertunda dikirim dulu agar dashboard
  /// memuat data terbaru.
  Future<void> _close() async {
    if (_pendingDeletes.isNotEmpty) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      await Future.wait([..._pendingDeletes]);
    }
    if (mounted) Navigator.of(context).pop(_changed);
  }

  // ---- Memuat --------------------------------------------------------------

  void _onScroll() {
    if (_scroll.position.extentAfter < 300) _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.api.activities(page: _page + 1);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(page.results);
        _page++;
        _hasMore = page.hasMore;
      });
    } on ApiException catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// Mengosongkan daftar lalu memuat lagi dari halaman pertama.
  Future<void> _reload() {
    setState(() {
      _generation++;
      _items.clear();
      _page = 0;
      _hasMore = true;
      _loading = false;
      _error = null;
    });
    return _loadMore();
  }

  // ---- Ubah dan hapus ------------------------------------------------------

  Future<void> _edit(Activity activity) async {
    final result = await showActivitySheet(
      context,
      api: widget.api,
      editing: activity,
    );
    if (result == null || !mounted) return;

    // Sama seperti menggeser: hilang dulu, DELETE setelah snackbar tertutup.
    if (result.deleted) return _delete(activity);

    final saved = result.activity;
    _changed = true;
    // Tanggal bisa berubah, jadi urutan dan kelompok dimuat ulang dari server.
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        trackerSnackBar(
          title: 'Perubahan disimpan',
          detail:
              '${saved.type.describe(saved.quantity)} · '
              '${formatKg(saved.emissionKg)} kg CO₂e',
        ),
      );
  }

  Future<bool> _confirmDelete(Activity activity) =>
      confirmDeleteActivity(context, activity);

  /// Hapus dari daftar sekarang, tetapi kirim DELETE setelah snackbar
  /// "Urungkan" ditutup sehingga pengguna masih bisa membatalkannya.
  void _delete(Activity activity) {
    final index = _items.indexOf(activity);
    if (index < 0) return;
    setState(() => _items.removeAt(index));
    _changed = true;

    final pending = _deleteAfterSnackBar(activity, index);
    _pendingDeletes.add(pending);
    pending.whenComplete(() => _pendingDeletes.remove(pending));
  }

  Future<void> _deleteAfterSnackBar(Activity activity, int index) async {
    // Diambil di awal karena DELETE bisa terkirim setelah layar ditutup.
    final api = widget.api;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();

    var undone = false;
    final snackBar = messenger.showSnackBar(
      trackerSnackBar(
        title: 'Aktivitas dihapus',
        detail:
            '${activity.type.describe(activity.quantity)}, '
            '${formatShortDate(activity.date)}.',
        onUndo: () => undone = true,
      ),
    );
    await snackBar.closed;

    if (undone) {
      _restore(activity, index);
      return;
    }
    try {
      await api.delete(activity.id);
    } on ApiException catch (error) {
      _restore(activity, index);
      if (mounted && error.statusCode != 401) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal menghapus. ${error.message}')),
        );
      }
    }
  }

  /// Mengembalikan baris yang batal dihapus ke posisinya semula.
  void _restore(Activity activity, int index) {
    if (!mounted) return;
    setState(() => _items.insert(min(index, _items.length), activity));
  }

  // ---- Tampilan ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final filter = _filter;
    final visible = filter == null
        ? _items
        : _items.where((item) => item.type.category == filter).toList();

    // Kelompokkan per tanggal. Urutannya tetap karena daftar sudah terurut.
    final groups = <DateTime, List<Activity>>{};
    for (final item in visible) {
      groups.putIfAbsent(DateUtils.dateOnly(item.date), () => []).add(item);
    }
    final today = DateTime.now();

    return PopScope<bool>(
      // Tombol kembali Android juga lewat _close agar DELETE tertunda terkirim.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: trackerCream,
        body: SafeArea(
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Figtree', color: trackerInk),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: trackerMaxWidth),
                child: RefreshIndicator(
                  color: trackerGreen,
                  onRefresh: _reload,
                  child: ListView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      _header(),
                      const SizedBox(height: 16),
                      _filterChips(),
                      if (visible.isNotEmpty) const GestureHint(),
                      const SizedBox(height: 8),
                      for (final MapEntry(key: day, value: activities)
                          in groups.entries)
                        HistoryDayGroup(
                          heading: formatDayHeading(day, today),
                          activities: activities,
                          onTap: _edit,
                          confirmDelete: _confirmDelete,
                          onDelete: _delete,
                        ),
                      _footer(isEmpty: visible.isEmpty),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
    children: [
      IconButton.outlined(
        onPressed: _close,
        tooltip: 'Kembali',
        style: IconButton.styleFrom(
          foregroundColor: trackerInk,
          side: const BorderSide(color: trackerInk, width: 1.5),
        ),
        icon: const Icon(Icons.chevron_left),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Semantics(
          header: true,
          child: Text('Riwayat aktivitas', style: trackerHeading(22)),
        ),
      ),
    ],
  );

  /// Chip Semua, Transportasi, Listrik, dan Makanan.
  Widget _filterChips() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final option in [null, ...ActivityCategory.values])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TrackerChip(
              label: option?.label ?? 'Semua',
              strong: true,
              selected: option == _filter,
              onTap: () => setState(() => _filter = option),
            ),
          ),
      ],
    ),
  );

  /// Bagian bawah daftar: galat, indikator memuat, tombol muat lagi,
  /// atau keterangan bahwa semua sudah tampil.
  Widget _footer({required bool isEmpty}) {
    if (_error case final error?) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TrackerErrorCard(message: error, onRetry: _loadMore),
      );
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            color: trackerGreen,
            semanticsLabel: 'Memuat riwayat',
          ),
        ),
      );
    }
    if (_hasMore) {
      // Dipakai saat filter menyisakan sedikit baris sehingga tidak bisa digulir.
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Center(
          child: OutlinedButton(
            onPressed: _loadMore,
            style: OutlinedButton.styleFrom(
              foregroundColor: trackerInk,
              side: const BorderSide(color: trackerInk, width: 1.5),
              textStyle: const TextStyle(
                fontFamily: 'Figtree',
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Muat lebih banyak'),
          ),
        ),
      );
    }

    final filter = _filter;
    final String message;
    if (!isEmpty) {
      message = 'Semua aktivitas sudah tampil.';
    } else if (filter == null) {
      message = 'Belum ada aktivitas.';
    } else {
      message = 'Belum ada aktivitas ${filter.label}.';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: trackerMuted),
      ),
    );
  }
}
