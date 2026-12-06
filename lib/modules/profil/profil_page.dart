import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../shared/auth_session.dart';
import '../shared/cs_theme.dart';
import 'auth_welcome_page.dart';
import 'profile_api.dart';
import 'profile_dashboard.dart';
import 'profile_dialogs.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key, this.client, this.onHome});

  final http.Client? client;
  final VoidCallback? onHome;

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late final _api = ProfileApi(widget.client ?? http.Client());
  final _scroll = ScrollController();
  final _email = TextEditingController();
  final _bio = TextEditingController();
  final _password = TextEditingController();

  // shortcut: sesi bertahan selama aplikasi terbuka, gunakan penyimpanan aman untuk sesi lintas peluncuran.
  String? _token;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _weather;
  bool _weatherFailed = false;
  bool _busy = false;

  String get _city => _profile?['city_name'] as String? ?? '';

  @override
  void dispose() {
    if (widget.client == null) _api.client.close();
    _scroll.dispose();
    _email.dispose();
    _bio.dispose();
    _password.dispose();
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
      if (error.statusCode == 401) _clearSession();
      _notify(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notify(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _login() async {
    final token = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => AuthWelcomePage(api: _api)),
    );
    if (token == null || !mounted) return;
    await _run(() async {
      AuthSession.token.value = token;
      setState(() => _token = token);
      await _loadProfile();
    });
  }

  Future<void> _logout() => _run(() async {
    await _request('POST', 'auth/logout/');
    if (mounted) _clearSession();
  });

  void _clearSession() {
    FocusManager.instance.primaryFocus?.unfocus();
    _email.clear();
    _bio.clear();
    _password.clear();
    AuthSession.token.value = null;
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
    _email.text = profile['email'] as String? ?? '';
    _bio.text = profile['bio'] as String? ?? '';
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
    final city = await ProfileCityPicker.show(context, _api);
    if (city == null) return;
    await _run(() async {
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
      await _loadWeather();
      _notify('Perubahan disimpan.');
    });
  }

  Future<void> _save() async {
    final email = _email.text.trim();
    final bio = _bio.text.trim();
    final newPassword = _password.text;
    _password.clear();
    final profileChanged =
        email != (_profile?['email'] ?? '') || bio != (_profile?['bio'] ?? '');
    if (!profileChanged && newPassword.isEmpty) {
      _notify('Belum ada perubahan.');
      return;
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
      if (credentials == null) return;
      if (credentials[1] != newPassword) {
        _notify('Ulangan kata sandi baru belum cocok.');
        return;
      }
    }

    await _run(() async {
      if (profileChanged) {
        final profile = await _request(
          'PUT',
          'profile/',
          body: {'email': email, 'bio': bio},
        );
        if (!mounted) return;
        _email.text = profile['email'] as String? ?? '';
        _bio.text = profile['bio'] as String? ?? '';
        setState(() => _profile = profile);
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
        _clearSession();
        _notify('Kata sandi diubah. Silakan masuk kembali.');
      } else {
        _notify('Perubahan disimpan.');
      }
    });
  }

  Future<void> _delete() async {
    final fields = await promptProfileFields(
      context,
      title: 'Hapus akun?',
      description: 'Masukkan kata sandi untuk menghapus akun dan seluruh datanya secara permanen.',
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
      _clearSession();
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
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: profileWidth),
          child: Stack(
            children: [
              const Positioned(
                right: -156,
                top: -173,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFFD6EAEF),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: 370),
                ),
              ),
              SafeArea(
                bottom: false,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 14,
                    color: profileInk,
                  ),
                  child: SingleChildScrollView(
                    controller: _scroll,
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
                            (Icons.notifications_none, 'Notifikasi', null),
                          ]),
                          const SizedBox(height: 20),
                          _menu('Akun', [
                            (Icons.logout, 'Keluar', !_busy ? _logout : null),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Modul 2, Profil dan Udara',
              style: TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 14,
                fontStyle: FontStyle.italic,
                color: csBrand,
              ),
            ),
            const SizedBox(height: 5),
            Semantics(
              header: true,
              child: Text('Profil', style: csHeading(34)),
            ),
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
      if (widget.onHome != null)
        IconButton(
          tooltip: 'Beranda',
          onPressed: widget.onHome,
          icon: const Icon(Icons.home_outlined, color: profileInk),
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
    final form = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: profilePaper,
        title: Text('Ubah profil', style: profileHeading(24)),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                'Email',
                _email,
                keyboard: TextInputType.emailAddress,
                hint: 'nama@contoh.id',
                validator: (value) =>
                    value != null &&
                        value.trim().isNotEmpty &&
                        !value.trim().contains('@')
                    ? 'Masukkan alamat email yang valid.'
                    : null,
              ),
              const SizedBox(height: 12),
              _field(
                'Bio',
                _bio,
                lines: 3,
                hint: 'Ceritakan sedikit tentang dirimu',
              ),
              const SizedBox(height: 12),
              _field(
                'Kata sandi baru',
                _password,
                secret: true,
                hint: 'Kosongkan bila tidak diubah',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Simpan perubahan'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      await _save();
    } else {
      _email.text = _profile?['email'] as String? ?? '';
      _bio.text = _profile?['bio'] as String? ?? '';
      _password.clear();
    }
  }

  Widget _label(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    int lines = 1,
    bool secret = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: _label(label)),
      Semantics(
        label: label,
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLines: lines,
          obscureText: secret,
          enableSuggestions: !secret,
          autocorrect: !secret && keyboard != TextInputType.emailAddress,
          style: const TextStyle(
            fontFamily: 'Figtree',
            color: profileInk,
            fontSize: 15,
          ),
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: profileMuted),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFF8A7D60)),
            ),
          ),
        ),
      ),
    ],
  );
}
