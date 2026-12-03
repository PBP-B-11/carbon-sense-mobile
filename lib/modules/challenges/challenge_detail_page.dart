import 'package:flutter/material.dart';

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
      _notify('Silakan masuk di tab Profil terlebih dahulu.');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final message = await action(token);
      if (!mounted) return;
      _notify(message);
      Navigator.of(context).pop(true);
    } on ChallengesApiException catch (error) {
      if (error.statusCode == 401) AuthSession.token.value = null;
      _notify(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmLeave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Berhenti dari tantangan?'),
        content: Text(
          'Progres harianmu untuk "${widget.item.title}" akan dihentikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: csDanger),
            child: const Text('Berhenti'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _runAction(
      (token) => widget.api.leaveChallenge(widget.item.id, token),
    );
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final active = widget.activeProgress;

    return Scaffold(
      backgroundColor: csCanvas,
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
                  if (_isCurrentActive && active != null) ...[
                    Container(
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: csInk,
                                ),
                              ),
                              Text('${active.percent}%', style: csHeading(16)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          CsProgressBar(percent: active.percent),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: FilledButton.icon(
                              onPressed: _busy || active.checkedToday
                                  ? null
                                  : () => _runAction((token) async {
                                      final res = await widget.api
                                          .checkInChallenge(item.id, token);
                                      return res.message;
                                    }),
                              style: FilledButton.styleFrom(
                                backgroundColor: csAmber,
                                foregroundColor: csInk,
                                disabledBackgroundColor: csSunken,
                                disabledForegroundColor: csBorderDefault,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  side: BorderSide(
                                    color: active.checkedToday
                                        ? Colors.transparent
                                        : csInk,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.check_circle_outline),
                              label: Text(
                                active.checkedToday
                                    ? 'Sudah check-in hari ini'
                                    : 'Check-in hari ini',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _busy ? null : _confirmLeave,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: csDanger,
                                side: const BorderSide(color: csDanger),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: const Text('Berhenti dari tantangan'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_token == null || _token!.isEmpty) ...[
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
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: _busy || _hasOtherActive
                            ? null
                            : () => _runAction(
                                (token) =>
                                    widget.api.joinChallenge(item.id, token),
                              ),
                        style: FilledButton.styleFrom(
                          backgroundColor: csAmber,
                          foregroundColor: csInk,
                          disabledBackgroundColor: csSunken,
                          disabledForegroundColor: csBorderDefault,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                            side: BorderSide(
                              color: _hasOtherActive
                                  ? Colors.transparent
                                  : csInk,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          _hasOtherActive
                              ? 'Selesaikan/hentikan tantangan aktif dulu'
                              : 'Ikuti Tantangan',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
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
