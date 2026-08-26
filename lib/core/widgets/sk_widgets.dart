import 'package:flutter/material.dart';
import '../../app/theme/sk_theme.dart';

/// Logo Sepurku (ikon Mega Mendung + Sepur) dengan ukuran fleksibel.
class SkLogo extends StatelessWidget {
  const SkLogo({super.key, this.size = 44, this.borderRadius = 12});
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/branding/sk_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: SkColors.of(context).primary,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Icon(Icons.train_rounded, color: Colors.white, size: size * 0.56),
        ),
      ),
    );
  }
}

/// Header atmosferik Cirebon Heritage Modern (gradien navy-teal + motif awan Mega Mendung).
class SkHeroHeader extends StatelessWidget {
  const SkHeroHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: c.heroGradient,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: c.primary.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          painter: const MegaMendungAccentPainter(color: Colors.white, opacity: 0.13),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Kartu berkontur lembut ala Cirebon Heritage Modern dengan bayangan halus dan border rapi.
class SkCard extends StatelessWidget {
  const SkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.color,
    this.radius = 22,
    this.showBatikAccent = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final double radius;
  final bool showBatikAccent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final bg = color ?? c.surface;
    Widget inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border.withValues(alpha: 0.85)),
        boxShadow: c.cardShadow,
      ),
      child: child,
    );

    if (showBatikAccent) {
      inner = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          painter: MegaMendungAccentPainter(color: c.primaryTeal, opacity: c.isDark ? 0.16 : 0.07),
          child: inner,
        ),
      );
    }

    if (onTap != null) {
      inner = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: inner,
        ),
      );
    }

    return Padding(padding: margin, child: inner);
  }
}

/// Label section di atas kartu grup.
class SkSectionLabel extends StatelessWidget {
  const SkSectionLabel(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(4, 16, 4, 8)});
  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 3,
            height: 13,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              gradient: c.heroGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: c.textSecondary,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu grup daftar bertipe Settings/Profil berkontur lembut.
class SkGroupedListCard extends StatelessWidget {
  const SkGroupedListCard({super.key, required this.children, this.radius = 22});
  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border.withValues(alpha: 0.85)),
        boxShadow: c.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 64, color: c.border.withValues(alpha: 0.7)),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Baris menu di dalam SkGroupedListCard.
class SkMenuRow extends StatelessWidget {
  const SkMenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailing,
    this.iconColor,
    this.iconBg,
    this.titleColor,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailing;
  final Color? iconColor;
  final Color? iconBg;
  final Color? titleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg ?? c.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor ?? c.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? c.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              Text(trailingText!, style: TextStyle(fontSize: 13.5, color: c.textSecondary)),
              const SizedBox(width: 4),
            ],
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: c.textSecondary, size: 22),
          ],
        ),
      ),
    );
  }
}

enum SkBadgeTone { primary, amber, rose, green, neutral }

/// Pill badge kecil dengan ikon opsional & support onTap interaktif.
class SkPillBadge extends StatelessWidget {
  const SkPillBadge({
    super.key,
    required this.label,
    this.icon,
    this.tone = SkBadgeTone.primary,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final SkBadgeTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final (bg, fg) = switch (tone) {
      SkBadgeTone.primary => (c.primarySoft, c.primary),
      SkBadgeTone.amber => (c.badgeAmberBg, c.badgeAmberFg),
      SkBadgeTone.rose => (c.badgeRoseBg, c.badgeRoseFg),
      SkBadgeTone.green => (c.badgeGreenBg, c.badgeGreenFg),
      SkBadgeTone.neutral => (c.surfaceAlt, c.textSecondary),
    };

    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: child,
      ),
    );
  }
}

/// Garis vertikal dua titik (asal → tujuan) ala kartu rute Sepurku.
class SkRouteDots extends StatelessWidget {
  const SkRouteDots({
    super.key,
    this.height = 24,
    this.active = true,
    this.topColor,
    this.bottomColor,
  });

  final double height;
  final bool active;
  final Color? topColor;
  final Color? bottomColor;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final top = topColor ?? (active ? c.accent : c.border);
    final bot = bottomColor ?? (active ? c.primaryTeal : c.border);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: top, shape: BoxShape.circle),
        ),
        Container(
          width: 2,
          height: height,
          color: active ? top.withValues(alpha: 0.45) : c.border,
        ),
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: active ? bot : Colors.transparent,
            border: Border.all(color: bot, width: 2),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

/// Segmented pill switcher dua opsi.
class SkSegmentedToggle extends StatelessWidget {
  const SkSegmentedToggle({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.isRightSelected,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool isRightSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
        boxShadow: c.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(child: _item(context, leftLabel, !isRightSelected, () => onChanged(false), c)),
          Expanded(child: _item(context, rightLabel, isRightSelected, () => onChanged(true), c)),
        ],
      ),
    );
  }

  Widget _item(BuildContext ctx, String text, bool selected, VoidCallback tap, SkColors c) {
    return GestureDetector(
      onTap: tap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          gradient: selected ? c.heroGradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: selected ? Colors.white : c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty state terpusat dengan ikon pill besar dan judul/deskripsi.
class SkEmptyState extends StatelessWidget {
  const SkEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: c.primary.withValues(alpha: 0.14)),
              ),
              child: Icon(icon, size: 28, color: c.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: c.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.45),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ] else if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
                child: SkPrimaryButton(label: actionLabel!, onPressed: onAction),
              ),
            ],
            if (secondaryLabel != null && onSecondary != null) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: onSecondary,
                child: Text(
                  secondaryLabel!,
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tombol utama Sepurku bergaya Cirebon Heritage Modern gradient full-width.
class SkPrimaryButton extends StatelessWidget {
  const SkPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final c = SkColors.of(context);
    final disabled = loading || onPressed == null;
    final child = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: disabled
              ? null
              : (backgroundColor != null
                  ? LinearGradient(colors: [backgroundColor!, backgroundColor!])
                  : c.heroGradient),
          color: disabled ? c.border : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: disabled
              ? null
              : [
                  BoxShadow(
                    color: (backgroundColor ?? c.primary).withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(16),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
