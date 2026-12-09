import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_client.dart';
import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'tracker_api.dart';
import 'tracker_dashboard.dart';
import 'tracker_form.dart';
import 'tracker_history.dart';
import 'tracker_models.dart';
import 'tracker_style.dart';
import 'tracker_widgets.dart';

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key, this.client, this.onSignIn});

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
  List<Activity> _recent = const [];
  int _activityCount = 0;
  bool _loading = false;
  String? _error;

  // Respons lama diabaikan bila pengguna sudah keluar atau memuat ulang.
  int _loadId = 0;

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

  bool get _signedIn => AuthSession.token.value != null;

  void _onSessionChanged() {
    if (!mounted) return;
    if (_signedIn) {
      _load();
    } else {
      setState(() {
        _loadId++;
        _dashboard = null;
        _recent = const [];
        _activityCount = 0;
        _loading = false;
        _error = null;
      });
    }
  }

  Future<void> _load() async {
    final id = ++_loadId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Kartu memakai periode bulan; nilai hari ini dan minggu ini selalu ikut.
      final results = await Future.wait<Object>([
        _api.dashboard(TrackerPeriod.month),
        _api.activities(),
      ]);
      if (!mounted || id != _loadId) return;
      final page = results[1] as ActivityPage;
      setState(() {
        _dashboard = results[0] as TrackerDashboard;
        _recent = page.results.take(3).toList();
        _activityCount = page.count;
      });
    } on ApiException catch (error) {
      if (!mounted || id != _loadId) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted && id == _loadId) setState(() => _loading = false);
    }
  }

  Future<void> _openSheet([
    ActivityType initialType = ActivityType.carTravel,
  ]) => _runSheet(initialType: initialType);

  Future<void> _editActivity(Activity activity) => _runSheet(editing: activity);

  Future<void> _runSheet({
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
    final saved = result.activity;
    if (result.deleted) return _deleteActivity(saved);
    unawaited(_load());
    final detail =
        '${saved.type.describe(saved.quantity)} · '
        '${formatKg(saved.emissionKg)} kg CO₂e';
    _showSnackBar(
      trackerSnackBar(
        title: editing == null ? 'Aktivitas tersimpan' : 'Perubahan disimpan',
        detail: detail,
        onUndo: editing == null ? () => _undoCreate(saved) : null,
      ),
    );
  }

  Future<void> _openHistory() async {
    final changed = await showTrackerHistory(context, _api);
    if (changed && mounted) unawaited(_load());
  }

  // Dashboard langsung menghapus lalu memuat ulang agar totalnya tepat;
  // "Urungkan" mencatat ulang aktivitas yang sama.
  Future<void> _deleteActivity(Activity activity) async {
    try {
      await _api.delete(activity.id);
    } on ApiException catch (error) {
      if (mounted) _showSnackBar(SnackBar(content: Text(error.message)));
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
        onUndo: () => _undoDelete(activity),
      ),
    );
  }

  Future<void> _undoDelete(Activity activity) async {
    try {
      await _api.create(activity.toInput());
      if (mounted) unawaited(_load());
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  // Urungkan aktivitas baru dengan menghapusnya lagi.
  Future<void> _undoCreate(Activity activity) async {
    try {
      await _api.delete(activity.id);
      if (mounted) unawaited(_load());
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _showSnackBar(SnackBar snackBar) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = _signedIn;

    return Stack(
      children: [
        const CsDecorCircle.left(color: csMoss),
        SafeArea(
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
                constraints: const BoxConstraints(maxWidth: trackerWidth),
                child: Stack(
                  children: [
                    RefreshIndicator(
                      color: trackerGreen,
                      onRefresh: signedIn ? _load : () async {},
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // Ruang bawah agar tombol tambah tidak menutupi konten.
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        children: [
                          _header(),
                          const SizedBox(height: 20),
                          ..._body(signedIn),
                        ],
                      ),
                    ),
                    if (signedIn && _dashboard != null && _activityCount > 0)
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: TrackerPrimaryButton(
                          label: 'Tambah aktivitas',
                          icon: Icons.add,
                          onPressed: _openSheet,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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

  List<Widget> _body(bool signedIn) {
    if (!signedIn) return [_SignedOutCard(onSignIn: widget.onSignIn)];

    final dashboard = _dashboard;
    if (dashboard == null) {
      if (_error case final error?) {
        return [_ErrorCard(message: error, onRetry: _load)];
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
          child: _ErrorCard(message: error, onRetry: _loading ? null : _load),
        ),
      if (_activityCount == 0) ...[
        TrackerEmptyState(
          actions: [
            TrackerPrimaryButton(
              label: 'Catat aktivitas pertama',
              icon: Icons.add,
              onPressed: _openSheet,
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
                onTap: () => _openSheet(type),
              ),
          ],
        ),
      ] else ...[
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
      ],
    ];
  }
}

class _SignedOutCard extends StatelessWidget {
  const _SignedOutCard({required this.onSignIn});

  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) => TrackerCard(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
    radius: const BorderRadius.only(
      topLeft: Radius.circular(24),
      topRight: Radius.circular(48),
      bottomRight: Radius.circular(34),
      bottomLeft: Radius.circular(38),
    ),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: Color(0xFFE1EEDC),
          foregroundColor: csBrand,
          child: Icon(Icons.eco_outlined),
        ),
        const SizedBox(height: 14),
        Text(
          'Masuk untuk mulai mencatat',
          textAlign: TextAlign.center,
          style: trackerHeading(22),
        ),
        const SizedBox(height: 8),
        const Text(
          'Masuk melalui tab Profil untuk mencatat perjalanan, pemakaian '
          'listrik, atau makananmu dan melihat jejak karbonmu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: trackerMuted, height: 1.5),
        ),
        const SizedBox(height: 18),
        TrackerPrimaryButton(
          label: 'Masuk',
          icon: Icons.login,
          onPressed: onSignIn,
        ),
      ],
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => TrackerCard(
    border: const Color(0xFFF5B7AD),
    child: Row(
      children: [
        const Icon(Icons.cloud_off_outlined, color: Color(0xFFA9231D)),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(height: 1.4))),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: csBrand,
            textStyle: const TextStyle(
              fontFamily: 'Figtree',
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Coba lagi'),
        ),
      ],
    ),
  );
}
