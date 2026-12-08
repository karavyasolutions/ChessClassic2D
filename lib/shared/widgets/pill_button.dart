import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/haptics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Colour role of a [PillButton], matching the PDF mockups.
enum ButtonTone {
  /// Green — main positive action (Play Computer, Start, Resume).
  primary(AppColors.green),

  /// Blue — secondary action (Two Players, Hint, Save Game).
  secondary(AppColors.blue),

  /// Red — destructive action (Resign, Delete, Home from a game).
  destructive(AppColors.red),

  /// Red, non-destructive emphasis (Puzzles on Home).
  accent(AppColors.red),

  /// Purple — neutral navigation (Saved Games, Settings, Back, Undo).
  neutral(AppColors.deepPurple),

  /// Gold — Continue an unfinished game.
  highlight(AppColors.gold);

  const ButtonTone(this.color);
  final Color color;

  Color get foreground => this == highlight ? AppColors.navy : AppColors.textPrimary;
}

/// Rounded pill button with press-scale feedback and haptics.
class PillButton extends ConsumerStatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = ButtonTone.primary,
    this.icon,
    this.compact = false,
    this.selected = false,
  });

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final IconData? icon;

  /// Smaller height for in-game controls and option chips.
  final bool compact;

  /// Draws a gold ring — used by option groups (e.g. selected difficulty).
  final bool selected;

  @override
  ConsumerState<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends ConsumerState<PillButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_enabled && value != _pressed) setState(() => _pressed = value);
  }

  void _handleTap() {
    ref.read(hapticsProvider).tap();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    final bg = _enabled ? tone.color : AppColors.surface;
    final fg = _enabled ? tone.foreground : AppColors.textDisabled;
    final height = widget.compact ? 40.0 : 50.0;

    return Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.label,
      onTap: _enabled ? _handleTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _enabled ? _handleTap : null,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: BoxConstraints(minHeight: height < AppSpacing.minTouchTarget ? AppSpacing.minTouchTarget : height),
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? AppSpacing.md : AppSpacing.lg),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
              border: widget.selected ? Border.all(color: AppColors.gold, width: 3) : null,
              boxShadow: _enabled && !_pressed
                  ? const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 4)]
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: fg, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    widget.compact ? widget.label : widget.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.button.copyWith(
                      color: fg,
                      fontSize: widget.compact ? 14 : 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
