import 'package:flutter/material.dart';

import '../../data/label_template.dart';
import '../../theme/tokens.dart';

/// How far past its own box a field can still be grabbed, in printer dots:
/// just under a millimetre, so a line on the sticker's edge can be picked up.
const double touchSlackDots = 6;

/// The finger on the sticker: which field a touch means, and where it goes.
///
/// Kept apart from the settings page so the picking and the clamping can be
/// proven without a printer, a picture or a phone: the page hands it the boxes
/// the renderer reported and takes back the position he dragged to.
class StickerDragLayer extends StatefulWidget {
  const StickerDragLayer({
    super.key,
    required this.boxes,
    required this.scale,
    required this.fields,
    required this.dotsWide,
    required this.dotsHigh,
    required this.onMoved,
    this.picked = -1,
    this.onPicked,
    required this.child,
  });

  /// Where each field was drawn, in the label's own dots.
  final List<Rect> boxes;

  /// How many screen pixels one dot is.
  final double scale;

  final List<LabelField> fields;
  final int dotsWide;
  final int dotsHigh;

  /// The field moved, and where it now sits, in printer dots.
  final void Function(int index, int x, int y) onMoved;

  final int picked;
  final ValueChanged<int>? onPicked;
  final Widget child;

  @override
  State<StickerDragLayer> createState() => _StickerDragLayerState();
}

class _StickerDragLayerState extends State<StickerDragLayer> {
  /// The smallest box containing the point: a line inside a bigger one can
  /// still be grabbed, and the one he touches is the one that moves.
  int pickAt(Offset position) {
    var best = -1;
    var bestArea = double.infinity;
    for (var i = 0; i < widget.boxes.length; i++) {
      final box = widget.boxes[i];
      if (box.isEmpty) continue;
      // A few dots of slack around the box: a line sitting on the sticker's
      // bottom edge is otherwise almost impossible to take hold of without
      // starting a scroll, and the slack costs nothing because the smallest
      // box still wins.
      final rect = Rect.fromLTWH(
              box.left * widget.scale,
              box.top * widget.scale,
              box.width * widget.scale,
              box.height * widget.scale)
          .inflate(touchSlackDots * widget.scale);
      if (!rect.contains(position)) continue;
      final area = rect.width * rect.height;
      if (area < bestArea) {
        bestArea = area;
        best = i;
      }
    }
    return best;
  }

  /// Where the field lands after a drag, kept on the sticker: a field cannot
  /// be dragged off the paper.
  (int, int) moveTo(int index, Offset delta) {
    final field = widget.fields[index];
    final box = index < widget.boxes.length ? widget.boxes[index] : Rect.zero;
    final x = (field.x?.toDouble() ?? box.left) + delta.dx / widget.scale;
    final y = (field.y?.toDouble() ?? box.top) + delta.dy / widget.scale;
    return (
      x.clamp(0.0, (widget.dotsWide - 1).toDouble()).round(),
      y.clamp(0.0, (widget.dotsHigh - 1).toDouble()).round(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Listener(
      onPointerDown: (event) {
        final picked = pickAt(event.localPosition);
        widget.onPicked?.call(picked);
      },
      onPointerMove: (event) {
        if (widget.picked < 0) return;
        final (x, y) = moveTo(widget.picked, event.delta);
        widget.onMoved(widget.picked, x, y);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          for (var i = 0; i < widget.boxes.length; i++)
            if (!widget.boxes[i].isEmpty)
              Positioned(
                left: widget.boxes[i].left * widget.scale,
                top: widget.boxes[i].top * widget.scale,
                width: widget.boxes[i].width * widget.scale,
                height: widget.boxes[i].height * widget.scale,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: i == widget.picked
                              ? palette.accent
                              : Colors.transparent,
                          width: i == widget.picked ? 2 : 0),
                      color: i == widget.picked
                          ? palette.accent.withValues(alpha: 0.12)
                          : null,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
