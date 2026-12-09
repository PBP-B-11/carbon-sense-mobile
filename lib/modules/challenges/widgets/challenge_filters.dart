import 'dart:async';

import 'package:flutter/material.dart';

import '../../shared/cs_theme.dart';
import 'challenge_style.dart';

/// Called with the text to search for. [force] is true when the user asked
/// for it explicitly (pressed "search"), so it must run even if the text did
/// not change.
typedef ChallengeSearchCallback = void Function(String text, {bool force});

/// How long the search box waits after the last key press before it searches.
/// Without this every letter would send a request; the Profil module uses the
/// same pause for its own search.
const challengeSearchDelay = Duration(milliseconds: 350);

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

  /// Called when the user stops typing, submits, or clears the search text.
  final ChallengeSearchCallback onSearch;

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
        borderRadius: challengePillRadius,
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
  final ChallengeSearchCallback onSearch;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Waits until the user pauses, so typing "sepeda" sends one request
  /// instead of six. Each key press restarts the wait.
  void _onTyping(String text) {
    // Rebuild so the clear button shows and hides as the text changes.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(
      challengeSearchDelay,
      () => widget.onSearch(widget.controller.text),
    );
  }

  /// Search now. Cancels the pending wait so it cannot fire a second time.
  void _searchNow(String text, {bool force = false}) {
    _debounce?.cancel();
    widget.onSearch(text, force: force);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      textInputAction: TextInputAction.search,
      onSubmitted: (text) => _searchNow(text, force: true),
      onChanged: _onTyping,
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
                  _searchNow('');
                },
              ),
        filled: true,
        fillColor: csSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: challengePillRadius,
          borderSide: const BorderSide(color: csBorderDefault),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: challengePillRadius,
          borderSide: const BorderSide(color: csBorderSubtle),
        ),
      ),
    );
  }
}
