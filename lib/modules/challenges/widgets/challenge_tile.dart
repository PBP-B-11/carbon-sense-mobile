import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../shared/cs_theme.dart';
import '../models/challenge_models.dart';
import 'challenge_style.dart';

/// One row of the "Tantangan tersedia" list. Tapping opens the detail page;
/// the "Ikuti" button joins right away. A long press calls [onLongPress].
class ChallengeTile extends StatelessWidget {
  const ChallengeTile({
    super.key,
    required this.item,
    required this.busy,
    required this.canJoin,
    required this.onTap,
    required this.onJoin,
    this.onLongPress,
  });

  final ChallengeItem item;

  /// True while a request is running, which disables the join button.
  final bool busy;

  /// False for guests and for users who already have an active challenge.
  final bool canJoin;

  final VoidCallback onTap;
  final VoidCallback onJoin;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    // The wrappers are always present (even when inactive), so the card keeps
    // its state when joining becomes possible or impossible.
    return Semantics(
      // Screen readers get the "Ikuti" shortcut without swiping.
      customSemanticsActions: canJoin && !item.isJoined
          ? {const CustomSemanticsAction(label: 'Ikuti'): onJoin}
          : null,
      // Outside the card, so the card's own tap and the swipe still work.
      child: GestureDetector(onLongPress: onLongPress, child: _card()),
    );
  }

  Widget _card() {
    return CsCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      // A joined challenge gets a thick dark border so it stands out.
      borderColor: item.isJoined ? csInk : csBorderSubtle,
      borderWidth: item.isJoined ? 2 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // The icon flies to the detail page when this tile is opened.
              Hero(
                tag: challengeHeroTag(item.id),
                child: Icon(
                  challengeIconData(item.icon),
                  size: 20,
                  color: csInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(item.title, style: csHeading(18))),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: csMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.durationDays} hari · ${item.participants} peserta',
                  style: const TextStyle(fontSize: 12, color: csMuted),
                ),
              ),
              if (item.isJoined)
                const CsPill(
                  'Diikuti',
                  color: csLichen,
                  borderColor: null,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                )
              else
                _joinButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _joinButton() {
    return SizedBox(
      height: 36,
      child: FilledButton(
        onPressed: busy || !canJoin ? null : onJoin,
        style: FilledButton.styleFrom(
          backgroundColor: csAmber,
          foregroundColor: csInk,
          disabledBackgroundColor: csSunken,
          disabledForegroundColor: csBorderDefault,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: challengePillRadius,
            side: BorderSide(
              color: canJoin ? csInk : Colors.transparent,
              width: 1.5,
            ),
          ),
        ),
        child: const Text(
          'Ikuti',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Swiping a tile to the right joins the challenge, as a shortcut for the
/// "Ikuti" button. The tile always springs back; it changes only when the
/// join actually happens.
class SwipeToJoin extends StatefulWidget {
  const SwipeToJoin({
    super.key,
    required this.itemId,
    required this.enabled,
    required this.onJoin,
    required this.child,
  });

  /// Id of the challenge, used for the swipe's own key.
  final String itemId;
  final bool enabled;

  /// Called when the swipe passes the threshold. Not awaited: the tile
  /// springs back at once and updates when the join is applied.
  final VoidCallback onJoin;
  final Widget child;

  @override
  State<SwipeToJoin> createState() => _SwipeToJoinState();
}

class _SwipeToJoinState extends State<SwipeToJoin> {
  /// A modest distance, so a normal scroll never joins by accident.
  static const _threshold = 0.4;

  /// How far the finger has dragged, 0 to 1 of the tile width.
  final _progress = ValueNotifier<double>(0);

  /// Whether letting go would join, to tick once as the threshold is crossed.
  bool _reached = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('swipe-join-${widget.itemId}'),
      direction: widget.enabled
          ? DismissDirection.startToEnd
          : DismissDirection.none,
      dismissThresholds: const {DismissDirection.startToEnd: _threshold},
      onUpdate: (details) {
        _progress.value = details.progress;
        if (details.reached != _reached) {
          _reached = details.reached;
          unawaited(HapticFeedback.selectionClick());
        }
      },
      confirmDismiss: (_) async {
        widget.onJoin();
        return false;
      },
      background: _SwipeBackground(progress: _progress, threshold: _threshold),
      child: widget.child,
    );
  }
}

/// What shows under a tile while it is dragged: the icon grows with the drag
/// and the hint changes once letting go would join.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.progress, required this.threshold});

  final ValueListenable<double> progress;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: progress,
      builder: (context, value, _) {
        final fraction = (value / threshold).clamp(0.0, 1.0);
        final ready = value >= threshold;
        return Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 22),
          decoration: BoxDecoration(
            color: Color.lerp(csSurface, csLichen, fraction),
            borderRadius: csCardRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale: 0.7 + 0.5 * fraction,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    ready ? Icons.check_circle : Icons.add_task,
                    key: ValueKey(ready),
                    color: csInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  ready ? 'Lepas untuk ikut' : 'Geser untuk ikut',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: csInk,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
