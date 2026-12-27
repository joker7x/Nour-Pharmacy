import '../../data/error_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/arabic_counts.dart';
import '../../data/providers.dart';
import '../../data/sync/sync_client.dart';
import '../../data/sync/sync_providers.dart';
import '../../theme/theme.dart';
import '../../theme/tokens.dart';

/// C3 — what came back.
///
/// A phone that has been wiped opens straight onto the download: it starts by
/// itself, says what it is doing in plain words, and then shows the counts it
/// actually put on this phone. There is no button that asks him to decide
/// something he already decided when he set the shop up.
class RestoreScreen extends ConsumerStatefulWidget {
  const RestoreScreen({super.key, required this.onDone, this.onStartFresh});

  /// Opens the counter. Called when the download finished, when the server
  /// turned out to be empty, or when he chooses to go on with what is here.
  final VoidCallback onDone;

  /// A shop that has never been claimed on the server: there is nothing to
  /// download, so the app opens on an empty shop and records everything from
  /// now on.
  final VoidCallback? onStartFresh;

  @override
  ConsumerState<RestoreScreen> createState() => _RestoreScreenState();
}

enum _Phase { idle, pulling, done, empty, failed }

class _RestoreScreenState extends ConsumerState<RestoreScreen> {
  // He presses the button. Nothing downloads behind his back on a phone that
  // has just been installed.
  _Phase _phase = _Phase.idle;
  String _step = 'بننزّل الأصناف';
  String _error = '';
  ImportTotals? _counts;
  int _items = 0;

  /// How far the download has got, and how fast, measured rather than guessed.
  int _came = 0;
  int _total = 0;
  final List<(DateTime, int)> _ticks = [];



