import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'pill_button.dart';

/// One choice in an [OptionGroup].
class OptionItem<T> {
  const OptionItem(this.value, this.label, this.tone);

  final T value;
  final String label;
  final ButtonTone tone;
}

/// A labelled group of pill chips where exactly one is selected
/// (New Game: Play as / Difficulty). Lays out [columns] per row.
class OptionGroup<T> extends StatelessWidget {
  const OptionGroup({
    super.key,
    required this.label,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.columns = 3,
  });

  final String label;
  final List<OptionItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final rows = <List<OptionItem<T>>>[
      for (var i = 0; i < items.length; i += columns)
        items.sublist(i, (i + columns).clamp(0, items.length)),
    ];
    return Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(label.toUpperCase(), style: AppTextStyles.overline),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  for (final (i, item) in row.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PillButton(
                        label: item.label,
                        // Glass until chosen; the choice lights up in its colour.
                        tone: item.value == selected
                            ? (item.tone == ButtonTone.neutral ? ButtonTone.primary : item.tone)
                            : ButtonTone.neutral,
                        compact: true,
                        selected: item.value == selected,
                        icon: item.value == selected ? Icons.check_rounded : null,
                        onPressed: () => onChanged(item.value),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
