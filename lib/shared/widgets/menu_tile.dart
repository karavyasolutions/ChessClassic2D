import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/haptics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// A large tappable card for the Home menu: icon bubble, title and an
/// optional subtitle, on a gradient (or glass when [gradient] is null).
class MenuTile extends ConsumerStatefulWidget {
  const MenuTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.gradient,
    this.glow = AppColors.violet,
    this.large = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color glow;

  /// Wide hero card with the icon on the right.
  final bool large;

  @override
  ConsumerState<MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends ConsumerState<MenuTile> {
  bool _pressed = false;

  void _tap() {
    ref.read(hapticsProvider).tap();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final glass = widget.gradient == null;
    final iconBubble = Container(
      width: widget.large ? 52 : 40,
      height: widget.large ? 52 : 40,
      decoration: BoxDecoration(
        color: glass ? AppColors.surfaceStrong : const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(widget.large ? 16 : 13),
      ),
      child: Icon(widget.icon, color: AppColors.textPrimary, size: widget.large ? 28 : 22),
    );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sectionLabel.copyWith(fontSize: widget.large ? 20 : 16, fontWeight: FontWeight.w700),
        ),
        if (widget.subtitle != null)
          Text(
            widget.subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: glass ? AppColors.textSecondary : const Color(0xE6FFFFFF)),
          ),
      ],
    );

    return Semantics(
      button: true,
      label: widget.title,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _tap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 100),
          child: Container(
            constraints: BoxConstraints(minHeight: widget.large ? 96 : 76),
            padding: EdgeInsets.all(widget.large ? 18 : 14),
            decoration: BoxDecoration(
              gradient: widget.gradient,
              color: glass ? AppColors.surface : null,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: glass ? Border.all(color: AppColors.outline) : null,
              boxShadow: glass || _pressed
                  ? null
                  : [BoxShadow(color: widget.glow.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: widget.large
                ? Row(children: [Expanded(child: texts), const SizedBox(width: AppSpacing.md), iconBubble])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [iconBubble, const SizedBox(height: AppSpacing.sm + 2), texts],
                  ),
          ),
        ),
      ),
    );
  }
}
