import 'package:flutter/material.dart';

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
          Icon(Icons.error_outline, size: 18, color: palette.onHot),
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
                      ? Icons.error_outline
                      : Icons.cloud_off_outlined,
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
