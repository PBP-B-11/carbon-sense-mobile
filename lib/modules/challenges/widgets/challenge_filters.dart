import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';

/// Search box, sort menu and category chips above the challenge list.
///
/// It keeps no state of its own: the page owns the search text, [category]
/// and [sort], and is told about every change through the callbacks.
class ChallengeFilterBar extends StatelessWidget {
  const ChallengeFilterBar({
    super.key,
    required this.searchController,
    required this.category,
    required this.sort,
    required this.onSearch,
    required this.onCategoryChanged,
    required this.onSortChanged,
  });

  final TextEditingController searchController;

  /// Selected category value ('' = all).
  final String category;

  /// Selected sort value ('' = default order).
  final String sort;

  /// Called when the user submits or clears the search text.
  final VoidCallback onSearch;

  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSortChanged;

  // (value sent to the server, label shown to the user)
  static const _categories = [
    ('', 'Semua'),
    ('transportasi', 'Transportasi'),
    ('energi', 'Energi'),
    ('makanan', 'Makanan'),
  ];

  static const _sorts = [
    ('', 'Urutan default'),
    ('poin', 'Poin tertinggi'),
    ('durasi', 'Durasi terpendek'),
    ('peserta', 'Peserta terbanyak'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _SearchField(
                controller: searchController,
                onSearch: onSearch,
              ),
            ),
            const SizedBox(width: 8),
            _sortMenu(),
          ],
        ),
        const SizedBox(height: 10),
        _categoryChips(),
      ],
    );
  }

  Widget _sortMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Urutkan',
      initialValue: sort,
      onSelected: onSortChanged,
      itemBuilder: (_) => [
        for (final (value, label) in _sorts)
          PopupMenuItem(value: value, child: Text(label)),
      ],
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: csSurface,
          shape: BoxShape.circle,
          border: Border.all(color: csBorderSubtle),
        ),
        child: const Icon(Icons.sort, color: csInk),
      ),
    );
  }

  Widget _categoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in _categories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _categoryChip(value, label),
            ),
        ],
      ),
    );
  }

  Widget _categoryChip(String value, String label) {
    final selected = category == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? csOnDark : csInk,
        ),
      ),
      selected: selected,
      selectedColor: csInk,
      backgroundColor: csSurface,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: selected ? csInk : csBorderDefault, width: 1.5),
      ),
      onSelected: (_) => onCategoryChanged(value),
    );
  }
}

/// Rounded search field with a clear button that appears once there is text.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller, required this.onSearch});

  final TextEditingController controller;
  final VoidCallback onSearch;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => widget.onSearch(),
      // Rebuild so the clear button shows and hides as the text changes.
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Cari tantangan...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: widget.controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.clear),
                onPressed: () {
                  widget.controller.clear();
                  setState(() {});
                  widget.onSearch();
                },
              ),
        filled: true,
        fillColor: csSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: csBorderDefault),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: csBorderSubtle),
        ),
      ),
    );
  }
}
