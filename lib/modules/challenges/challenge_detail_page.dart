import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'challenges_api.dart';
import 'challenges_models.dart';
import 'challenges_widgets.dart';

class ChallengeDetailPage extends StatefulWidget {
  const ChallengeDetailPage({
    super.key,
    required this.item,
    required this.api,
    required this.activeProgress,
  });

  final ChallengeItem item;
  final ChallengesApi api;
  final ActiveChallengeProgress? activeProgress;

  @override
  State<ChallengeDetailPage> createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  bool _busy = false;

  String? get _token => AuthSession.token.value;

  bool get _isCurrentActive =>
      widget.activeProgress != null &&
      widget.activeProgress!.challengeId == widget.item.id;

  bool get _hasOtherActive =>
      widget.activeProgress != null &&
      widget.activeProgress!.challengeId != widget.item.id;

  Future<void> _runAction(Future<String> Function(String token) action) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      showChallengeSnackBar(
        context,
        'Silakan masuk di tab Profil terlebih dahulu.',
      );
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final message = await action(token);
      if (!mounted) return;
      showChallengeSnackBar(context, message);
      Navigator.of(context).pop(true);
    } on ChallengesApiException catch (error) {
      if (error.statusCode == 401) AuthSession.token.value = null;
      if (mounted) showChallengeSnackBar(context, error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmLeave() async {
    if (!await confirmLeaveChallenge(context, widget.item.title)) return;
    await _runAction(
      (token) => widget.api.leaveChallenge(widget.item.id, token),
    );
  }

  Widget? _bottomBar(bool loggedIn) {
    final item = widget.item;
    final active = widget.activeProgress;
    if (!loggedIn) return null;

    final Widget actions;
    if (_isCurrentActive && active != null) {
      actions = Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: OutlinedButton(
              onPressed: _busy ? null : _confirmLeave,
              style: OutlinedButton.styleFrom(
                foregroundColor: csDanger,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                side: const BorderSide(color: csDanger, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Berhenti'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ChallengeCheckInButton(
              checkedToday: active.checkedToday,
              busy: _busy,
              height: 52,
              onPressed: () => _runAction((token) async {
                final res = await widget.api.checkInChallenge(item.id, token);
                return res.message;
              }),
            ),
          ),
        ],
      );
    } else {
      actions = CsPrimaryButton(
        height: 52,
        label: _hasOtherActive
            ? 'Selesaikan/hentikan tantangan aktif dulu'
            : 'Ikuti Tantangan',
        onPressed: _busy || _hasOtherActive
            ? null
            : () => _runAction(
                (token) => widget.api.joinChallenge(item.id, token),
              ),
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: csSurface,
        border: Border(top: BorderSide(color: csBorderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: actions,
        ),
      ),
    );
  }

  Future<void> _share() async {
    final item = widget.item;
    await Clipboard.setData(
      ClipboardData(
        text:
            'Ikut tantangan "${item.title}" (+${item.points} poin) di Carbon Sense!',
      ),
    );
    if (mounted) showChallengeSnackBar(context, 'Ajakan disalin ke clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final active = widget.activeProgress;
    final loggedIn = _token != null && _token!.isNotEmpty;

    return Scaffold(
      backgroundColor: csCanvas,
      bottomNavigationBar: _bottomBar(loggedIn),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  const CsBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Detail tantangan', style: csHeading(18)),
                  ),
                  IconButton(
                    tooltip: 'Bagikan',
                    onPressed: _share,
                    icon: const Icon(Icons.ios_share, color: csInk),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: csLeaf,
                      borderRadius: csHeroRadius,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: csLichen,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                challengeIconData(item.icon),
                                color: csInk,
                                size: 26,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: csAmber,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: csInk, width: 1.5),
                              ),
                              child: Text(
                                '+${item.points} poin',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: csInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(item.title, style: csHeading(24, color: csOnDark)),
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: csOnDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            _DarkMeta(
                              Icons.people_outline,
                              '${item.participants} peserta',
                            ),
                            _DarkMeta(
                              Icons.eco_outlined,
                              'Hemat ~${item.estimatedSavingKg.toStringAsFixed(1)} kg CO2e',
                            ),
                            _DarkMeta(
                              Icons.schedule,
                              '${item.durationDays} hari',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (item.badge != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: csSurface,
                        borderRadius: csCardRadius,
                        border: Border.all(color: csBorderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: csWarningSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.workspace_premium_outlined,
                              color: csInk,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hadiah lencana',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: csMuted,
                                  ),
                                ),
                                Text(item.badge!, style: csHeading(16)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (_isCurrentActive && active != null)
                    _ProgressCard(active: active)
                  else if (!loggedIn)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: csSurface,
                        borderRadius: csCardRadius,
                        border: Border.all(color: csBorderSubtle),
                      ),
                      child: const Text(
                        'Masuk melalui tab Profil untuk mengikuti tantangan ini.',
                        style: TextStyle(color: csMuted),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkMeta extends StatelessWidget {
  const _DarkMeta(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: csLichen),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: csLichen,
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.active});

  final ActiveChallengeProgress active;

  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  String _dayLabel(int index) {
    final start = DateTime.tryParse(active.startedAt);
    if (start == null) return 'H${index + 1}';
    final day = DateTime(start.year, start.month, start.day + index);
    return _weekdays[day.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final showDays = active.totalDays > 0 && active.totalDays <= 7;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csInk, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${active.doneDays} dari ${active.totalDays} hari',
                style: csHeading(18),
              ),
              Text('${active.percent}%', style: csHeading(18, color: csBrand)),
            ],
          ),
          const SizedBox(height: 10),
          CsProgressBar(percent: active.percent),
          if (showDays) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var i = 0; i < active.totalDays; i++) _dayDot(i)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayDot(int index) {
    final done = index < active.doneDays;
    final today = index == active.doneDays && !active.checkedToday;
    final Widget circle;
    if (done) {
      circle = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: csAmber,
          shape: BoxShape.circle,
          border: Border.all(color: csInk, width: 2),
        ),
        child: const Icon(Icons.check, size: 18, color: csInk),
      );
    } else if (today) {
      circle = const CsDashedCircle(
        size: 36,
        fill: csSurface,
        dashColor: csInk,
      );
    } else {
      circle = Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: csSunken,
          shape: BoxShape.circle,
        ),
      );
    }
    return Column(
      children: [
        circle,
        const SizedBox(height: 6),
        Text(
          _dayLabel(index),
          style: TextStyle(
            fontSize: 11,
            fontWeight: today ? FontWeight.w800 : FontWeight.w500,
            color: today ? csInk : csMuted,
          ),
        ),
      ],
    );
  }
}
