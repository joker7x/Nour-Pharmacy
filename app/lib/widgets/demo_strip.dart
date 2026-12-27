import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Says, on the browser build only, that this shop is invented.
///
/// The web page carries none of his data, so nobody should ever read a price
/// off it and think it is his. It sits above everything else on the first
/// screen, in the same type as the rest of the app.
class DemoStrip extends StatelessWidget {
  const DemoStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      color: palette.surface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_rounded, size: 14, color: palette.muted),
          const SizedBox(width: 6),
          Text(
            'بيانات تجريبية · أسماء وأسعار مخترعة',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}
