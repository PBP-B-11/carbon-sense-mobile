import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/cs_theme.dart';
import 'profile_api.dart';
import 'profile_dashboard.dart';
import 'profile_dialogs.dart';

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({
    super.key,
    required this.profile,
    required this.api,
    required this.onSave,
  });

  final Map<String, dynamic> profile;
  final ProfileApi api;
  final Future<({bool close, String? savedCity})> Function(
    String email,
    String bio,
    String password,
    ProfileCity? city,
  )
  onSave;

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  static const _fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: csBorderDefault, width: 1.5),
  );
  static const _text = TextStyle(
    fontFamily: 'Figtree',
    fontSize: 15,
    color: csInk,
  );

  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: widget.profile['email'] as String?,
  );
  late final _bio = TextEditingController(
    text: widget.profile['bio'] as String?,
  );
  final _password = TextEditingController();
  late String _city = widget.profile['city_name'] as String? ?? '';
  ProfileCity? _pendingCity;
  bool _showPassword = false;
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    _bio.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    final city = await ProfileCityPicker.show(
      context,
      widget.api,
      selectedCity: _pendingCity?.label.split(',').first ?? _city,
    );
    if (city != null && mounted) {
      setState(() => _pendingCity = city);
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _showPassword = false;
    });
    final result = await widget.onSave(
      _email.text.trim(),
      _bio.text.trim(),
      _password.text,
      _pendingCity,
    );
    if (!mounted) return;
    if (result.close) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      if (result.savedCity case final city?) {
        _city = city;
        _pendingCity = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final username = widget.profile['username'] as String?;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'Figtree'),
        ),
        child: Scaffold(
          backgroundColor: csCanvas,
          appBar: AppBar(
            title: Text('Ubah profil', style: csHeading(19)),
            centerTitle: false,
            leadingWidth: 58,
            titleSpacing: 0,
            toolbarHeight: 64,
            scrolledUnderElevation: 0,
            backgroundColor: csCanvas,
            systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: csCanvas,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            leading: Center(
              child: BackButton(
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(44),
                  padding: EdgeInsets.zero,
                  foregroundColor: csInk,
                  backgroundColor: csSurface,
                  side: const BorderSide(color: csInk, width: 2),
                  shape: const CircleBorder(),
                  iconSize: 19,
                ),
              ),
            ),
          ),
          bottomNavigationBar: _saveBar(),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: profileWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: ProfileAvatar(username: username)),
                      Center(
                        child: TextButton(
                          onPressed: null,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: _text.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Ganti foto'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _labeled(
                        'Nama tampilan',
                        InputDecorator(
                          decoration: _decoration(),
                          child: Text(username ?? '—', style: _text),
                        ),
                      ),
                      const SizedBox(height: 13),
                      _labeled(
                        'Email',
                        TextFormField(
                          controller: _email,
                          enabled: !_saving,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          style: _text,
                          decoration: _decoration(hint: 'nama@contoh.id'),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return email.isNotEmpty && !email.contains('@')
                                ? 'Masukkan alamat email yang valid.'
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(height: 13),
                      _labeled(
                        'Kota domisili',
                        OutlinedButton(
                          onPressed: _saving ? null : _pickCity,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: csSurface,
                            foregroundColor: csInk,
                            side: _fieldBorder.borderSide,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(14),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _pendingCity?.label ??
                                      (_city.isEmpty ? 'Pilih kota' : _city),
                                  style: _text,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.expand_more, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      _labeled(
                        'Bio',
                        TextFormField(
                          controller: _bio,
                          enabled: !_saving,
                          minLines: 3,
                          maxLines: 3,
                          style: _text.copyWith(height: 1.35),
                          decoration: _decoration(
                            hint: 'Ceritakan sedikit tentang dirimu',
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      _labeled(
                        'Kata sandi baru',
                        TextFormField(
                          controller: _password,
                          enabled: !_saving,
                          obscureText: !_showPassword,
                          enableSuggestions: false,
                          autocorrect: false,
                          style: _text,
                          decoration:
                              _decoration(
                                hint: 'Kosongkan bila tidak diubah',
                              ).copyWith(
                                helperText: 'Minimal 8 karakter.',
                                helperStyle: _text.copyWith(
                                  fontSize: 12,
                                  color: csMuted,
                                ),
                                suffixIcon: TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(
                                          () => _showPassword = !_showPassword,
                                        ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: csMuted,
                                    textStyle: const TextStyle(
                                      fontFamily: 'Figtree',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: Text(
                                    _showPassword ? 'Sembunyikan' : 'Lihat',
                                  ),
                                ),
                              ),
                          validator: (value) =>
                              value != null &&
                                  value.isNotEmpty &&
                                  value.runes.length < 8
                              ? 'Pakai minimal 8 karakter.'
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _saveBar() => Container(
    decoration: const BoxDecoration(
      color: csSurface,
      border: Border(top: BorderSide(color: csBorderSubtle)),
    ),
    child: SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: profileWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: _saving
                    ? null
                    : const [BoxShadow(color: csInk, offset: Offset(0, 4))],
              ),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: profileGreen,
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: csInk, width: 2),
                  textStyle: const TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(_saving ? 'Menyimpan…' : 'Simpan perubahan'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _labeled(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: _text.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 7),
      Semantics(label: label, child: child),
    ],
  );

  InputDecoration _decoration({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: csMuted),
    filled: true,
    fillColor: csSurface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: _fieldBorder,
    enabledBorder: _fieldBorder,
    disabledBorder: _fieldBorder,
  );
}
