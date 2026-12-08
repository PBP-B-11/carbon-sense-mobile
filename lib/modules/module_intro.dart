import 'package:flutter/material.dart';

import 'shared/cs_theme.dart';

class ModuleIntro extends StatelessWidget {
  const ModuleIntro({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: csSurface,
              border: Border.all(color: csInk, width: 2),
              borderRadius: csCardRadius,
              boxShadow: const [BoxShadow(color: csInk, offset: Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: csLichen,
                    shape: BoxShape.circle,
                    border: Border.all(color: csInk, width: 2),
                  ),
                  child: Icon(icon, color: csInk),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(title, style: csHeading(28)),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: csMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
