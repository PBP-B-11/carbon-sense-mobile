import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/api_client.dart';
import '../../shared/auth_session.dart';
import '../../shared/cs_snack_bar.dart';
import '../../shared/cs_theme.dart';
import '../models/activity.dart';
import '../models/activity_type.dart';
import '../models/dashboard.dart';
import '../services/tracker_api.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/dashboard/category_breakdown.dart';
import '../widgets/dashboard/empty_state.dart';
import '../widgets/dashboard/recent_activities.dart';
import '../widgets/dashboard/signed_out_card.dart';
import '../widgets/dashboard/source_note.dart';
import '../widgets/dashboard/stat_grid.dart';
import '../widgets/error_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/tracker_chip.dart';
import '../widgets/tracker_snack_bar.dart';
import 'activity_form_sheet.dart';
import 'history_page.dart';

/// Tab Tracker: dashboard emisi bulan ini.
///
/// Isinya bergantung pada keadaan:
/// - belum masuk: ajakan masuk lewat tab Profil;
/// - belum ada aktivitas: ajakan mencatat aktivitas pertama;
/// - sudah ada aktivitas: kartu ringkasan, rincian kategori, dan riwayat.
class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key, this.client, this.onSignIn});

  /// Klien HTTP untuk pengujian; `null` membuat klien baru.
  final http.Client? client;

  /// Membuka tab Profil untuk masuk, sama seperti modul lain.
  final VoidCallback? onSignIn;

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  late final _client = widget.client ?? http.Client();
  late final _api = TrackerApi(ApiClient(_client));

  TrackerDashboard? _dashboard;

  /// Tiga aktivitas terbaru untuk kartu "Riwayat terbaru".
  List<Activity> _recent = const [];

  /// Jumlah semua aktivitas; 0 berarti tampilkan ajakan mencatat.
  int _activityCount = 0;
  bool _loading = false;
  String? _error;

  /// Naik tiap kali memuat, agar respons lama diabaikan bila pengguna sudah
  /// keluar atau memuat ulang.
  int _loadId = 0;

  bool get _signedIn => AuthSession.token.value != null;

  @override
  void initState() {
    super.initState();
    AuthSession.token.addListener(_onSessionChanged);
    if (_signedIn) _load();
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onSessionChanged);
    if (widget.client == null) _client.close();
    super.dispose();
  }

  /// Masuk: muat dashboard. Keluar: kosongkan semua data pengguna.
  void _onSessionChanged() {
    if (!mounted) return;
    if (_signedIn) {
      _load();
      return;
    }
    setState(() {
      _loadId++;
      _dashboard = null;
      _recent = const [];
      _activityCount = 0;
      _loading = false;
      _error = null;
    });
  }

  Future<void> _load() async {
    final id = ++_loadId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Kedua permintaan dikirim bersamaan. Kartu memakai periode bulan;
      // nilai hari ini dan minggu ini selalu ikut.
      final results = await Future.wait<Object>([
        _api.dashboard(TrackerPeriod.month),
        _api.activities(),
      ]);
      final dashboard = results[0] as TrackerDashboard;
      final firstPage = results[1] as ActivityPage;
      if (!mounted || id != _loadId) return;
      setState(() {
        _dashboard = dashboard;
        _recent = firstPage.results.take(3).toList();
        _activityCount = firstPage.count;
      });
    } on ApiException catch (error) {
      if (!mounted || id != _loadId) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted && id == _loadId) setState(() => _loading = false);
    }
  }

  // ---- Tambah, ubah, dan hapus ---------------------------------------------

  Future<void> _addActivity([
    ActivityType initialType = ActivityType.carTravel,
  ]) => _openSheet(initialType: initialType);

  Future<void> _editActivity(Activity activity) =>
      _openSheet(editing: activity);

  Future<void> _openSheet({
    ActivityType initialType = ActivityType.carTravel,
    Activity? editing,
  }) async {
    final result = await showActivitySheet(
      context,
      api: _api,
      initialType: initialType,
      editing: editing,
    );
    if (result == null || !mounted) return;

    final activity = result.activity;
    if (result.deleted) return _deleteActivity(activity);

    unawaited(_load());
    final isNew = editing == null;
    _showSnackBar(
      trackerSnackBar(
        title: isNew ? 'Aktivitas tersimpan' : 'Perubahan disimpan',
        detail:
            '${activity.type.describe(activity.quantity)} · '
            '${formatKg(activity.emissionKg)} kg CO₂e',
        // Urungkan aktivitas baru dengan menghapusnya lagi.
        onUndo: isNew ? () => _runThenReload(_api.delete(activity.id)) : null,
      ),
    );
  }

  /// Dashboard langsung menghapus lalu memuat ulang agar totalnya tepat.
  /// "Urungkan" mencatat ulang aktivitas yang sama.
  Future<void> _deleteActivity(Activity activity) async {
    try {
      await _api.delete(activity.id);
    } on ApiException catch (error) {
      if (mounted) _showError(error.message);
      return;
    }
    if (!mounted) return;
    unawaited(_load());
    _showSnackBar(
      trackerSnackBar(
        title: 'Aktivitas dihapus',
        detail:
            '${activity.type.describe(activity.quantity)}, '
            '${formatShortDate(activity.date)}.',
        onUndo: () => _runThenReload(_api.create(activity.toInput())),
      ),
    );
  }

  /// Menunggu [request] (misalnya "Urungkan"), lalu memuat ulang dashboard.
  /// Jika gagal, pesannya ditampilkan di snackbar.
  Future<void> _runThenReload(Future<Object?> request) async {
    try {
      await request;
      if (mounted) unawaited(_load());
    } on ApiException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  Future<void> _openHistory() async {
    final changed = await showTrackerHistory(context, _api);
    if (changed && mounted) unawaited(_load());
  }

  void _showSnackBar(SnackBar snackBar) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  void _showError(String message) =>
      _showSnackBar(csSnackBar(title: message, isError: true));

  // ---- Tampilan ------------------------------------------------------------

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Lingkaran hiasan di belakang konten, sama dengan modul lain.
      const CsDecorCircle.left(color: csMoss),
      _content(),
    ],
  );

  /// Isi halaman selebar maksimal [trackerMaxWidth], dengan tombol
  /// "Tambah aktivitas" melayang di kanan bawah.
  Widget _content() {
    final showAddButton = _signedIn && _dashboard != null && _activityCount > 0;

    return SafeArea(
      bottom: false,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          fontFamily: 'Figtree',
          fontSize: 15,
          color: trackerInk,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: trackerMaxWidth),
            child: Stack(
              children: [
                RefreshIndicator(
                  color: trackerGreen,
                  onRefresh: _signedIn ? _load : () async {},
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Ruang bawah agar tombol tambah tidak menutupi konten.
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    children: [
                      _header(),
                      const SizedBox(height: 20),
                      ..._body(),
                    ],
                  ),
                ),
                if (showAddButton)
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: TrackerPrimaryButton(
                      label: 'Tambah aktivitas',
                      icon: Icons.add,
                      onPressed: _addActivity,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Modul 1, Carbon Tracker', style: csEyebrow()),
      const SizedBox(height: 4),
      Semantics(
        header: true,
        child: Text('Dashboard emisi', style: csDisplay()),
      ),
    ],
  );

  List<Widget> _body() {
    if (!_signedIn) return [TrackerSignedOutCard(onSignIn: widget.onSignIn)];

    final dashboard = _dashboard;
    // Pemuatan pertama: tampilkan galat atau indikator memuat.
    if (dashboard == null) {
      if (_error case final error?) {
        return [TrackerErrorCard(message: error, onRetry: _load)];
      }
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(
              color: trackerGreen,
              semanticsLabel: 'Memuat dashboard emisi',
            ),
          ),
        ),
      ];
    }

    // Data lama tetap tampil saat memuat ulang atau saat muat ulang gagal.
    return [
      if (_loading)
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LinearProgressIndicator(
            color: trackerGreen,
            semanticsLabel: 'Memperbarui dashboard emisi',
          ),
        ),
      if (_error case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TrackerErrorCard(
            message: error,
            onRetry: _loading ? null : _load,
          ),
        ),
      if (_activityCount == 0)
        ..._firstActivityPrompt()
      else
        ..._dashboardSections(dashboard),
    ];
  }

  /// Ajakan mencatat, ditambah chip jenis aktivitas yang paling sering.
  List<Widget> _firstActivityPrompt() => [
    TrackerEmptyState(
      actions: [
        TrackerPrimaryButton(
          label: 'Catat aktivitas pertama',
          icon: Icons.add,
          onPressed: _addActivity,
        ),
      ],
    ),
    const SizedBox(height: 26),
    Text('Mulai dari yang paling sering', style: trackerHeading(18)),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final type in const [
          ActivityType.carTravel,
          ActivityType.electricity,
          ActivityType.chicken,
        ])
          TrackerChip(
            label: type.label,
            icon: type.icon,
            selected: false,
            onTap: () => _addActivity(type),
          ),
      ],
    ),
  ];

  List<Widget> _dashboardSections(TrackerDashboard dashboard) => [
    TrackerStatGrid(dashboard: dashboard),
    const SizedBox(height: 18),
    TrackerCategoryBreakdown(dashboard: dashboard),
    const SizedBox(height: 26),
    TrackerRecentActivities(
      activities: _recent,
      onActivityTap: _editActivity,
      onSeeAll: _openHistory,
    ),
    const SizedBox(height: 18),
    const TrackerSourceNote(),
  ];
}
