import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../theme/tokens.dart';

/// A flat surface: one border, no shadow stacking.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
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
  });

  final Money money;
  final double size;
  final FontWeight weight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      money.grouped,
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
                    fontSize: 13,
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
        button(Icons.remove, -1),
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
        button(Icons.add, 1),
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
