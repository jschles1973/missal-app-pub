// The Calendar's year grid, opened from the month title (R6.9).

import 'package:flutter/material.dart';

import '../../ui/theme/materials.dart';
import '../../ui/widgets/surface/raised.dart';

/// Flutter's year grid, 2000 to 2100, the chosen year on the style's active face (Jason).
Future<int?> pickYear(BuildContext context, DateTime month) => showDialog<int>(
  context: context,
  builder: (context) {
    final m = context.material;
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: RaisedSurface(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          height: 360,
          child: Theme(
            data: theme.copyWith(
              datePickerTheme: DatePickerThemeData(
                yearForegroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected)
                      ? m.activeInk
                      : m.cardInk,
                ),
                yearBackgroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? m.activeHi : null,
                ),
                yearShape: WidgetStateProperty.all(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            child: YearPicker(
              key: const Key('year-grid'),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100, 12, 31),
              selectedDate: month,
              currentDate: month,
              onChanged: (d) => Navigator.pop(context, d.year),
            ),
          ),
        ),
      ),
    );
  },
);
