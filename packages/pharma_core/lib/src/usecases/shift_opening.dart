import '../money.dart';
import 'shift_window.dart';

/// Where a shift's opening cash came from.
enum OpeningSource {
  /// The shift before it was closed and counted: that count is the opening.
  counted,

  /// The shift before it was never closed, so there is no count to carry: the
  /// opening is what that shift's own numbers say the drawer held, and the page
  /// says so instead of pretending it was counted.
  unclosedExpected,

  /// The first shift of the shop: there is nothing to carry, and he types it.
  firstShift,
}

/// The cash a shift opens on, and the truth about where that number came from.
class ShiftOpening {
  const ShiftOpening({required this.amount, required this.source});

  final Money amount;
  final OpeningSource source;

  bool get isTyped => source == OpeningSource.firstShift;

  /// The line the page shows under the opening, in his words. Empty when the
  /// number is simply yesterday's count and needs no explaining.
  String get note => switch (source) {
        OpeningSource.counted => '',
        OpeningSource.unclosedExpected =>
          'افتتاحي من شيفت مش مقفول · المتوقع ${amount.grouped} · مش معدود',
        OpeningSource.firstShift => 'أول شيفت · اكتب اللي في الدرج',
      };

  /// Resolves the opening for [window] from the shift before it.
  ///
  /// The number is a fact the moment the shift opens: once written it does not
  /// move, even if the earlier shift is closed later. That is why the source is
  /// recorded with it rather than re-derived every time the page is drawn.
  factory ShiftOpening.of({
    required Money? previousCounted,
    required Money? previousExpected,
  }) {
    if (previousCounted != null) {
      return ShiftOpening(
          amount: previousCounted, source: OpeningSource.counted);
    }
    if (previousExpected != null) {
      return ShiftOpening(
          amount: previousExpected, source: OpeningSource.unclosedExpected);
    }
    return const ShiftOpening(
        amount: Money.zero, source: OpeningSource.firstShift);
  }
}
