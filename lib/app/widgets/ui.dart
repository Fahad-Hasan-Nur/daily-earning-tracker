import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// The horizontal inset of page content.
const pagePadding = EdgeInsets.symmetric(horizontal: 20);

/// The app's wallet mark on an indigo tile.
class BrandMark extends StatelessWidget {
  final double size;
  final bool glow;

  const BrandMark({super.key, this.size = 32, this.glow = false});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryContainer, AppColors.indigoGlow],
          ),
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: AppColors.indigoGlow.withValues(alpha: 0.45),
                    blurRadius: 36,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Icon(
          Icons.account_balance_wallet_outlined,
          size: size * 0.5,
          color: AppColors.onPrimary,
        ),
      ),
    );
  }
}

/// The bar at the top of every screen. Shows a back button instead of the
/// brand mark when [onBack] is set, and the profile avatar when [onProfile]
/// is set.
class AppHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onProfile;

  const AppHeader({
    super.key,
    required this.title,
    this.onBack,
    this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final back = onBack;
    final profile = onProfile;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLowest,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: EdgeInsets.only(left: back == null ? 20 : 4, right: 8),
            child: Row(
              children: [
                if (back != null)
                  IconButton(
                    onPressed: back,
                    tooltip: 'Back',
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.onSurface,
                    ),
                  )
                else
                  const BrandMark(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAILY INCOME TRACKER',
                        style: AppText.labelXs(color: AppColors.primary),
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: AppText.headlineSm(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (profile != null)
                  IconButton(
                    onPressed: profile,
                    tooltip: 'Profile',
                    icon: const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        Icons.person_rounded,
                        size: 18,
                        color: AppColors.onPrimary,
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

/// A screen opened on top of the tabs, with a back button and no nav bar.
class PushedPage extends StatelessWidget {
  final String title;
  final Widget body;

  const PushedPage({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AppHeader(
            title: title,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(child: SafeArea(top: false, child: body)),
        ],
      ),
    );
  }
}

/// The hero card at the top of a screen, lit by two soft coloured glows.
class GlowCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color glow;
  final Color secondGlow;
  final EdgeInsetsGeometry padding;

  const GlowCard({
    super.key,
    required this.child,
    this.onTap,
    this.glow = AppColors.income,
    this.secondGlow = AppColors.primary,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          // Lets the content fill the card's width rather than shrink to fit.
          fit: StackFit.passthrough,
          children: [
            Positioned(
              top: -80,
              right: -80,
              child: _Glow(color: glow, size: 230),
            ),
            Positioned(
              bottom: -80,
              left: -80,
              child: _Glow(color: secondGlow, size: 210),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;

  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.14), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// A plain rounded card, optionally tappable.
class SurfaceCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;

  const SurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = AppColors.surfaceLow,
    this.padding = const EdgeInsets.all(16),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A section title, with an optional count badge and a small caption on the
/// right.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? badge;
  final String? caption;
  final Color captionColor;

  const SectionHeader(
    this.title, {
    super.key,
    this.badge,
    this.caption,
    this.captionColor = AppColors.onSurfaceVariant,
  });

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    final caption = this.caption;

    // The title takes all the room the caption leaves, and only truncates
    // when there truly isn't enough.
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: AppText.headlineSm(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Pill(
                  badge,
                  color: AppColors.onSurfaceVariant,
                  background: AppColors.surface,
                ),
              ],
            ],
          ),
        ),
        if (caption != null) ...[
          const SizedBox(width: 8),
          Text(
            caption.toUpperCase(),
            style: AppText.labelXs(color: captionColor),
          ),
        ],
      ],
    );
  }
}

/// A small rounded label, tinted with [color] unless [background] is given.
class Pill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? background;
  final IconData? icon;

  const Pill(
    this.label, {
    super.key,
    required this.color,
    this.background,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelXs(color: color, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;

  const Dot({super.key, required this.color, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// An icon on a rounded tile tinted with its colour.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color? background;

  const IconTile(
    this.icon, {
    super.key,
    required this.color,
    this.size = 40,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// A day of the month above its short month name, such as `01` over `NOV`.
class DateTile extends StatelessWidget {
  final DateTime date;
  final Color background;

  const DateTile(
    this.date, {
    super.key,
    this.background = AppColors.surfaceHigh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 54,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            DateFormat('dd').format(date),
            style: AppText.headlineMd(tabular: true),
          ),
          Text(
            DateFormat('MMM').format(date).toUpperCase(),
            style: AppText.labelXs(),
          ),
        ],
      ),
    );
  }
}

/// One figure in a row of totals, such as the month's inflow.
class StatPillar extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  /// The value's colour, when it shouldn't match the icon.
  final Color? valueColor;
  final String? caption;
  final bool centered;

  /// Colours the label like the icon, for the louder hero cards.
  final bool colorLabel;
  final Color background;

  const StatPillar({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.valueColor,
    this.caption,
    this.centered = false,
    this.colorLabel = false,
    this.background = AppColors.surfaceLow,
  });

  @override
  Widget build(BuildContext context) {
    final caption = this.caption;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: centered
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              // Shrinks a little on narrow phones rather than cutting the
              // label off.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppText.labelXs(
                      color: colorLabel ? color : AppColors.onSurfaceVariant,
                      weight: colorLabel ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: centered ? Alignment.center : Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.labelLg(
                color: valueColor ?? color,
                weight: FontWeight.w700,
                tabular: true,
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelXs(weight: FontWeight.w400),
            ),
          ],
        ],
      ),
    );
  }
}

/// A headline balance. The taka symbol is drawn smaller and dimmer than the
/// figure, so the magnitude stands out, and negative balances turn red.
class BigAmount extends StatelessWidget {
  final double value;
  final bool centered;

  const BigAmount(this.value, {super.key, this.centered = false});

  @override
  Widget build(BuildContext context) {
    final parts = amountParts(value);
    final color = parts.sign == '-' ? AppColors.expense : AppColors.onSurface;
    final style = AppText.display(color: color);
    final symbolStyle = AppText.display(
      color: color.withValues(alpha: 0.8),
    ).copyWith(fontSize: 23);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: centered ? Alignment.center : Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: parts.sign, style: style),
            TextSpan(text: '৳ ', style: symbolStyle),
            TextSpan(text: parts.digits, style: style),
          ],
        ),
      ),
    );
  }
}

/// A row of mutually exclusive options, such as the transaction type.
class SegmentedTabs<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color background;
  final Color selectedColor;
  final Color selectedTextColor;

  const SegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.background = AppColors.surfaceLowest,
    this.selectedColor = AppColors.primary,
    this.selectedTextColor = AppColors.onPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (value, label) in items)
            Expanded(
              child: _Segment(
                label: label,
                selected: value == selected,
                selectedColor: selectedColor,
                selectedTextColor: selectedTextColor,
                onTap: () => onChanged(value),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final Color selectedTextColor;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.selectedTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? selectedColor : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Center(
              // Keeps longer labels on one line on narrow phones.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppText.labelMd(
                    color: selected
                        ? selectedTextColor
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final message = this.message;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppColors.outlineVariant),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.bodyLg(color: AppColors.onSurfaceVariant),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.bodySm(color: AppColors.outline),
            ),
          ],
        ],
      ),
    );
  }
}
