import 'dart:async';

import 'package:flutter/material.dart';

import 'states.dart';
import '../theme/tokens.dart';

/// A message a screen has to tell him, said inside the page instead of over it.
///
/// A snack bar slides across the bottom and covers the pinned bar - the one
/// thing on the screen he is aiming at - and it is gone before a man counting
/// cash has looked up. This sits under the header, in the page's own colours,
/// and waits long enough to be read.
class NoticeController extends ChangeNotifier {
  String? _text;
  Timer? _timer;

  String? get text => _text;

  void say(String message, {Duration hold = const Duration(seconds: 5)}) {
    _timer?.cancel();
    _text = message;
    notifyListeners();
    _timer = Timer(hold, () {
      _text = null;
      notifyListeners();
    });
  }

  void clear() {
    _timer?.cancel();
    if (_text == null) return;
    _text = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// The strip itself. It takes no space until there is something to say.
class NoticeLine extends StatelessWidget {
  const NoticeLine({super.key, required this.controller, this.tone});

  final NoticeController controller;

  /// [StatusTone.hot] when the message is a refusal rather than a result.
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final message = controller.text;
        return AnimatedSize(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: message == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: tone == StatusTone.hot
                          ? kPalette.hot
                          : kPalette.ink.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          tone == StatusTone.hot
                              ? Icons.error_outline
                              : Icons.check_circle_outline,
                          size: 16,
                          color: tone == StatusTone.hot
                              ? kPalette.onHot
                              : kPalette.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            message,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: tone == StatusTone.hot
                                  ? kPalette.onHot
                                  : kPalette.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
