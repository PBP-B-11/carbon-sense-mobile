import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/cs_theme.dart';
import 'profile_api.dart';

Future<bool> confirmProfileDeletion(BuildContext context) async {
  const confirmation = 'HAPUS';
  const label = 'Ketik HAPUS untuk konfirmasi';
  const bodyStyle = TextStyle(
    fontFamily: 'Figtree',
    fontSize: 16,
    color: csInk,
  );
  const fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
    borderSide: BorderSide(color: csInk, width: 2),
  );

  ButtonStyle buttonStyle(Color color) => OutlinedButton.styleFrom(
    foregroundColor: color,
    minimumSize: const Size.fromHeight(56),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    side: BorderSide(color: color, width: 2),
    textStyle: bodyStyle.copyWith(fontWeight: FontWeight.w700),
  );

  var confirmed = false;
  return await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            backgroundColor: csSurface,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: csHeroRadius,
              side: BorderSide(color: csInk, width: 2),
            ),
            constraints: const BoxConstraints(maxWidth: 384),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            scrollable: true,
            titlePadding: const EdgeInsets.fromLTRB(26, 26, 26, 0),
            contentPadding: const EdgeInsets.fromLTRB(26, 12, 26, 0),
            actionsPadding: const EdgeInsets.fromLTRB(26, 14, 26, 26),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFF3D0CB),
                    child: Icon(
                      Icons.delete_outline,
                      color: csDanger,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Hapus akun ini?', style: csHeading(26)),
              ],
            ),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Semua log, tantangan, dan postinganmu akan terhapus permanen. Tindakan ini tidak bisa dibatalkan.',
                  style: bodyStyle.copyWith(color: csMuted, height: 1.45),
                ),
                const SizedBox(height: 16),
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: bodyStyle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  label: label,
                  child: TextField(
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: bodyStyle,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.all(16),
                      border: fieldBorder,
                      enabledBorder: fieldBorder,
                      focusedBorder: fieldBorder,
                    ),
                    onChanged: (value) {
                      setState(() => confirmed = value.trim() == confirmation);
                    },
                  ),
                ),
              ],
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: buttonStyle(csInk),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal', textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      style: buttonStyle(csDanger).copyWith(
                        side: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.disabled)
                              ? const BorderSide(color: csBorderSubtle)
                              : const BorderSide(color: csDanger, width: 1.5),
                        ),
                      ),
                      onPressed: confirmed
                          ? () => Navigator.pop(context, true)
                          : null,
                      child: const Text(
                        'Hapus akun',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ) ??
      false;
}

Future<List<String>?> promptProfileFields(
  BuildContext context, {
  required String title,
  required String action,
  required List<(String, bool)> fields,
  String? description,
  bool destructive = false,
}) {
  final form = GlobalKey<FormState>();
  final values = List.filled(fields.length, '');
  return showDialog<List<String>>(
    context: context,
    builder: (context) {
      void submit() {
        if (form.currentState!.validate()) Navigator.pop(context, values);
      }

      return AlertDialog(
        title: Text(title),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (description != null) Text(description),
                for (final (index, (label, secret)) in fields.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextFormField(
                      decoration: InputDecoration(labelText: label),
                      obscureText: secret,
                      autocorrect: false,
                      enableSuggestions: !secret,
                      autofocus: index == 0 && !destructive,
                      textInputAction: index == fields.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      validator: (value) =>
                          (secret ? value : value?.trim())?.isNotEmpty == true
                          ? null
                          : 'Wajib diisi',
                      onChanged: (value) =>
                          values[index] = secret ? value : value.trim(),
                      onFieldSubmitted:
                          index == fields.length - 1 && !destructive
                          ? (_) => submit()
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: submit,
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            child: Text(action),
          ),
        ],
      );
    },
  );
}

class ProfileCityPicker extends StatefulWidget {
  const ProfileCityPicker({super.key, required this.search, this.selectedCity});

  static Future<ProfileCity?> show(
    BuildContext context,
    ProfileApi api, {
    String? selectedCity,
  }) => showModalBottomSheet<ProfileCity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: csSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      side: BorderSide(color: csInk, width: 2),
    ),
    builder: (context) =>
        ProfileCityPicker(search: api.searchCities, selectedCity: selectedCity),
  );

  final Future<List<ProfileCity>> Function(String) search;
  final String? selectedCity;

  @override
  State<ProfileCityPicker> createState() => _ProfileCityPickerState();
}

class _ProfileCityPickerState extends State<ProfileCityPicker> {
  static const _locationChannel = MethodChannel(
    'carbon_sense/profile_location',
  );
  static final _cityAffixes = RegExp(
    r'^(?:kota administrasi|kota|kabupaten)\s+|\s+(?:city|regency)$',
    caseSensitive: false,
  );
  static const _suggestions = [
    'Depok',
    'Jakarta',
    'Bogor',
    'Bandung',
    'Surabaya',
  ];
  final _query = TextEditingController();
  Future<List<ProfileCity>>? _results;
  Timer? _debounce;
  String? _loadingCity;
  bool _locating = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search() {
    final query = _query.text.trim();
    final results = query.length < 2 ? null : widget.search(query);
    setState(() {
      _results = results;
      _error = null;
    });
  }

