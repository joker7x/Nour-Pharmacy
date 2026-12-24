import 'package:flutter/material.dart';

/// The edge swipe every phone has: a drag from the side of the screen pulls
/// the page across and lets go of it, and past a third of the way it goes
/// back. Android has the button and now the gesture too.
class SwipeBack extends StatefulWidget {
  const SwipeBack({super.key, required this.child});

  final Widget child;

  @override
  State<SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<SwipeBack> {
  /// How far the page has been dragged, in pixels.
  double _dx = 0;
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final width = MediaQuery.of(context).size.width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) {
        // Only a drag that starts at the edge pulls the page: a row that
        // swipes sideways keeps its own gesture.
        final edge = rtl
            ? width - details.globalPosition.dx
            : details.globalPosition.dx;
        _active = edge < 28 && Navigator.of(context).canPop();
      },
      onHorizontalDragUpdate: (details) {
        if (!_active) return;
        setState(() => _dx = (_dx + details.delta.dx).clamp(0.0, width));
      },
      onHorizontalDragEnd: (_) {
        if (!_active) return;
        final goBack = _dx > width / 3;
        setState(() {
          _dx = 0;
          _active = false;
        });
        if (goBack) Navigator.of(context).maybePop();
      },
      onHorizontalDragCancel: () {
        if (!_active) return;
        setState(() {
          _dx = 0;
          _active = false;
        });
      },
      child: Transform.translate(
        offset: Offset(_dx, 0),
        child: widget.child,
      ),
    );
  }
}
