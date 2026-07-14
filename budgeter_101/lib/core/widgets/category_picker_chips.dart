import 'package:flutter/material.dart';

import '../../core/color_utils.dart';
import '../../domain/models/category_hierarchy.dart';

class CategoryPickerChips extends StatelessWidget {
  const CategoryPickerChips({
    super.key,
    required this.rows,
    required this.selectedId,
    required this.onSelected,
  });

  final List<CategoryRow> rows;
  final int? selectedId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: rows.map((row) {
        final c = row.category;
        final selected = selectedId == c.id;
        return ChoiceChip(
          avatar: row.depth == 0
              ? CircleAvatar(
                  radius: 10,
                  backgroundColor: colorFromHex(c.color),
                )
              : null,
          label: Text(row.indentedName.trimLeft()),
          selected: selected,
          onSelected: (_) => onSelected(c.id),
        );
      }).toList(),
    );
  }
}
