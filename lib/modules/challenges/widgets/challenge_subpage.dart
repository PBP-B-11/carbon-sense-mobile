import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Frame of a screen opened from the challenges list: a top bar with a back
/// button, a title and an optional [action], then a scrolling list of
/// [children]. [bottomBar] stays fixed under the list.
class ChallengeSubpage extends StatelessWidget {
  const ChallengeSubpage({
    super.key,
    required this.title,
    this.action,
    required this.children,
    this.bottomBar,
  });

  final String title;
  final Widget? action;
  final List<Widget> children;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: csCanvas,
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        child: CsPageWidth(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const CsBackButton(),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: csHeading(18))),
          ?action,
        ],
      ),
    );
  }
}