  /// Items first, then him. The till only needs the shelf: the moment the
  /// catalogue is on the phone he can sell, and the history comes down behind
  /// him. A slow line therefore never holds him at a spinner.
  Future<void> _pull() async {
    setState(() {
      _phase = _Phase.pulling;
      _step = 'بننزّل الأصناف';
      _error = '';
    });
    final store = ref.read(storeProvider);
    final engine = ref.read(syncEngineProvider);
    try {
      final token = await engine.token();
      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() => _phase = _Phase.empty);
        return;
      }
      final pulled = (await engine.pullHistory(
        onProgress: (what, done, total) {
          if (!mounted) return;
          final now = DateTime.now();
          _ticks.add((now, done));
          // A rate over the last few seconds only: the average since the
          // start lies whenever the line slows down.
          _ticks.removeWhere((t) =>
              now.difference(t.$1) > const Duration(seconds: 8));
          setState(() {
            _step = 'بننزّل $what';
            _came = done;
            _total = total;
          });
        },
      ))
          .items;
      final items = (await store.allItems()).length;
      if (!mounted) return;
      setState(() {
        _items = items;
        _step = pulled == 0
            ? 'مفيش أصناف جديدة'
            : 'نزل ${groupDigits(pulled)} صنف';
        _phase = items == 0 ? _Phase.pulling : _Phase.done;
      });
      final counts = await store.importTotals();
      if (!mounted) return;
      setState(() {
        _counts = counts;
        _items = items;
        _phase = (items == 0 &&
                counts.tickets == 0 &&
                counts.purchases == 0 &&
                counts.vendors == 0)
            ? _Phase.empty
            : _Phase.done;
      });
    } on SyncException catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = plainError(error);
      });
    }
  }

  /// The first thing on a phone with no shop: one button, and what it will do.
  Widget _idle(Palette palette) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 2),
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(Icons.cloud_download_rounded,
                  size: 32, color: palette.accent),
            ),
          ),
          const SizedBox(height: 14),
          Text('صيدليتك على السيرفر',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: palette.ink)),
          const SizedBox(height: 8),
          Text(
              'اضغط الزرار وهتنزل داتا الصيدلية: الأصناف والفواتير. '
              'بعد كده أي عملية جديدة تطلع للسيرفر لوحدها.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, height: 1.6, color: palette.muted)),
          const Spacer(flex: 3),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _pull,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.button)),
              ),
              child: Text('نزّل داتا الصيدلية',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.onAccent)),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: widget.onStartFresh,
            child: Text('ابدأ فاضي من غير داتا',
                style: TextStyle(fontSize: 12.5, color: palette.muted)),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(palette),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: palette.app,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: switch (_phase) {
                _Phase.idle => _idle(palette),
                _Phase.pulling => _pulling(palette),
                _Phase.done => _done(palette),
                _Phase.empty => _empty(palette),
                _Phase.failed => _failed(palette),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _brand(IconData icon, {Color? bg, Color? fg}) => Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          color: bg ?? kPalette.tint,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Icon(icon, size: 32, color: fg ?? kPalette.accent),
      );

  Widget _title(String text, String sub) => Column(
        children: [
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: kPalette.ink)),
          const SizedBox(height: 6),
          Text(sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, height: 1.6, color: kPalette.muted)),
        ],
      );

  Widget _primary(String text, VoidCallback onPressed) => SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: kPalette.accent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.button)),
          ),
          child: Text(text,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: kPalette.onAccent)),
        ),
      );

  Widget _ghost(String text, VoidCallback onPressed) => SizedBox(
        height: 48,
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: kPalette.line),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.button)),
          ),
          child: Text(text,
              style: TextStyle(fontSize: 13.5, color: kPalette.muted)),
        ),
      );

  Widget _panel({required List<Widget> children}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: kPalette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: kPalette.line),
        ),
        child: Column(children: children),
      );

  Widget _stat(String label, String value) => Row(
        children: [
          Text(label,
              style: TextStyle(fontSize: 12.5, color: kPalette.muted)),
          const Spacer(),
          Text(value,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
        ],
      );

  /// The download, said in words. No bar that pretends to know how long it
  /// takes, and no invented count: it says what it is fetching, and then it
  /// says what arrived.
  Widget _pulling(Palette palette) => Column(
        children: [
          const Spacer(flex: 2),
          Center(child: _brand(Icons.sync_rounded)),
          const SizedBox(height: 14),
          _title('بننزّل داتا الصيدلية', 'سيب التطبيق مفتوح لحد ما يخلص.'),
          const Spacer(flex: 3),
          Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_step,
                    style: TextStyle(fontSize: 13, color: palette.ink)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_total > 0) ...[
            LinearProgressIndicator(
              minHeight: 5,
              value: (_came / _total).clamp(0.0, 1.0),
              backgroundColor: palette.surface,
              color: palette.accent,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('نزل ${groupDigits(_came)} من ${groupDigits(_total)}',
                    style: TextStyle(fontSize: 12, color: palette.ink)),
                const Spacer(),
                if (_perSecond > 0)
                  Text('${groupDigits(_perSecond)} في الثانية',
                      style: TextStyle(fontSize: 12, color: palette.muted)),
              ],
            ),
            if (_secondsLeft != null) ...[
              const SizedBox(height: 4),
              Text('الباقي حوالي ${_duration(_secondsLeft!)}',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ],
          ],
          const Spacer(flex: 4),
          if (_items > 0) _ghost('افتح باللي عندي', widget.onDone),
        ],
      );

  /// What the last few seconds actually delivered, per second.
  int get _perSecond {
    if (_ticks.length < 2) return 0;
    final first = _ticks.first;
    final last = _ticks.last;
    final seconds = last.$1.difference(first.$1).inMilliseconds / 1000;
    if (seconds < 1) return 0;
    return ((last.$2 - first.$2) / seconds).round();
  }

  /// Time left, only when the rate is steady enough to mean something. A
  /// number that jumps around is worse than no number.
  int? get _secondsLeft {
    final rate = _perSecond;
    if (rate <= 0 || _total <= _came) return null;
    final left = (_total - _came) / rate;
    if (left.isNaN || left.isInfinite || left > 3600) return null;
    return left.round();
  }

  String _duration(int seconds) {
    if (seconds < 60) return '${seconds + 1} ثانية';
    final minutes = (seconds / 60).ceil();
    return '$minutes دقيقة';
  }

  Widget _done(Palette palette) {
    final counts = _counts;
    return Column(
      children: [
        const Spacer(flex: 2),
        Center(child: _brand(Icons.check_rounded)),
        const SizedBox(height: 14),
        _title('رجعت الداتا', 'دي اللي نزلت من السيرفر على الموبايل.'),
        const SizedBox(height: 18),
        if (counts != null)
          _panel(children: [
            _stat('أصناف', groupDigits(_items)),
            const SizedBox(height: 8),
            _stat('فواتير بيع', groupDigits(counts.tickets)),
            const SizedBox(height: 8),
            _stat('فواتير موردين', groupDigits(counts.purchases)),
            const SizedBox(height: 8),
            _stat('موردين', groupDigits(counts.vendors)),
            Divider(height: 18, color: palette.line),
            Row(
              children: [
                Text('إجمالي المبيعات',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
                const Spacer(),
                Text(counts.salesCashTotal.grouped,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: palette.ink)),
              ],
            ),
          ]),
        const Spacer(flex: 3),
        _primary('ابدأ البيع', widget.onDone),
      ],
    );
  }

  Widget _empty(Palette palette) => Column(
        children: [
          const Spacer(flex: 2),
          Center(
              child: _brand(Icons.cloud_off_rounded,
                  bg: palette.warm, fg: palette.onWarm)),
          const SizedBox(height: 14),
          _title('مفيش داتا على السيرفر للصيدلية دي',
              'دي أول مرة تتفتح، والسيرفر فاضي.\nابدأ من الأول، وأي عملية بتعملها بتتسجل وبتروح لوحدها.'),
          const Spacer(flex: 3),
          _primary('ابدأ من الأول', widget.onStartFresh ?? widget.onDone),
          const SizedBox(height: 10),
          _ghost('جرّب تنزّل تاني', _pull),
          const SizedBox(height: 12),
          Text('تقدر ترجع للتنزيل في أي وقت من الإعدادات › المزامنة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: palette.muted)),
        ],
      );

  Widget _failed(Palette palette) => Column(
        children: [
          const Spacer(flex: 2),
          Center(
              child: _brand(Icons.cloud_off_rounded,
                  bg: palette.warm, fg: palette.onWarm)),
          const SizedBox(height: 14),
          _title('مقدرناش ننزّل دلوقتي', _error.isEmpty ? 'النت مش راضي' : _error),
          const Spacer(flex: 3),
          _ghost('جرّب تنزّل تاني', _pull),
          const SizedBox(height: 10),
          _primary('افتح باللي عندي', widget.onDone),
        ],
      );
}
