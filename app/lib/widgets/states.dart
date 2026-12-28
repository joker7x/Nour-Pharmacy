import 'package:flutter/material.dart';
import 'package:pharma_core/pharma_core.dart';

import '../theme/tokens.dart';

/// The one empty state the whole app uses: it says what is missing, why it is
/// missing (the filter that emptied it), how many things exist behind that
/// filter, and gives one button that puts the screen back. A grey sentence in
/// a blank page tells him nothing and leaves him nowhere to go.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.reason,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;

  /// The filter that emptied the screen, in his words.
  final String? reason;

  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final words = (reason ?? '').trim();
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 26, color: palette.muted),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.ink)),
            if (words.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('الفلتر: $words',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ],
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: Sizes.button,
                child: OutlinedButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A failure where the thing failed, with the way to try again. Not a
/// four-second bar at the bottom of the screen that is gone before he reads it
/// and cannot be acted on.
class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.hot,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_rounded, size: 18, color: palette.onHot),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    fontSize: 12.5, height: 1.35, color: palette.onHot)),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text('جرّب تاني',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: palette.onHot)),
            ),
        ],
      ),
    );
  }
}

/// The one strip that says the app is working without a network, or that the
/// last sync did not land. It sits at the top of the screen and stays until the
/// state changes - not a four-second bar at the bottom that is gone before he
/// reads it, and never under the navigation bar where he cannot see it.
class StatusStrip extends StatelessWidget {
  const StatusStrip({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.tone = StatusTone.warn,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final bg = tone == StatusTone.hot ? palette.hot : palette.warm;
    final fg = tone == StatusTone.hot ? palette.onHot : palette.onWarm;
    return Material(
      color: bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Row(
            children: [
              Icon(
                  tone == StatusTone.hot
                      ? Icons.error_rounded
                      : Icons.cloud_off_rounded,
                  size: 16,
                  color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message,
                    style: TextStyle(fontSize: 12, color: fg, height: 1.3)),
              ),
              if (actionLabel != null && onAction != null)
                TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel!,
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum StatusTone { warn, hot }

/// Six grey rows at the height the real rows will be, so a list opens on its
/// own shape instead of a spinner in the middle of a white page and then a jump
/// when the rows land.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.rows = 6, this.height = 62});

  final int rows;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rows,
      separatorBuilder: (_, __) => Divider(height: 1, color: palette.line),
      itemBuilder: (_, __) => SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _bar(palette, width: 150, height: 11),
                    const SizedBox(height: 7),
                    _bar(palette, width: 90, height: 9),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _bar(palette, width: 46, height: 11),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(Palette palette, {required double width, required double height}) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: palette.line,
          borderRadius: BorderRadius.circular(4),
        ),
      );
}

/// The filter that is narrowing a list, named above it with one tap to put it
/// back. A list that is shorter than he remembers must say why, or he will
/// think the shop lost a customer.
class FilterLine extends StatelessWidget {
  const FilterLine({
    super.key,
    required this.label,
    required this.onClear,
    this.count,
  });

  /// What is narrowing the list, in his words: «بحث «أحمد»».
  final String label;

  /// How many rows are behind it, when the screen knows.
  final String? count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: palette.accent.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(Icons.filter_alt_rounded, size: 14, color: palette.accent),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.ink),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 6),
                    Text(count!,
                        style: TextStyle(fontSize: 11, color: palette.muted)),
                  ],
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(Radii.pill),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(Icons.close_rounded,
                          size: 14, color: palette.muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row's state in one shape everywhere: a dot in the tone's colour and the
/// word he uses for it. The dot carries the meaning at a glance; the word
/// carries it in full, so a man who cannot tell amber from red still reads it.
/// What a row's state says on the page. A review mark is stored as a wire name
/// (`review.form`) so an obfuscated build cannot lose it; here it is said in
/// his own words, with the reason.
String stateLabel(String state) =>
    isReviewMark(state) ? 'محتاج مراجعة · ${reviewLabelAr(state)}' : state;

class StateTag extends StatelessWidget {
  const StateTag({super.key, required this.label, this.tone});

  final String label;

  /// [StatusTone.hot] for a refusal, [StatusTone.warn] for a warning, null for
  /// a plain note.
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final bg = switch (tone) {
      StatusTone.hot => palette.hot,
      StatusTone.warn => palette.warm,
      null => palette.tint,
    };
    final fg = switch (tone) {
      StatusTone.hot => palette.onHot,
      StatusTone.warn => palette.onWarm,
      null => palette.muted,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 1, 7, 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          // A long state word in a narrow column shrinks instead of pushing
          // the row past its edge.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 9.5, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