  Future<void> _useCurrentLocation() async {
    if (_locating || _loadingCity != null) return;
    _debounce?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _error = null;
    });

    const fallback =
        'Kota dari lokasi saat ini tidak ditemukan. Cari kota secara manual.';
    try {
      final names = await _locationChannel.invokeListMethod<String>('findCity');
      final queries = {
        for (final name in names ?? <String>[])
          name.trim().replaceAll(_cityAffixes, ''),
      };
      for (final query in queries) {
        if (!mounted || _query.text.trim().isNotEmpty) return;
        if (query.length < 2) continue;
        final cities = await widget.search(query);
        if (!mounted || _query.text.trim().isNotEmpty) return;
        final matches = cities.where((city) {
          final name = city.label
              .split(',')
              .first
              .trim()
              .replaceAll(_cityAffixes, '');
          return name.toLowerCase() == query.toLowerCase();
        }).toList();
        if (matches.isEmpty) continue;
        setState(() {
          _query.text = query;
          _results = Future.value(matches);
        });
        return;
      }
      if (mounted && _query.text.trim().isEmpty) {
        setState(() => _error = fallback);
      }
    } catch (error) {
      if (mounted && _query.text.trim().isEmpty) {
        setState(() {
          _error =
              error is PlatformException && error.code == 'permission_denied'
              ? 'Izin lokasi belum diberikan. Cari kota secara manual.'
              : fallback;
        });
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseSuggestion(String name) async {
    if (_loadingCity != null) return;
    setState(() {
      _loadingCity = name;
      _error = null;
    });
    try {
      final cities = await widget.search(name);
      if (!mounted) return;
      final matches = cities.where(
        (city) =>
            city.label.split(',').first.toLowerCase() == name.toLowerCase(),
      );
      if (matches.isEmpty) {
        setState(() => _error = 'Kota tidak ditemukan.');
      } else {
        Navigator.pop(context, matches.first);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ProfileApiException
              ? error.message
              : 'Gagal memilih kota. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingCity = null);
    }
  }

  Widget _cityRow(String name, {ProfileCity? city}) {
    final selected =
        name.split(',').first.toLowerCase() ==
        widget.selectedCity?.toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? csLichen : Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: _loadingCity == null
              ? city == null
                    ? () => _chooseSuggestion(name)
                    : () => Navigator.pop(context, city)
              : null,
          child: SizedBox(
            height: 62,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 18,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: csInk,
                      ),
                    ),
                  ),
                  if (_loadingCity == name)
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (selected)
                    const Icon(Icons.check, color: csInk),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationSupported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final height = math.min(
      600.0,
      (MediaQuery.sizeOf(context).height - keyboard) * .64,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 14),
            Container(
              width: 48,
              height: 6,
              decoration: BoxDecoration(
                color: csBorderDefault,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Pilih kota domisili', style: csHeading(26)),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(
                      backgroundColor: csSunken,
                      foregroundColor: csInk,
                      minimumSize: const Size(52, 52),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), _search);
                  setState(() => _results = null);
                },
                onSubmitted: (_) {
                  _debounce?.cancel();
                  _search();
                },
                style: const TextStyle(fontFamily: 'Figtree', color: csInk),
                decoration: InputDecoration(
                  hintText: 'Cari kota',
                  prefixIcon: const Icon(Icons.search, color: csMuted),
                  filled: true,
                  fillColor: csCanvas,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(
                      color: csBorderDefault,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: csInk, width: 2),
                  ),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                child: Text(_error!, style: const TextStyle(color: csDanger)),
              ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                children: [
                  if (_query.text.trim().isEmpty) ...[
                    Material(
                      color: csSuccessSoft,
                      borderRadius: BorderRadius.circular(17),
                      child: ListTile(
                        enabled:
                            locationSupported &&
                            !_locating &&
                            _loadingCity == null,
                        onTap: locationSupported ? _useCurrentLocation : null,
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: csBrand,
                        ),
                        title: const Text(
                          'Gunakan lokasi saat ini',
                          style: TextStyle(
                            color: csBrand,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: _locating
                            ? const Text('Mencari kota dari lokasi…')
                            : locationSupported
                            ? null
                            : const Text('Belum tersedia'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final city in _suggestions) _cityRow(city),
                  ] else if (_query.text.trim().length < 2)
                    const Text('Ketik minimal 2 karakter.')
                  else
                    FutureBuilder<List<ProfileCity>>(
                      future: _results,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              semanticsLabel: 'Mencari kota',
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          final error = snapshot.error;
                          return Text(
                            error is ProfileApiException
                                ? error.message
                                : 'Pencarian gagal.',
                          );
                        }
                        final cities = snapshot.data ?? [];
                        if (cities.isEmpty) {
                          return const Text('Kota tidak ditemukan.');
                        }
                        return Column(
                          children: [
                            for (final city in cities)
                              _cityRow(city.label, city: city),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
