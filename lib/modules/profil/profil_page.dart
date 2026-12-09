import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../shared/auth_session.dart';
import '../shared/cs_snack_bar.dart';
import '../shared/cs_theme.dart';
import 'auth_welcome_page.dart';
import 'profile_api.dart';
import 'profile_dashboard.dart';
import 'profile_dialogs.dart';
import 'profile_edit_page.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key, this.client});

  final http.Client? client;

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late final _api = ProfileApi(widget.client ?? http.Client());
  final _scroll = ScrollController();

  late String? _token = AuthSession.token.value;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _weather;
  bool _weatherFailed = false;
  bool _busy = false;

  String get _city => _profile?['city_name'] as String? ?? '';

  @override
  void initState() {
    super.initState();
    if (_token != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run(_loadProfile));
    }
  }

  @override
  void dispose() {
    if (widget.client == null) _api.client.close();
    _scroll.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object>? body,
  }) => _api.request(method, path, token: _token, body: body);

  Future<void> _run(Future<void> Function() action) async {
    if (!mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) await _clearSession();
      _notify(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notify(String message, {bool isError = false, bool isInfo = false}) {
    if (!mounted) return;
    showCsSnackBar(context, title: message, isError: isError, isInfo: isInfo);
  }

  Future<void> _login() async {
    final token = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => AuthWelcomePage(api: _api)),
    );
    if (token == null || !mounted) return;
    await _run(() async {
      await AuthSession.set(token);
      setState(() => _token = token);
      await _loadProfile();
    });
  }

  Future<void> _logout() => _run(() async {
    await _request('POST', 'auth/logout/');
    if (mounted) await _clearSession();
  });

  Future<void> _clearSession() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await AuthSession.set(null);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _token = null;
      _profile = null;
      _weather = null;
      _weatherFailed = false;
    });
  }

  Future<void> _loadProfile() async {
    final profile = await _request('GET', 'profile/');
    if (!mounted) return;
    setState(() => _profile = profile);
    await _loadWeather();
  }

  Future<void> _loadWeather() async {
    if (_city.isEmpty) return;
    try {
      final response = await _request('GET', 'profile/environment/');
      if (!mounted) return;
      setState(() {
        _weather = response['snapshot'] as Map<String, dynamic>?;
        _weatherFailed = false;
      });
    } on ProfileApiException catch (error) {
      if (error.statusCode == 401) rethrow;
      if (mounted) setState(() => _weatherFailed = true);
    }
  }

  Future<void> _pickCity() async {
    final city = await ProfileCityPicker.show(
      context,
      _api,
      selectedCity: _city,
    );
    if (city == null) return;
    await _run(() async {
      await _updateCity(city);
      if (!mounted) return;
      await _loadWeather();
      _notify('Perubahan disimpan.');
    });
  }

  Future<void> _updateCity(ProfileCity city) async {
    final updated = await _request(
      'PUT',
      'profile/city/',
      body: {'city': city.token},
    );
    if (!mounted) return;
    setState(() {
      _profile = {...?_profile, ...updated};
      _weather = null;
      _weatherFailed = false;
    });
  }

  Future<({bool close, String? savedCity})> _save(
    String email,
    String bio,
    String newPassword,
    ProfileCity? city,
  ) async {
    final profileChanged =
        email != (_profile?['email'] ?? '') || bio != (_profile?['bio'] ?? '');
    if (!profileChanged && city == null && newPassword.isEmpty) {
      _notify('Belum ada perubahan.', isInfo: true);
      return (close: false, savedCity: null);
    }

    List<String>? credentials;
    if (newPassword.isNotEmpty) {
      credentials = await promptProfileFields(
        context,
        title: 'Konfirmasi kata sandi baru',
        description: 'Kamu perlu masuk kembali setelah kata sandi berubah.',
        action: 'Lanjutkan',
        fields: const [
          ('Kata sandi saat ini', true),
          ('Ulangi kata sandi baru', true),
        ],
      );
      if (credentials == null || !mounted) {
        return (close: false, savedCity: null);
      }
      if (credentials[1] != newPassword) {
        _notify('Ulangan kata sandi baru belum cocok.', isError: true);
        return (close: false, savedCity: null);
      }
    }

    var saved = false;
    String? savedCity;
    await _run(() async {
      if (profileChanged) {
        final profile = await _request(
          'PUT',
          'profile/',
          body: {'email': email, 'bio': bio},
        );
        if (!mounted) return;
        setState(() => _profile = profile);
      }
      if (city != null) {
        await _updateCity(city);
        if (!mounted) return;
        savedCity = _city;
        await _loadWeather();
        if (!mounted) return;
      }
      if (credentials != null) {
        await _request(
          'POST',
          'profile/password/',
          body: {
            'old_password': credentials[0],
            'new_password1': newPassword,
            'new_password2': credentials[1],
          },
        );
        if (!mounted) return;
        await _clearSession();
        _notify('Kata sandi diubah. Silakan masuk kembali.');
      } else {
        _notify('Perubahan disimpan.');
      }
      saved = true;
    });
    return (close: saved || _token == null, savedCity: savedCity);
  }

  Future<void> _delete() async {
    if (!await confirmProfileDeletion(context) || !mounted) return;

    final fields = await promptProfileFields(
      context,
      title: 'Konfirmasi kata sandi',
      description: 'Masukkan kata sandi saat ini untuk menghapus akunmu.',
      action: 'Hapus akun',
      fields: const [('Kata sandi saat ini', true)],
      destructive: true,
    );
    if (fields == null) return;
    await _run(() async {
      await _request(
        'DELETE',
        'profile/',
        body: {'password': fields[0], 'confirm': true},
      );
      if (!mounted) return;
      await _clearSession();
      _notify('Akun dihapus.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = _profile != null && !_busy;
    final weatherStatus = switch ((_token, _city, _weatherFailed, _busy)) {
      (null, _, _, _) => 'Masuk untuk melihat cuaca dan udara di kotamu.',
      (_, '', _, _) => 'Pilih kota domisili untuk melihat data lingkungan.',
      (_, _, true, _) => 'Data lingkungan gagal dimuat.',
      (_, _, _, true) => 'Memuat data lingkungan…',
      _ => 'Data kualitas udara belum tersedia.',
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: csCanvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Stack(
        children: [
          const CsDecorCircle(color: csInfoSoft),
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: profileWidth),
              child: Stack(
                children: [
                  SafeArea(
                    bottom: false,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 14,
                        color: profileInk,
                      ),
                      child: RefreshIndicator(
                        color: csBrand,
                        onRefresh: () => _run(_loadProfile),
                        // Tamu tidak punya data untuk dimuat ulang.
                        notificationPredicate: (notification) =>
                            _token != null &&
                            defaultScrollNotificationPredicate(notification),
                        child: SingleChildScrollView(
                          controller: _scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _heading(),
                              const SizedBox(height: 18),
                              if (_busy)
                                const LinearProgressIndicator(
                                  semanticsLabel: 'Memuat profil',
                                ),
                              if (_profile == null && _token != null && !_busy)
                                TextButton(
                                  onPressed: () => _run(_loadProfile),
                                  child: const Text('Muat ulang profil'),
                                ),
                              ProfileSummary(profile: _profile),
                              const SizedBox(height: 18),
                              ProfileWeather(
                                city: _city,
                                snapshot: _weather,
                                status: weatherStatus,
                                onRetry: !_busy && _weatherFailed
                                    ? () => _run(_loadWeather)
                                    : null,
                              ),
                              if (_token != null) ...[
                                const SizedBox(height: 20),
                                _menu('Pengaturan', [
                                  (
                                    Icons.person_outline,
                                    'Ubah profil',
                                    canEdit ? _editProfile : null,
                                  ),
                                  (
                                    Icons.location_on_outlined,
                                    'Kota domisili',
                                    canEdit ? _pickCity : null,
                                  ),
                                  (
                                    Icons.notifications_none,
                                    'Notifikasi',
                                    null,
                                  ),
                                ]),
                                const SizedBox(height: 20),
                                _menu('Akun', [
                                  (
                                    Icons.logout,
                                    'Keluar',
                                    !_busy ? _logout : null,
                                  ),
                                  (
                                    Icons.delete_outline,
                                    'Hapus akun',
                                    canEdit ? _delete : null,
                                  ),
                                ]),
                              ],
                            ],
                          ),
                        ),
                      ),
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

  Widget _heading() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Modul 2, Profil dan Udara', style: csEyebrow()),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text('Profil', style: csDisplay())),
          ],
        ),
      ),
      if (_token == null)
        OutlinedButton(
          onPressed: _busy ? null : _login,
          style: OutlinedButton.styleFrom(
            foregroundColor: profileInk,
            backgroundColor: profilePaper,
            side: const BorderSide(color: profileInk, width: 1.5),
          ),
          child: const Text('Masuk'),
        ),
    ],
  );

  Widget _menu(String title, List<(IconData, String, VoidCallback?)> entries) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: profileMuted,
            ),
          ),
        ),
        const SizedBox(height: 7),
        Material(
          color: profilePaper,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: profileLine),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              for (final (index, (icon, label, onTap)) in entries.indexed) ...[
                if (index > 0)
                  const Divider(height: 1, thickness: 1, color: profileLine),
                ListTile(
                  leading: Icon(icon, size: 22),
                  minLeadingWidth: 22,
                  minTileHeight: 53,
                  horizontalTitleGap: 12,
                  enabled: onTap != null,
                  onTap: onTap,
                  textColor: icon == Icons.delete_outline
                      ? profileDanger
                      : profileInk,
                  iconColor: profileInk,
                  title: Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    size: 21,
                    color: onTap == null
                        ? Theme.of(context).disabledColor
                        : icon == Icons.delete_outline
                        ? profileDanger
                        : profileMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editProfile() async {
    final profile = _profile;
    if (profile == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ProfileEditPage(profile: profile, api: _api, onSave: _save),
      ),
    );
  }
}
