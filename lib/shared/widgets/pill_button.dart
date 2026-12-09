import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/haptics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Colour role of a [PillButton].
enum ButtonTone {
  /// Pink→violet — main positive action (Play Computer, Start, Resume).
  primary(AppGradients.primary, AppColors.pink),

  /// Sky→indigo — secondary action (Two Players, Hint, Review Game).
  secondary(AppGradients.secondary, AppColors.sky),

  /// Coral→crimson — destructive action (Resign, Leave).
  destructive(AppGradients.destructive, AppColors.red),

  /// Glass — neutral navigation (Settings, Back, Draw).
  neutral(null, AppColors.textPrimary);

  const ButtonTone(this.gradient, this.glow);

  /// `null` = translucent glass.
  final Gradient? gradient;

  /// Colour of the soft shadow under the button.
  final Color glow;

  Color get foreground => AppColors.textPrimary;
}

/// Rounded button with a gradient (or glass) fill, a soft coloured glow,
/// press-scale feedback and haptics.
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

  /// Draws a lime ring — used by option groups (e.g. selected difficulty).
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
    final fg = _enabled ? tone.foreground : AppColors.textDisabled;
    final height = widget.compact ? 44.0 : 54.0;
    final gradient = _enabled ? tone.gradient : null;
    final radius = BorderRadius.circular(widget.compact ? 14 : AppSpacing.buttonRadius);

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
              gradient: gradient,
              color: gradient == null ? (_enabled ? AppColors.deepPurple : AppColors.surface) : null,
              borderRadius: radius,
              border: widget.selected
                  ? Border.all(color: AppColors.lime, width: 2.5)
                  : gradient == null
                      ? Border.all(color: AppColors.outline)
                      : null,
              boxShadow: gradient != null && !_pressed
                  ? [BoxShadow(color: tone.glow.withValues(alpha: 0.26), offset: const Offset(0, 3), blurRadius: 14)]
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) Icon(widget.icon, color: fg, size: 20),
                // An empty label makes an icon-only button.
                if (widget.icon != null && widget.label.isNotEmpty) const SizedBox(width: AppSpacing.sm - 2),
                if (widget.label.isNotEmpty)
                  Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.button.copyWith(
                      color: fg,
                      fontSize: widget.compact ? 14 : 16,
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
