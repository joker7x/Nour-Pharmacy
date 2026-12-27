import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/nav.dart';

/// The counter, drawn before anything is read from the database.
///
/// This is the app's first frame: his home screen, from constants only, with
/// grey bars where the numbers will land. It touches no database, decodes no
/// JSON and runs no animation — the only moving thing is the strip along the
/// top edge. A loading screen that costs frames is part of the problem it is
/// meant to hide.
///
/// Nothing on it is invented: no zeros, no demo figures, no logo page. When the
/// data is in, the numbers swap into the same line boxes the bars occupy and
/// nothing moves.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({
    super.key,
    required this.shop,
    required this.date,
    required this.title,
    required this.detail,
    this.percent,
    this.stopped = false,
    this.slow = false,
    this.onRetry,
  });

  /// The shop's own name, from whatever the header will show once it loads.
  final String shop;

  /// «السبت 26 ديسمبر».
  final String date;

  /// «بنجهّز الأصناف» / «بننزّل نسخة جديدة» / «بياخد وقت أطول من المعتاد».
  final String title;

  /// «9,640 من 14,183 · من الفون».
  final String detail;

  /// Null while the total is not known yet: the card shows no number rather
  /// than a made-up one.
  final int? percent;

  final bool stopped;
  final bool slow;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Scaffold(
      backgroundColor: palette.app,
      bottomNavigationBar: const AppNavBar(active: 0),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Strip(
              value: (percent ?? 0) / 100,
              stopped: stopped,
              palette: palette,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                children: [
                  _header(palette),
                  const SizedBox(height: 12),
                  stopped
                      ? _banner(palette)
                      : _status(palette),
                  const SizedBox(height: 10),
                  _stats(palette),
                  const SizedBox(height: 16),
                  _section(palette, 'النهاردة'),
                  const SizedBox(height: 6),
                  _rows(palette, const [
                    Icons.notifications_rounded,
                    Icons.schedule_rounded,
                    Icons.payments_rounded,
                    Icons.calendar_today_rounded,
                    Icons.receipt_long_rounded,
                  ]),
                  const SizedBox(height: 16),
                  _section(palette, 'آخر الفواتير'),
                  const SizedBox(height: 6),
                  _rows(palette, const [
                    Icons.receipt_long_rounded,
                    Icons.receipt_long_rounded,
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Palette palette) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shop.isEmpty ? 'وردية رقم 1' : '$shop · وردية رقم 1',
                    style: TextStyle(fontSize: 12, color: palette.muted)),
                const SizedBox(height: 2),
                Text(date,
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: palette.ink)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.line),
            ),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded,
                  size: 10, color: palette.muted),
              const SizedBox(width: 4),
              Text('نواقص',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.ink)),
            ]),
          ),
        ],
      );

  /// The one element that talks about loading. Same box as the banner below,
  /// so a failure shifts nothing.
  Widget _status(Palette palette) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            // The ring sits at the start of the row — the right in Arabic —
            // and the percent at the other end, so the card reads the way the
            // rest of his app reads.
            // A ring, not a spinner: 14 dp, drawn with a border so it reads
            // the same in a still frame as it does on his screen.
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    width: 2,
                    color: stopped ? palette.danger : palette.accent),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.ink)),
                  const SizedBox(height: 2),
                  Text(detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: palette.muted)),
                ],
              ),
            ),
            if (slow && onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: Text('جرّب تاني',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.accent)),
              )
            else if (percent != null)
              Text('$percent%',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.accent)),
          ],
        ),
      );

  /// Stopped: the same slot, the same height, one action.
  Widget _banner(Palette palette) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: palette.danger.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.danger)),
                  const SizedBox(height: 2),
                  Text('اللي اتحفظ قبل كده زي ما هو',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: palette.muted)),
                ],
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  backgroundColor: palette.surface,
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: Text('جرّب تاني',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.danger)),
              ),
          ],
        ),
      );

  Widget _stats(Palette palette) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0)
                Container(width: 1, height: 34, color: palette.line),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          const [
                            'صافي مبيعات اليوم',
                            'أصناف بالمخزن',
                            'متوسط الفاتورة',
                          ][i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11, color: palette.muted)),
                      const SizedBox(height: 6),
                      _bar(palette, 47, 14),
                      const SizedBox(height: 5),
                      _bar(palette, 25, 7, faint: true),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _section(Palette palette, String label) => Text(label,
      style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: palette.ink));

  Widget _rows(Palette palette, List<IconData> icons) => Container(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            for (var i = 0; i < icons.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 11),
                  child: Container(height: 1, color: palette.line),
                ),
              Padding(
                padding: const EdgeInsets.all(11),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: palette.tint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icons[i], size: 14, color: palette.accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bar(palette, 91, 10),
                          const SizedBox(height: 5),
                          _bar(palette, 55, 7, faint: true),
                        ],
                      ),
                    ),
                    // Left is forward in Arabic. The chevron is pinned to the
                    // left-to-right direction so the glyph itself is not
                    // mirrored back to the right by the RTL layout.
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(Icons.chevron_left_rounded,
                          size: 9, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );

  Widget _bar(Palette palette, double w, double h, {bool faint = false}) =>
      Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: faint ? palette.line.withValues(alpha: 0.55) : palette.line,
          borderRadius: BorderRadius.circular(h > 8 ? 3 : 2),
        ),
      );
}

/// The 2 dp strip along the top edge: the only thing on this screen that moves.
class _Strip extends StatelessWidget {
  const _Strip({
    required this.value,
    required this.stopped,
    required this.palette,
  });

  final double value;
  final bool stopped;
  final Palette palette;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 2,
        child: LinearProgressIndicator(
          value: value <= 0 ? null : value,
          minHeight: 2,
          backgroundColor: palette.line,
          valueColor: AlwaysStoppedAnimation<Color>(
              stopped ? palette.danger : palette.accent),
        ),
      );
}
