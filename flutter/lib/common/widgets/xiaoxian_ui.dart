import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/consts.dart';

/// A white card with a 1px divider border and 12px rounded corners.
class XCard extends StatelessWidget {
  const XCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(XSpacing.lg),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Padding(padding: padding, child: child);
    return Material(
      color: isDark ? XColors.surfaceDark : XColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(XRadii.card),
        side: BorderSide(color: isDark ? XColors.dividerDark : XColors.divider),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// A text field with 8px rounded corners and a primary-colored focus border.
class XTextField extends StatelessWidget {
  const XTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.labelText,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? labelText;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? XColors.dividerDark : XColors.divider;

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(XRadii.input),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      enabled: enabled,
      autofocus: autofocus,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: XText.body.copyWith(color: theme.colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: hintText,
        labelText: labelText,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: isDark ? XColors.surfaceDark : XColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: XSpacing.md,
          vertical: XSpacing.md,
        ),
        enabledBorder: border(borderColor),
        focusedBorder: border(XColors.primary, 1.5),
        disabledBorder: border(borderColor),
        errorBorder: border(theme.colorScheme.error),
        focusedErrorBorder: border(theme.colorScheme.error, 1.5),
      ),
    );
  }
}

/// A primary-colored filled button, 44px high, with a clear disabled state.
class XPrimaryButton extends StatelessWidget {
  const XPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final content = icon == null
        ? Text(label, style: XText.button)
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: XSpacing.sm),
              Text(label, style: XText.button),
            ],
          );
    final button = SizedBox(
      height: 44,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: XColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: XColors.primary.withOpacity(0.4),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: XSpacing.lg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(XRadii.input),
          ),
        ),
        child: content,
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A device row with a leading icon, title, subtitle and trailing status.
class XDeviceTile extends StatelessWidget {
  const XDeviceTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary = theme.colorScheme.onSurfaceVariant;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(XRadii.input),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: XSpacing.md,
            vertical: XSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 24, color: XColors.primary),
              const SizedBox(width: XSpacing.md),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: XText.body.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: XSpacing.xs),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: XText.caption.copyWith(color: textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: XSpacing.md),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A group title used above a list of cards or device rows.
class XSectionHeader extends StatelessWidget {
  const XSectionHeader(this.title, {super.key, this.padding});

  final String title;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ??
          const EdgeInsets.fromLTRB(
            XSpacing.xs,
            XSpacing.lg,
            XSpacing.xs,
            XSpacing.sm,
          ),
      child: Text(
        title,
        style: XText.sectionHeader.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A centered icon and message, with an optional text action button.
class XEmptyState extends StatelessWidget {
  const XEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textSecondary = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(XSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: textSecondary),
            const SizedBox(height: XSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: XText.body.copyWith(color: textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: XSpacing.lg),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(foregroundColor: XColors.primary),
                child: Text(actionLabel!, style: XText.button),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
