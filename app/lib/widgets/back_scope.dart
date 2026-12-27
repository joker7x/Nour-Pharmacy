import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/purchase/purchase_controller.dart';
import '../features/sale/sale_controller.dart';
import '../data/arabic_counts.dart';
import '../theme/tokens.dart';
import 'notice.dart';

/// One place that decides what the phone's back button does, so no screen can
/// answer it differently:
///
/// * a pushed page goes back to the page it came from,
/// * a tab goes back to نقطة البيع,
/// * a sale or a supplier invoice with lines in it asks before it is thrown
///   away,
/// * نقطة البيع itself asks twice before it lets the app close.
class BackScope extends ConsumerStatefulWidget {
  const BackScope({super.key, required this.back, required this.child});

  /// Where back goes when this page is not the home tab.
  final String back;
  final Widget child;

  @override
  ConsumerState<BackScope> createState() => _BackScopeState();
}

class _BackScopeState extends ConsumerState<BackScope> {
  DateTime? _lastPress;

  /// «اضغط رجوع تاني للخروج» — said in the app, above the bottom bar, instead
  /// of a bar that covers the nav he is aiming at.
  final NoticeController _hint = NoticeController();

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handle(path);
      },
      child: Stack(
        children: [
          widget.child,
          // The hint sits over the page, just above the bottom bar, and takes
          // no space and no taps when there is nothing to say.
          Positioned(
            left: 0,
            right: 0,
            bottom: 78,
            child: IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _hint,
                  builder: (context, _) {
                    final text = _hint.text;
                    if (text == null) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: kPalette.ink,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        text,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: kPalette.surface),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handle(String path) async {
    if (!mounted) return;

    if (path == '/home') {
      final now = DateTime.now();
      final last = _lastPress;
      if (last != null && now.difference(last) < const Duration(seconds: 2)) {
        await SystemNavigator.pop();
        return;
      }
      _lastPress = now;
      _toast('اضغط رجوع تاني للخروج');
      return;
    }

    if (path == '/sale') {
      final cart = ref.read(saleControllerProvider).lines;
      if (cart.isNotEmpty) {
        final leave = await _confirm(
          'في بيع لسه مخلصش',
          'السلة فيها ${kItems.of(cart.length)}. تسيب البيع وتخرج؟',
          'سيب وخروج',
        );
        if (!leave) return;
        ref.read(saleControllerProvider.notifier).clear();
      }
    }

    if (path == '/purchase') {
      final lines = ref.read(purchaseControllerProvider).lines;
      if (lines.isNotEmpty) {
        final leave = await _confirm(
          'في فاتورة مورد لسه مخلصتش',
          'الفاتورة فيها ${kItems.of(lines.length)}. تسيبها وتخرج؟',
          'سيب وخروج',
        );
        if (!leave) return;
        final controller = ref.read(purchaseControllerProvider.notifier);
        for (var i = lines.length - 1; i >= 0; i--) {
          controller.removeAt(i);
        }
      }
    }

    if (!mounted) return;
    // The screen he came from is the one behind him, whichever route opened it:
    // pop when there is something to pop, and only fall back to the declared
    // way back when this page is the first one on the stack.
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(widget.back);
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final palette = kPalette;
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.surface,
        title: Text(title,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: palette.ink)),
        content: Text(body,
            style: TextStyle(fontSize: 13.5, color: palette.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('كمّل',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.ink)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action,
                style: TextStyle(fontSize: 14, color: palette.onHot)),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  void _toast(String message) => _hint.say(message);
}
