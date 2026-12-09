import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/cs_theme.dart';
import 'profile_api.dart';
import 'profile_auth_page.dart';
import 'profile_auth_style.dart';
import 'profile_dashboard.dart';

class AuthWelcomePage extends StatefulWidget {
  const AuthWelcomePage({super.key, required this.api});

  final ProfileApi api;

  @override
  State<AuthWelcomePage> createState() => _AuthWelcomePageState();
}

class _AuthWelcomePageState extends State<AuthWelcomePage> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _openForm({required bool register}) async {
    final token = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ProfileAuthPage(api: widget.api, register: register),
      ),
    );
    if (mounted && token != null) Navigator.of(context).pop(token);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: authCream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: authCream,
      body: AuthBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final compact = constraints.maxHeight < 690;
            final gutter = width * .053;
            return SafeArea(
              minimum: EdgeInsets.only(
                top: compact ? 20 : 62,
                bottom: compact ? 12 : 40,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: const Row(
                      children: [
                        CsBackButton(),
                        SizedBox(width: 12),
                        Expanded(child: AuthBrand()),
                      ],
                    ),
                  ),
                  SizedBox(height: compact ? 12 : 22),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      allowImplicitScrolling: true,
                      onPageChanged: (page) => setState(() => _page = page),
                      itemCount: _slides.length,
                      itemBuilder: (context, index) => _WelcomeSlide(
                        slide: _slides[index],
                        width: width,
                        gutter: gutter,
                      ),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (var index = 0; index < _slides.length; index++)
                        Semantics(
                          selected: _page == index,
                          child: IconButton(
                            tooltip:
                                'Halaman ${index + 1} dari ${_slides.length}',
                            style: IconButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _pages.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOut,
                            ),
                            icon: DecoratedBox(
                              decoration: BoxDecoration(
                                color: _page == index
                                    ? profileInk
                                    : const Color(0xFF8A7D5F),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: SizedBox(
                                width: _page == index ? 24 : 8,
                                height: 8,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DecoratedBox(
                          decoration: const ShapeDecoration(
                            shape: StadiumBorder(),
                            shadows: [
                              BoxShadow(
                                color: profileInk,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: FilledButton(
                            style: authButtonStyle(),
                            onPressed: () => _openForm(register: true),
                            child: const Text('Mulai gratis'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: authButtonStyle(primary: false),
                          onPressed: () => _openForm(register: false),
                          child: const Text('Saya sudah punya akun'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

typedef _Slide = ({
  String tag,
  String title,
  String description,
  String caption,
  String cardTitle,
  String cardDetail,
  IconData? icon,
});

const _slides = <_Slide>[
  (
    tag: 'Lacak, kurangi, lalu bagikan',
    title: 'Kenali jejak karbon dari aktivitas harianmu.',
    description: 'Catat perjalanan, listrik, dan makananmu. Lihat emisinya, ikuti tantangan, dan berbagi tips bersama komunitas.',
    caption: 'Minggu ini',
    cardTitle: 'Kamu lebih ringan dari minggu lalu.',
    cardDetail: 'Turun 12%, sekitar 5,8 kg lebih sedikit',
    icon: null,
  ),
  (
    tag: 'Kurangi emisi',
    title: 'Mulai dari kebiasaan kecil.',
    description: 'Pilih tantangan yang cocok untukmu dan ukur kemajuanmu dari hari ke hari.',
    caption: 'Eco-Challenges',
    cardTitle: 'Coba satu perjalanan tanpa kendaraan pribadi.',
    cardDetail: 'Jalan kaki, bersepeda, atau naik angkutan umum.',
    icon: Icons.emoji_events_outlined,
  ),
  (
    tag: 'Bagikan pengalaman',
    title: 'Belajar bareng komunitas.',
    description: 'Temukan ide untuk mengurangi emisi dan ceritakan kebiasaan yang berhasil kamu ubah.',
    caption: 'Komunitas',
    cardTitle: 'Punya tips hemat energi di rumah?',
    cardDetail: 'Bagikan pengalamanmu dan coba ide dari anggota lain.',
    icon: Icons.groups_outlined,
  ),
];

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.slide,
    required this.width,
    required this.gutter,
  });

  final _Slide slide;
  final double width;
  final double gutter;

  @override
  Widget build(BuildContext context) {
    final circle = (width * .285).clamp(76.0, 120.0);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: const ShapeDecoration(
              color: authLime,
              shape: StadiumBorder(
                side: BorderSide(color: profileInk, width: 1.5),
              ),
            ),
            child: Text(
              slide.tag,
              style: authText.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              slide.title,
              style: authHeading((width * .087).clamp(27.0, 40.0))
                  .copyWith(height: 1.12),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            slide.description,
            style: authText.copyWith(
              fontSize: 16,
              height: 1.5,
              color: profileMuted,
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            container: true,
            label: slide.icon == null ? 'Contoh ringkasan emisi' : null,
            child: ProfileCard(
              color: authPaper,
              border: profileInk,
              borderWidth: 2,
              radius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(64),
                bottomRight: Radius.circular(44),
                bottomLeft: Radius.circular(54),
              ),
              child: Row(
                children: [
                  Container(
                    width: circle,
                    height: circle,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: authLime,
                      shape: BoxShape.circle,
                      border: Border.all(color: profileInk, width: 2),
                    ),
                    child: switch (slide.icon) {
                      final IconData icon => Icon(
                        icon,
                        color: profileInk,
                        size: 36,
                      ),
                      null => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('42,6', style: profileHeading(33)),
                            Text(
                              'kg CO₂e',
                              style: authText.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    },
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.caption,
                          style: const TextStyle(
                            fontFamily: 'Fraunces',
                            fontStyle: FontStyle.italic,
                            fontSize: 15,
                            color: authGreen,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          slide.cardTitle,
                          style: authHeading(17).copyWith(height: 1.25),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          slide.cardDetail,
                          style: authText.copyWith(
                            fontSize: 11,
                            height: 1.25,
                            color: authGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
