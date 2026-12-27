import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../theme/tokens.dart';

/// A flat surface: one border, no shadow stacking.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Insets.card),
    this.tonal = false,
  });

  final Widget child;
  final EdgeInsets padding;

  /// Tonal containers carry the hero figure; the plain surface carries lists.
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: tonal ? palette.tonal : palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: child,
    );
  }
}

/// Money with tabular figures, so columns line up and nothing jitters while
/// the cashier types.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.money, {
    super.key,
    this.size = 15,
    this.weight = FontWeight.w600,
    this.color,
    this.unit = false,
  });

  /// Draw the unit after the figure. Used once per screen, on the figure the
  /// screen is about - every other figure on it is bare.
  final bool unit;

  final Money money;
  final double size;
  final FontWeight weight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      unit ? '${money.grouped} $kCurrency' : money.grouped,
      style: TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color ?? kPalette.ink,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: kPalette.ink,
            ),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Segmented control, the iOS shape.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.labels,
    required this.value,
    required this.onChanged,
  });

  final List<String> labels;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.tint,
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: i == value ? palette.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(Radii.field - 3),
                  border: Border.all(
                    color: i == value ? palette.line : Colors.transparent,
                  ),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: i == value ? FontWeight.w600 : FontWeight.w400,
                    color: i == value ? palette.ink : palette.muted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Stepper with a big enough tap target for a busy counter.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.suffix,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    Widget button(IconData icon, int delta) => InkWell(
          onTap: () => onChanged(value + delta),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: palette.ink),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, -1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            suffix == null ? '$value' : '$value $suffix',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        button(Icons.add_rounded, 1),
      ],
    );
  }
}

const List<String> _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String arabicDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';

String todayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Days until an expiry date, negative once it has passed.
int daysToExpiry(String isoDate, DateTime now) {
  final parsed = DateTime.tryParse(isoDate);
  if (parsed == null) return 9999;
  return parsed.difference(DateTime(now.year, now.month, now.day)).inDays;
}

/// A grouped list drawn the way the screens are: one surface, separators that
/// start after the leading icon rather than running edge to edge.
class InsetList extends StatelessWidget {
  const InsetList({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding:
                const EdgeInsetsDirectional.only(start: Sizes.separatorInset),
            child: Container(height: 1, color: palette.line),
          ),
        );
      }
      rows.add(children[i]);
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      padding: padding ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: rows,
      ),
    );
  }
}

/// One line of an [InsetList]: title, subtitle, badge, trailing figure.
class InsetRow extends StatelessWidget {
  const InsetRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.badge,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final Widget? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: palette.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: palette.muted),
                      ),
                    ),
                ],
              ),
            ),
            if (badge != null) ...[const SizedBox(width: 8), badge!],
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    );
  }
}

enum Tone { neutral, accent, warm, hot }

/// The badge rule in one place: neutral for normal, amber for a warning, red
/// for something already wrong. No colour without meaning.
class ToneBadge extends StatelessWidget {
  const ToneBadge(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final background = switch (tone) {
      Tone.warm => palette.warm,
      Tone.hot => palette.hot,
      Tone.accent => palette.tint,
      Tone.neutral => palette.tint,
    };
    final foreground = switch (tone) {
      Tone.warm => palette.onWarm,
      Tone.hot => palette.onHot,
      Tone.accent => palette.accent,
      Tone.neutral => palette.muted,
    };
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

/// The two alert tiles under the hero: amber for a warning, red for a fault.
class AlertTile extends StatelessWidget {
  const AlertTile({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
    this.hot = false,
    this.onTap,
  });

  final String label;
  final String value;
  final String hint;
  final bool hot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final foreground = hot ? palette.onHot : palette.onWarm;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.card),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: Insets.tile, vertical: 13),
        decoration: BoxDecoration(
          color: hot ? palette.hot : palette.warm,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 11.5, color: palette.muted)),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(hint,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: foreground)),
          ],
        ),
      ),
    );
  }
}

/// A small figure under the lists: cost, profit, a count.
class StatBox extends StatelessWidget {
  const StatBox({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: palette.muted)),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: color ?? palette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}


/// Arabic counts for tickets: one فاتورة, two فاتورتين, three to ten فواتير,
/// and فاتورة again from eleven up.
String invoicesWord(int count) {
  if (count == 2) return 'فاتورتين';
  if (count >= 3 && count <= 10) return 'فواتير';
  return 'فاتورة';
}
