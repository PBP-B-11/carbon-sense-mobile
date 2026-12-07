import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/api_client.dart';
import '../shared/auth_session.dart';
import 'tracker_api.dart';
import 'tracker_form.dart';
import 'tracker_models.dart';
import 'tracker_style.dart';
import 'tracker_widgets.dart';

/// Membuka layar riwayat. Mengembalikan `true` bila ada aktivitas yang diubah.
Future<bool> showTrackerHistory(BuildContext context, TrackerApi api) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TrackerHistoryPage(api: api)),
    ) ??
    false;

/// Riwayat aktivitas lengkap, dikelompokkan per hari.
class TrackerHistoryPage extends StatefulWidget {
  const TrackerHistoryPage({super.key, required this.api});

  final TrackerApi api;

  @override
  State<TrackerHistoryPage> createState() => _TrackerHistoryPageState();
}

class _TrackerHistoryPageState extends State<TrackerHistoryPage> {
  final _scroll = ScrollController();
  final List<Activity> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  /// Filter kategori; `null` berarti Semua. API belum punya filter kategori,
  /// jadi penyaringan dilakukan pada halaman yang sudah dimuat.
  ActivityCategory? _filter;

  // Diberitahukan ke dashboard saat layar ditutup agar ia memuat ulang.
  bool _changed = false;

  // Respons lama diabaikan setelah daftar dimuat ulang.
  int _generation = 0;

  // Penghapusan yang masih menunggu snackbar "Urungkan" ditutup.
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

  // Sesi berakhir (misalnya token ditolak): kembali ke dashboard.
  void _onSessionChanged() {
    if (AuthSession.token.value == null && mounted) {
      Navigator.of(context).pop(_changed);
    }
  }

