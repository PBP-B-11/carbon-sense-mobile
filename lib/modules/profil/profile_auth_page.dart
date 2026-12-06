import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'profile_api.dart';
import 'profile_auth_style.dart';
import 'profile_dashboard.dart';
import 'profile_dialogs.dart';

class ProfileAuthPage extends StatefulWidget {
  const ProfileAuthPage({super.key, required this.api, this.register = false});

  final ProfileApi api;
  final bool register;

  @override
  State<ProfileAuthPage> createState() => _ProfileAuthPageState();
}

class _ProfileAuthPageState extends State<ProfileAuthPage> {
  static const _fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: Color(0xFF8A7D60), width: 1.5),
  );
  static const _errorSide = BorderSide(color: Color(0xFFBF281F), width: 1.8);
  static const _errorFill = Color(0xFFF4D0CB);

  var _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _visiblePasswords = <TextEditingController>{};
  ProfileCity? _city;
  late bool _registering = widget.register;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _toggleMode() {
    FocusScope.of(context).unfocus();
    _password.clear();
    _confirmation.clear();
    setState(() {
      _registering = !_registering;
      _form = GlobalKey<FormState>();
      _visiblePasswords.clear();
      _error = null;
    });
  }

  Future<void> _pickCity(FormFieldState<ProfileCity> field) async {
    final city = await ProfileCityPicker.show(
      context,
      widget.api,
      selectedCity: field.value?.label.split(',').first,
    );
    if (city == null || !mounted || !field.mounted) return;
    _city = city;
    field.didChange(city);
    field.validate();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _visiblePasswords.clear();
      _error = null;
    });

    try {
      final account = await widget.api.request(
        'POST',
        _registering ? 'auth/register/' : 'auth/login/',
        body: {
          'username': _username.text.trim(),
          if (_registering) ...{
            'email': _email.text.trim(),
            'city': _city!.token,
            'password1': _password.text,
            'password2': _confirmation.text,
          } else
            'password': _password.text,
        },
      );
      if (!mounted) return;
      final token = account['token'];
      if (token is! String || token.isEmpty) {
        throw const ProfileApiException(
          'Sesi masuk tidak dapat dibuat. Coba masuk kembali.',
        );
      }
      Navigator.of(context).pop(token);
    } on ProfileApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final action = _registering ? 'Buat akun' : 'Masuk';
    final fields = _fields();
    final actions = _actions(action);
    final content = _registering
        ? _registerLayout(fields, actions)
        : AuthBackdrop(login: true, child: _loginLayout(fields, actions));

    return PopScope(
      canPop: !_submitting,
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'Figtree'),
          inputDecorationTheme: InputDecorationThemeData(
            filled: true,
            fillColor: authPaper,
          ),
        ),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: authCream,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
          child: Scaffold(
            backgroundColor: authCream,
            appBar: _registering
                ? AppBar(
                    backgroundColor: Colors.transparent,
                    scrolledUnderElevation: 0,
                    surfaceTintColor: Colors.transparent,
                    foregroundColor: profileInk,
                    toolbarHeight: 54,
                    leadingWidth: 58,
                    titleSpacing: 1,
                    centerTitle: false,
                    leading: Center(
                      child: BackButton(
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(42),
                          iconSize: 20,
                          padding: EdgeInsets.zero,
                          backgroundColor: authPaper,
                          foregroundColor: profileInk,
                          side: const BorderSide(color: profileInk, width: 2),
                          shape: const CircleBorder(),
                        ),
                      ),
                    ),
                    title: Text(action, style: authHeading(18)),
                  )
                : null,
            body: Form(key: _form, child: content),
          ),
        ),
      ),
    );
  }

  Widget _registerLayout(List<Widget> fields, List<Widget> actions) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: profileWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(17, 17, 19, 0),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Satu akun untuk mencatat, ikut tantangan, dan berbagi di komunitas.',
                style: authText.copyWith(
                  color: profileMuted,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 15),
              ...fields,
              const SizedBox(height: 22),
              ...actions,
            ],
          ),
        ),
      ),
    ),
  );

  Widget _loginLayout(List<Widget> fields, List<Widget> actions) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.fromLTRB(19, 16, 19, 0);
        return SingleChildScrollView(
          padding: padding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - padding.vertical).clamp(
                0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Expanded(child: AuthBrand()),
                        BackButton(color: profileInk),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        'Selamat datang kembali',
                        style: authHeading(34).copyWith(height: 1.17),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Lanjutkan mencatat jejak karbonmu hari ini.',
                      style: authText.copyWith(
                        color: profileMuted,
                        fontSize: 15.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 26),
                    ...fields,
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _submitting ? null : _showPasswordHelp,
                        style: TextButton.styleFrom(
                          foregroundColor: authGreen,
                          padding: EdgeInsets.zero,
                          textStyle: authText.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Lupa kata sandi?'),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: actions,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  void _showPasswordHelp() {
    // shortcut: show availability until the backend supports password recovery.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Pemulihan kata sandi belum tersedia.')),
      );
  }

  List<Widget> _fields() => [
    _field(
      'Nama pengguna',
      _username,
      helper: _registering ? 'Huruf kecil, tanpa spasi.' : null,
    ),
    if (_registering) ...[
      const SizedBox(height: 17),
      _field(
        'Email',
        _email,
        keyboard: TextInputType.emailAddress,
        validate: (value) =>
            value.contains('@') ? null : 'Masukkan alamat email yang valid.',
      ),
      const SizedBox(height: 15),
      _cityField(),
    ],
    SizedBox(height: _registering ? 16 : 17),
    _field(
      'Kata sandi',
      _password,
      secret: true,
      isLast: !_registering,
      helper: _registering ? 'Minimal 8 karakter.' : null,
      validate: _registering
          ? (value) =>
                value.runes.length < 8 ? 'Pakai minimal 8 karakter.' : null
          : null,
    ),
    if (_registering) ...[
      const SizedBox(height: 17),
      _field(
        'Ulangi kata sandi',
        _confirmation,
        secret: true,
        isLast: true,
        validate: (value) =>
            value == _password.text ? null : 'Kata sandi belum sama.',
      ),
    ],
    if (_error case final error?) ...[
      const SizedBox(height: 12),
      Semantics(
        liveRegion: true,
        child: Text(error, style: const TextStyle(color: profileDanger)),
      ),
    ],
  ];

  List<Widget> _actions(String action) {
    final buttonStyle = authButtonStyle();
    final submit = FilledButton(
      onPressed: _submitting ? null : _submit,
      style: _registering
          ? buttonStyle.copyWith(
              minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
            )
          : buttonStyle,
      child: Text(action),
    );
    return [
      if (_submitting)
        LinearProgressIndicator(semanticsLabel: 'Sedang memproses $action'),
      _submitting
          ? submit
          : DecoratedBox(
              decoration: const ShapeDecoration(
                shape: StadiumBorder(),
                shadows: [BoxShadow(color: profileInk, offset: Offset(0, 4))],
              ),
              child: submit,
            ),
      SizedBox(height: _registering ? 12 : 4),
      TextButton(
        onPressed: _submitting ? null : _toggleMode,
        child: Text.rich(
          TextSpan(
            text: _registering ? 'Sudah punya akun? ' : 'Belum punya akun? ',
            style: TextStyle(
              color: _submitting ? null : profileMuted,
              fontSize: _registering ? 13 : null,
              fontWeight: FontWeight.w400,
            ),
            children: [
              TextSpan(
                text: _registering ? 'Masuk' : 'Daftar sekarang',
                style: TextStyle(
                  color: _submitting ? null : authGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _cityField() => FormField<ProfileCity>(
    initialValue: _city,
    validator: (city) => city == null ? 'Pilih kota domisili.' : null,
    builder: (field) => _labeledField(
      'Kota domisili',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            onPressed: _submitting ? null : () => _pickCity(field),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              foregroundColor: profileInk,
              backgroundColor: field.hasError ? _errorFill : authPaper,
              side: field.hasError ? _errorSide : _fieldBorder.borderSide,
              shape: RoundedRectangleBorder(
                borderRadius: _fieldBorder.borderRadius,
              ),
              textStyle: authText.copyWith(fontSize: 15),
            ),
            child: Row(
              children: [
                Expanded(child: Text(field.value?.label ?? 'Pilih kota')),
                const Icon(Icons.expand_more, size: 20),
              ],
            ),
          ),
          if (field.errorText case final error?) ...[
            const SizedBox(height: 6),
            Text(
              error,
              style: authText.copyWith(color: _errorSide.color, fontSize: 11),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboard,
    bool secret = false,
    bool isLast = false,
    String? helper,
    String? Function(String)? validate,
  }) {
    final visible = _visiblePasswords.contains(controller);
    final passwordName = controller == _confirmation
        ? 'konfirmasi kata sandi'
        : 'kata sandi';
    final errorBorder = _fieldBorder.copyWith(borderSide: _errorSide);
    return _labeledField(
      label,
      TextFormField(
        key: ValueKey(label),
        controller: controller,
        enabled: !_submitting,
        style: authText.copyWith(fontSize: _registering ? 15 : 16),
        decoration: InputDecoration(
          border: _fieldBorder,
          enabledBorder: _fieldBorder,
          focusedBorder: _fieldBorder.copyWith(
            borderSide: const BorderSide(color: profileInk, width: 2),
          ),
          errorBorder: _registering ? errorBorder : null,
          focusedErrorBorder: _registering ? errorBorder : null,
          fillColor: _registering
              ? WidgetStateColor.resolveWith(
                  (states) => states.contains(WidgetState.error)
                      ? _errorFill
                      : authPaper,
                )
              : null,
          errorMaxLines: 2,
          errorStyle: _registering
              ? authText.copyWith(color: _errorSide.color, fontSize: 11)
              : null,
          helperText: helper,
          helperStyle: authText.copyWith(
            color: profileMuted,
            fontSize: 11,
            height: 1.35,
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: _registering ? 12 : 16,
            vertical: _registering ? 13 : 14,
          ),
          constraints: _registering
              ? const BoxConstraints(minHeight: 48)
              : null,
          suffixIcon: secret
              ? TextButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                          if (visible) {
                            _visiblePasswords.remove(controller);
                          } else {
                            _visiblePasswords.add(controller);
                          }
                        }),
                  style: TextButton.styleFrom(
                    foregroundColor: profileMuted,
                    textStyle: authText.copyWith(
                      fontSize: _registering ? 12 : 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(
                    visible ? 'Sembunyikan' : 'Lihat',
                    semanticsLabel:
                        '${visible ? 'Sembunyikan' : 'Tampilkan'} $passwordName',
                  ),
                )
              : null,
        ),
        keyboardType: keyboard,
        obscureText: secret && !visible,
        autocorrect: false,
        enableSuggestions: !secret,
        textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
        onFieldSubmitted: isLast ? (_) => _submit() : null,
        autovalidateMode: _registering
            ? AutovalidateMode.onUserInteractionIfError
            : AutovalidateMode.disabled,
        validator: (value) {
          final input = secret ? value ?? '' : value?.trim() ?? '';
          return input.isEmpty ? 'Wajib diisi.' : validate?.call(input);
        },
      ),
    );
  }

  Widget _labeledField(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: authText.copyWith(
            fontSize: _registering ? 12 : 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      SizedBox(height: _registering ? 8 : 7),
      Semantics(label: label, child: field),
    ],
  );
}
