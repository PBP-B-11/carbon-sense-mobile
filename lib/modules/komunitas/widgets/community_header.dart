import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/cs_theme.dart';
import '../models/community_models.dart';
import 'community_style.dart';

class CommunityHeader extends StatelessWidget {
  const CommunityHeader({
    super.key,
    required this.searching,
    required this.onToggleSearch,
  });

  final bool searching;
  final VoidCallback onToggleSearch;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _title()),
        const SizedBox(width: 12),
        IconButton(
          tooltip: searching ? 'Tutup pencarian' : 'Cari postingan',
          onPressed: onToggleSearch,
          style: IconButton.styleFrom(
            fixedSize: const Size(44, 44),
            backgroundColor: csSurface,
            foregroundColor: csInk,
            side: const BorderSide(color: csInk, width: 2),
          ),
          icon: Icon(searching ? Icons.close : Icons.search),
        ),
      ],
    );
  }

  Widget _title() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Modul 4, Green Community', style: csEyebrow()),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text('Ruang cerita hijau', style: csDisplay()),
        ),
      ],
    );
  }
}

class CommunitySearchField extends StatelessWidget {
  const CommunitySearchField({
    super.key,
    required this.controller,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: color, width: width),
    );

    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: onSubmitted,
      // Server hanya membaca 100 karakter pertama.
      inputFormatters: [LengthLimitingTextInputFormatter(100)],
      style: communityText(15),
      decoration: InputDecoration(
        hintText: 'Cari isi, judul berita, atau penulis',
        hintStyle: communityText(15, color: csMuted),
        prefixIcon: const Icon(Icons.search, color: csMuted),
        filled: true,
        fillColor: csSurface,
        enabledBorder: border(csBorderDefault, 1.5),
        focusedBorder: border(csInk, 2),
      ),
    );
  }
}

/// Chip filter. `null` berarti semua kategori.
class CategoryFilter extends StatelessWidget {
  const CategoryFilter({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final PostCategory? selected;
  final ValueChanged<PostCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final category in <PostCategory?>[null, ...PostCategory.values])
          ChoiceChip(
            label: Text(category?.label ?? 'Semua'),
            selected: category == selected,
            onSelected: (_) => onSelected(category),
            showCheckmark: false,
            labelStyle: communityText(
              13,
              weight: FontWeight.w700,
              color: category == selected ? csSurface : csInk,
            ),
            color: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.selected) ? csInk : csSurface,
            ),
            side: BorderSide(
              color: category == selected ? csInk : csBorderDefault,
              width: 1.5,
            ),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}