  // Kirim penghapusan yang tertunda dulu agar dashboard memuat data terbaru.
  Future<void> _close() async {
    if (_pendingDeletes.isNotEmpty) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      await Future.wait([..._pendingDeletes]);
    }
    if (mounted) Navigator.of(context).pop(_changed);
  }

  Future<bool> _confirmDelete(Activity activity) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => _DeleteDialog(activity: activity),
      ) ??
      false;

  /// Hapus dari daftar sekarang, tetapi kirim DELETE setelah snackbar
  /// "Urungkan" ditutup sehingga pengguna masih bisa membatalkannya.
  void _delete(Activity activity) {
    final index = _items.indexOf(activity);
    if (index < 0) return;
    setState(() => _items.removeAt(index));
    _changed = true;

    final pending = _finishDelete(activity, index);
    _pendingDeletes.add(pending);
    pending.whenComplete(() => _pendingDeletes.remove(pending));
  }

  Future<void> _finishDelete(Activity activity, int index) async {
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

  void _restore(Activity activity, int index) {
    if (!mounted) return;
    setState(() => _items.insert(min(index, _items.length), activity));
  }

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

  Future<void> _edit(Activity activity) async {
    final saved = await showActivitySheet(
      context,
      api: widget.api,
      editing: activity,
    );
    if (saved == null || !mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final filter = _filter;
    final visible = filter == null
        ? _items
        : _items.where((item) => item.type.category == filter).toList();

    // Riwayat sudah berurutan dari server (tanggal terbaru dulu).
    final groups = <DateTime, List<Activity>>{};
    for (final item in visible) {
      groups.putIfAbsent(DateUtils.dateOnly(item.date), () => []).add(item);
    }
    final today = DateTime.now();

    return PopScope<bool>(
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
                constraints: const BoxConstraints(maxWidth: trackerWidth),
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
                      _filters(),
                      const SizedBox(height: 8),
                      for (final MapEntry(key: day, value: items)
                          in groups.entries)
                        _DayGroup(
                          heading: formatDayHeading(day, today),
                          activities: items,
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

  Widget _filters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final option in <ActivityCategory?>[
          null,
          ...ActivityCategory.values,
        ])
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

  Widget _footer({required bool isEmpty}) {
    if (_error case final error?) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TrackerCard(
          border: const Color(0xFFF5B7AD),
          child: Row(
            children: [
              Expanded(child: Text(error, style: const TextStyle(height: 1.4))),
              TextButton(
                onPressed: _loadMore,
                style: TextButton.styleFrom(
                  foregroundColor: trackerGreen,
                  textStyle: const TextStyle(fontFamily: 'Figtree'),
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Text(
        !isEmpty
            ? 'Semua aktivitas sudah tampil.'
            : filter == null
            ? 'Belum ada aktivitas.'
            : 'Belum ada aktivitas ${filter.label}.',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: trackerMuted),
      ),
    );
  }
}

/// Judul hari dengan total emisinya, lalu kartu berisi aktivitas hari itu.
class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.heading,
    required this.activities,
    required this.onTap,
    required this.confirmDelete,
    required this.onDelete,
  });

  final String heading;
  final List<Activity> activities;
  final ValueChanged<Activity> onTap;
  final Future<bool> Function(Activity) confirmDelete;
  final ValueChanged<Activity> onDelete;

  @override
  Widget build(BuildContext context) {
    final total = activities.fold<double>(
      0,
      (sum, item) => sum + item.emissionKg,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            label: '$heading, total ${formatKg(total)} kilogram',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${formatKg(total)} kg',
                    style: const TextStyle(fontSize: 12, color: trackerMuted),
                  ),
                ],
              ),
            ),
          ),
          TrackerCard(
            padding: EdgeInsets.zero,
            radius: BorderRadius.circular(22),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final (index, activity) in activities.indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: trackerLine,
                      ),
                    _SwipeToDelete(
                      activity: activity,
                      confirmDelete: confirmDelete,
                      onDelete: onDelete,
                      child: ActivityTile(
                        activity: activity,
                        onTap: () => onTap(activity),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Geser ke kiri untuk menampilkan tombol merah "Hapus". Pembaca layar
/// mendapat aksi "Hapus" yang sama tanpa perlu menggeser.
class _SwipeToDelete extends StatelessWidget {
  const _SwipeToDelete({
    required this.activity,
    required this.confirmDelete,
    required this.onDelete,
    required this.child,
  });

  final Activity activity;
  final Future<bool> Function(Activity) confirmDelete;
  final ValueChanged<Activity> onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {
      const CustomSemanticsAction(label: 'Hapus'): () async {
        if (await confirmDelete(activity)) onDelete(activity);
      },
    },
    child: Dismissible(
      key: ValueKey('activity-${activity.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(activity),
      onDismissed: (_) => onDelete(activity),
      background: Container(
        color: const Color(0xFFC8372D),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, color: Colors.white),
            SizedBox(height: 2),
            Text(
              'Hapus',
              style: TextStyle(
                fontFamily: 'Figtree',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      child: child,
    ),
  );
}

/// Dialog "Hapus aktivitas ini?" dengan tombol Batal dan Hapus.
class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    const danger = Color(0xFFA9231D);
    final title = activity.type.describe(activity.quantity);

    return Dialog(
      backgroundColor: trackerPaper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: trackerInk, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Figtree', color: trackerInk),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFF6D6D1),
                foregroundColor: danger,
                child: Icon(Icons.delete_outline),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text('Hapus aktivitas ini?', style: trackerHeading(22)),
              ),
              const SizedBox(height: 10),
              Text(
                '"$title" pada ${formatShortDate(activity.date)} '
                '(${formatKg(activity.emissionKg)} kg CO₂e) akan dihapus dari '
                'riwayat dan total emisimu.',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: trackerInk,
                        side: const BorderSide(color: trackerInk, width: 2),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        foregroundColor: danger,
                        side: const BorderSide(color: danger, width: 2),
                      ),
                      child: const Text(
                        'Hapus',
                        style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
