import 'package:flutter/material.dart';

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
  const ProfileCityPicker({super.key, required this.search});

  static Future<ProfileCity?> show(BuildContext context, ProfileApi api) =>
      showDialog<ProfileCity>(
        context: context,
        builder: (context) => ProfileCityPicker(search: api.searchCities),
      );

  final Future<List<ProfileCity>> Function(String) search;

  @override
  State<ProfileCityPicker> createState() => _ProfileCityPickerState();
}

class _ProfileCityPickerState extends State<ProfileCityPicker> {
  final _query = TextEditingController();
  Future<List<ProfileCity>>? _results;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() {
    final query = _query.text.trim();
    final results = query.length < 2 ? null : widget.search(query);
    setState(() {
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Kota domisili'),
    content: SizedBox(
      width: 340,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Cari nama kota',
              suffixIcon: IconButton(
                tooltip: 'Cari',
                onPressed: _search,
                icon: const Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: FutureBuilder<List<ProfileCity>>(
              future: _results,
              builder: (context, snapshot) {
                if (_results == null) {
                  return const Text('Ketik minimal 2 karakter.');
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    semanticsLabel: 'Mencari kota',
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
                final cities = snapshot.data!;
                if (cities.isEmpty) return const Text('Kota tidak ditemukan.');
                return ListView(
                  shrinkWrap: true,
                  children: [
                    for (final city in cities)
                      ListTile(
                        title: Text(city.label),
                        onTap: () => Navigator.pop(context, city),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
    ],
  );
}
