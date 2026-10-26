import 'package:flutter/material.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/core/countries/countries.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';

/// A searchable list of countries; returns the chosen one, or null.
Future<Country?> showCountryPicker(
  BuildContext context, {
  required AppContent content,
  String? selectedCode,
}) =>
    showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _CountryPicker(content: content, selectedCode: selectedCode),
    );

/// Lowercase ASCII, so "turkiye" finds "Türkiye" and "Turkey".
String _fold(String value) => value
    .toLowerCase()
    .replaceAll('ı', 'i')
    .replaceAll('i̇', 'i')
    .replaceAll('ş', 's')
    .replaceAll('ğ', 'g')
    .replaceAll('ç', 'c')
    .replaceAll('ö', 'o')
    .replaceAll('ü', 'u')
    .replaceAll('â', 'a')
    .replaceAll('é', 'e');

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({required this.content, this.selectedCode});

  final AppContent content;
  final String? selectedCode;

  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  var _query = '';

  late final List<Country> _sorted = () {
    final locale = widget.content.locale;
    final list = [...countries]..sort(
        (a, b) => _fold(a.name(locale)).compareTo(_fold(b.name(locale))),
      );
    // Most travellers here live in Türkiye; keep it one tap away.
    final turkey = list.indexWhere((country) => country.code == 'TR');
    if (turkey > 0) list.insert(0, list.removeAt(turkey));
    return list;
  }();

  @override
  Widget build(BuildContext context) {
    final locale = widget.content.locale;
    final query = _fold(_query.trim());
    final visible = query.isEmpty
        ? _sorted
        : _sorted
            .where(
              (country) =>
                  _fold(country.nameTr).contains(query) ||
                  _fold(country.nameEn).contains(query) ||
                  country.code.toLowerCase() == query,
            )
            .toList(growable: false);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.content.text('country.searchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(
                bottom: 16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final country = visible[index];
                final selected = country.code == widget.selectedCode;
                return ListTile(
                  leading: Text(country.flag, style: AppTypography.emojiMedium),
                  title: Text(country.name(locale)),
                  trailing: selected
                      ? const Icon(Icons.check_rounded, color: AppColors.cyan)
                      : null,
                  selected: selected,
                  onTap: () => Navigator.pop(context, country),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
