import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'beranda_api.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, this.client});

  final http.Client? client;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late final _api = BerandaApi(widget.client ?? http.Client());
  late Future<HomeData> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = _fetch();
    AuthSession.token.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthSession.token.removeListener(_onAuthChanged);
    if (widget.client == null) _api.client.close();
    super.dispose();
  }

  Future<HomeData> _fetch() => _api.fetchHome(token: AuthSession.token.value);

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {
      _homeFuture = _fetch();
    });
  }

  Future<void> _reload() async {
    final future = _fetch();
    setState(() {
      _homeFuture = future;
    });
    await future.catchError(
      (_) => const HomeData(weeklyEmissions: 0, tip: null, news: []),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text('Jejak karbonmu', style: csHeading(28)),
          const SizedBox(height: 4),
          const Text(
            'Kenali jejak karbon dari aktivitas harianmu.',
            style: TextStyle(fontSize: 14, color: csMuted),
          ),
          const SizedBox(height: 18),
          FutureBuilder<HomeData>(
            future: _homeFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: csSurface,
                    borderRadius: csCardRadius,
                    border: Border.all(color: csBorderSubtle),
                  ),
                  child: Column(
                    children: [
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: csMuted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }

              final data = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _EmissionsHeroCard(weeklyEmissions: data.weeklyEmissions),
                  if (data.tip != null) ...[
                    const SizedBox(height: 16),
                    _TipCard(tip: data.tip!),
                  ],
                  const SizedBox(height: 24),
                  Text('Berita lingkungan', style: csHeading(20)),
                  const SizedBox(height: 10),
                  if (data.news.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: csSurface,
                        borderRadius: csCardRadius,
                        border: Border.all(color: csBorderSubtle),
                      ),
                      child: const Text(
                        'Belum ada berita lingkungan saat ini.',
                        style: TextStyle(color: csMuted),
                      ),
                    )
                  else
                    for (final item in data.news) ...[
                      _NewsCard(item: item),
                      const SizedBox(height: 10),
                    ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EmissionsHeroCard extends StatelessWidget {
  const _EmissionsHeroCard({required this.weeklyEmissions});

  final double weeklyEmissions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: csLeaf,
        borderRadius: csHeroRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: csLichen,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'Emisi minggu ini',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: csInk,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${weeklyEmissions.toStringAsFixed(1)} kg CO2e',
            style: csHeading(30, color: csOnDark),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pantau aktivitas harianmu di Tracker dan ikuti tantangan di Eco-Challenges.',
            style: TextStyle(fontSize: 13, height: 1.4, color: csOnDark),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final HomeTip tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csInk, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: csWarningSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lightbulb_outline, color: csInk, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tips hari ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: csBrand,
                  ),
                ),
                const SizedBox(height: 2),
                Text(tip.title, style: csHeading(17)),
                const SizedBox(height: 4),
                Text(
                  tip.description,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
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

class _NewsCard extends StatelessWidget {
  const _NewsCard({required this.item});

  final HomeNews item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: csSurface,
        borderRadius: csCardRadius,
        border: Border.all(color: csBorderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.newspaper_outlined, size: 16, color: csBrand),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.source,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: csBrand,
                  ),
                ),
              ),
              if (item.timeStr.isNotEmpty)
                Text(
                  item.timeStr,
                  style: const TextStyle(fontSize: 11, color: csMuted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(item.title, style: csHeading(16)),
        ],
      ),
    );
  }
}
