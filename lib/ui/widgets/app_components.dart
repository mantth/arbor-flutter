import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Shared spacing / radius tokens aligned with the React Tailwind UI.
class AppRadius {
  static const sm = 8.0;
  static const md = 10.0;
  static const lg = 12.0;
  static const xl = 14.0;
  static const xxl = 16.0;
  static const pill = 999.0;
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.radius = AppRadius.xxl,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final bg = color ?? c.surface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!),
    );
    if (onTap == null) {
      return Container(padding: padding, decoration: ShapeDecoration(color: bg, shape: shape), child: child);
    }
    return Material(
      color: bg,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.tooltip,
    this.onTap,
    this.active = false,
    this.size = 30,
    this.iconSize = 16,
    this.color,
    this.background,
    this.radius = 8,
  });

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool active;
  final double size;
  final double iconSize;
  final Color? color;
  final Color? background;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final fg = color ?? (active ? Colors.white : c.textSecondary);
    final bg = background ?? (active ? c.accent : Colors.transparent);
    final button = Material(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: fg),
        ),
      ),
    );
    if (tooltip == null || tooltip!.isEmpty) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

enum AppButtonTone { primary, secondary, ghost, danger, soft }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.tone = AppButtonTone.primary,
    this.compact = false,
    this.loading = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonTone tone;
  final bool compact;
  final bool loading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final bg = switch (tone) {
      AppButtonTone.primary => c.accent,
      AppButtonTone.secondary => c.controlBg,
      AppButtonTone.ghost => Colors.transparent,
      AppButtonTone.danger => c.rose.withValues(alpha: 0.12),
      AppButtonTone.soft => c.accentSoft,
    };
    final fg = switch (tone) {
      AppButtonTone.primary => Colors.white,
      AppButtonTone.secondary => c.textPrimary,
      AppButtonTone.ghost => c.textSecondary,
      AppButtonTone.danger => c.rose,
      AppButtonTone.soft => c.accentSoftText,
    };
    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: compact ? 14 : 16, color: fg),
        if ((loading || icon != null) && label.isNotEmpty) const SizedBox(width: 6),
        if (label.isNotEmpty)
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
      ],
    );
    return Material(
      color: onPressed == null ? bg.withValues(alpha: 0.5) : bg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onPressed == null || loading ? null : onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 6 : 9,
          ),
          child: child,
        ),
      ),
    );
  }
}

class PillBadge extends StatelessWidget {
  const PillBadge({
    super.key,
    required this.text,
    this.color,
    this.textColor,
  });

  final String text;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final bg = color ?? c.controlBg;
    final fg = textColor ?? c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.leading,
    this.trailing = const [],
    this.showDivider = true,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: showDivider
          ? BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.border)),
            )
          : null,
      child: Row(
        children: [
          ?leading,
          if (icon != null) ...[
            Icon(icon, size: 18, color: c.accent),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
              ],
            ),
          ),
          for (final widget in trailing) ...[const SizedBox(width: 4), widget],
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon,
    this.action,
  });

  final String message;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 30, color: c.textMuted.withValues(alpha: 0.7)),
              const SizedBox(height: 10),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: c.textMuted),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.rose.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 15, color: c.rose),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 11.5, color: c.rose),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(retryLabel ?? 'Retry', style: TextStyle(fontSize: 11.5, color: c.rose)),
            ),
          if (onDismiss != null)
            InkWell(
              onTap: onDismiss,
              child: Icon(Icons.close_rounded, size: 15, color: c.rose),
            ),
        ],
      ),
    );
  }
}

class AppSelectOption<T> {
  const AppSelectOption({required this.value, required this.label, this.group});
  final T value;
  final String label;
  final String? group;
}

/// Compact styled dropdown matching Web PopupSelect.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder,
    this.width,
    this.dense = false,
    this.tooltip,
  });

  final T value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final String? placeholder;
  final double? width;
  final bool dense;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    final current = options.where((o) => o.value == value).toList();
    final label = current.isNotEmpty ? current.first.label : (placeholder ?? '');
    final widget = PopupMenuButton<T>(
      tooltip: tooltip ?? '',
      initialValue: value,
      onSelected: onChanged,
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      itemBuilder: (_) => [
        for (final option in options)
          PopupMenuItem<T>(
            value: option.value,
            height: 36,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: option.value == value ? FontWeight.w600 : FontWeight.w400,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                if (option.value == value)
                  Icon(Icons.check_rounded, size: 14, color: c.accent),
              ],
            ),
          ),
      ],
      child: Container(
        constraints: width == null ? null : BoxConstraints(maxWidth: width!),
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 10,
          vertical: dense ? 4 : 7,
        ),
        decoration: BoxDecoration(
          color: c.controlBg,
          borderRadius: BorderRadius.circular(dense ? AppRadius.sm : AppRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: dense ? 11 : 12,
                  fontWeight: FontWeight.w500,
                  color: c.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Icon(Icons.expand_more_rounded, size: dense ? 14 : 16, color: c.textMuted),
          ],
        ),
      ),
    );
    return widget;
  }
}

/// Adaptive modal: centered dialog on wide screens, bottom sheet on phones.
Future<T?> showAppModal<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, bool isSheet) builder,
  bool dismissible = true,
  bool isScrollControlled = true,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final isSheet = width < 768;
  if (isSheet) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      isDismissible: dismissible,
      enableDrag: dismissible,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = ArborColors.of(ctx);
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Material(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
                ),
                child: builder(ctx, true),
              ),
            ),
          ),
        );
      },
    );
  }
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: (ctx) {
      final c = ArborColors.of(ctx);
      return Dialog(
        backgroundColor: c.surface,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: builder(ctx, false),
        ),
      );
    },
  );
}

class AppModalHeader extends StatelessWidget {
  const AppModalHeader({
    super.key,
    required this.title,
    this.icon,
    this.onClose,
    this.trailing,
  });

  final String title;
  final IconData? icon;
  final VoidCallback? onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = ArborColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: c.accent),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ),
          ?trailing,
          if (onClose != null)
            AppIconButton(icon: Icons.close_rounded, onTap: onClose, tooltip: ''),
        ],
      ),
    );
  }
}

/// Confirmation dialog shared across screens (adaptive).
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool danger = false,
}) async {
  final c = ArborColors.of(context);
  final result = await showAppModal<bool>(
    context,
    builder: (ctx, isSheet) => Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: c.textSecondary),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                label: cancelLabel,
                tone: AppButtonTone.ghost,
                compact: true,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: confirmLabel,
                tone: danger ? AppButtonTone.danger : AppButtonTone.primary,
                compact: true,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result == true;
}
