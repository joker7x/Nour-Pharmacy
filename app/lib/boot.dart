import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/native.dart' show BackupVerdict;
import 'package:pharma_core/pharma_core.dart';

import 'app.dart';
import 'data/backup.dart';
import 'data/backup_files.dart';
import 'data/history_import.dart';
import 'data/providers.dart';
import 'data/store_factory.dart';
import 'theme/tokens.dart';

/// The one thing that happens before the counter opens: his old invoices are
/// brought in from the PharmaFly export. It is done once, in batches, behind a
/// screen that shows the real count — not a spinner, and not a frozen app.
class Boot extends StatefulWidget {
  const Boot({super.key, this.open = openStore});

  /// Where the storage comes from. A test can hand in one that never finishes,
  /// which is how the first frame is proven not to wait for it.
  final Future<List<Override>> Function() open;

  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  bool _ready = false;
  String? _error;
  int _tickets = 0;
  int _purchases = 0;
  int _vendors = 0;
  List<Override>? _overrides;
  bool _slow = false;
  Timer? _watchdog;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    super.dispose();
  }

  /// If the phone has not opened its own file in ten seconds, say so: a screen
  /// that waits forever is the thing he cannot report.
  void _armWatchdog() {
    _watchdog?.cancel();
    _slow = false;
    _watchdog = Timer(const Duration(seconds: 10), () {
      if (!mounted || _ready) return;
      setState(() => _slow = true);
    });
  }

  /// Nothing waits in front of the first frame: the window opens on this
  /// screen, and the storage is opened here where a failure has somewhere to
  /// be shown. A white screen tells him nothing and he cannot report it.
  Future<void> _open() async {
    setState(() {
      _error = null;
      _ready = false;
    });
    _armWatchdog();
    try {
      List<Override> overrides;
      try {
        overrides = await widget.open();
      } catch (_) {
        // A file left locked by the last process is the common one: one more
        // try after a breath, then say what happened.
        await Future<void>.delayed(const Duration(milliseconds: 900));
        overrides = await widget.open();
      }
      if (!mounted) return;
      setState(() => _overrides = overrides);
      await _import(overrides);
    } catch (error, stack) {
      if (!mounted) return;
      setState(() => _error = '$error\n\n${stack.toString().split('\n').take(6).join('\n')}');
    }
  }

  Future<void> _import(List<Override> overrides) async {
    final container = ProviderContainer(overrides: overrides);
    try {
      final store = container.read(storeProvider);
      // Nothing to import on a shop that already has its history: the counter
      // opens now instead of passing through the import screen to find out.
      final settings = await store.appSettings();
      if (settings['history.v1'] == 'done') {
        if (!mounted) return;
        _watchdog?.cancel();
        setState(() => _ready = true);
        // The copy of his books is taken after the counter is open, not in
        // front of it: one a day, and never a second time on the same day.
        unawaited(_backupToday(store));
        return;
      }
      await importHistory(store, onProgress: (section, done) {
        if (!mounted) return;
        setState(() {
          if (section == 't') _tickets = done;
          if (section == 'p') _purchases = done;
          if (section == 'v') _vendors = done;
        });
      });
      if (!mounted) return;
      _watchdog?.cancel();
      setState(() => _ready = true);
      unawaited(_backupToday(store));
    } catch (error, stack) {
      if (!mounted) return;
      setState(() => _error = '$error\n\n${stack.toString().split('\n').take(6).join('\n')}');
    } finally {
      container.dispose();
    }
  }

  /// One copy of the database a day, taken behind the first screen. A failure
  /// here never blocks the counter, and the day is only marked once a file
  /// exists, so a failed copy is retried on the next launch.
  Future<void> _backupToday(PharmacyStore store) async {
    try {
      final now = DateTime.now();
      final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final settings = await store.appSettings();
      if (settings['backup.day'] == today) return;
      final path = await takeBackup(store);
      if (path == null) return;
      await store.setAppSetting('backup.day', today);
    } catch (_) {
      // The next launch tries again.
    }
  }

  @override
  Widget build(BuildContext context) {
    final overrides = _overrides;
    if (_ready && overrides != null) {
      return ProviderScope(overrides: overrides, child: const PharmacyApp());
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: kPalette.app),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: _error == null ? _progress() : _failed(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progress() {
    final importing = _tickets > 0 || _purchases > 0 || _vendors > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(importing ? 'بنستورد فواتيرك القديمة' : 'بنفتح دفاتر الصيدلية',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        const SizedBox(height: 8),
        Text(
            importing
                ? 'مرة واحدة بس، وبعدها التطبيق يفتح على طول'
                : 'لحظة واحدة، وبعدها كل حاجة زي ما سيبتها',
            style: TextStyle(fontSize: 13, color: kPalette.muted)),
        if (_slow)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('بياخد وقت أطول من المعتاد…',
                style: TextStyle(fontSize: 12, color: kPalette.muted)),
          ),
        const SizedBox(height: 22),
        LinearProgressIndicator(
          minHeight: 6,
          value: importing ? _fractionDone : null,
          backgroundColor: kPalette.tint,
          color: kPalette.accent,
        ),
        if (importing) ...[
          const SizedBox(height: 14),
          _line('فواتير البيع', _tickets, 49250),
          _line('فواتير المشتريات', _purchases, 1718),
          _line('الموردين', _vendors, 584),
        ],
      ],
    );
  }

  /// How far along the whole import is, from the three counts he can see, so
  /// the bar and the numbers never disagree.
  double get _fractionDone {
    const total = 49250 + 1718 + 584;
    final done = _tickets + _purchases + _vendors;
    if (done <= 0) return 0;
    final value = done / total;
    return value > 1 ? 1 : value;
  }

  Widget _line(String label, int done, int total) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: kPalette.ink)),
            const Spacer(),
            Text('$done / $total',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kPalette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      );

  Widget _failed() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('دفاترك مش راضية تتفتح',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
          const SizedBox(height: 8),
          Text('الملف اللي فيه الدفاتر مش راضي يتفتح. مفيش حاجة اتمسحت، '
              'ومفيش حاجة اتغيرت. ترجّع نسخة محفوظة عندك، أو تبدأ من جديد.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: kPalette.muted)),
          const SizedBox(height: 14),
          SizedBox(
            height: Sizes.button,
            child: FilledButton.icon(
              onPressed: _restoreFromBackup,
              icon: const Icon(Icons.settings_backup_restore, size: 18),
              label: const Text('رجّع نسخة'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: Sizes.button,
            child: OutlinedButton(
              onPressed: _startFresh,
              child: const Text('ابدأ من جديد'),
            ),
          ),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kPalette.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kPalette.line),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _error!,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 10, height: 1.3),
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _open,
            child: const Text('حاول تاني'),
          ),
        ],
      );

  /// A copy he has kept: read first, then put in place, then the counter tries
  /// to open again.
  Future<void> _restoreFromBackup() async {
    final picked = await openFile();
    if (picked == null) return;
    final info = BackupFiles.inspect(picked.path);
    if (!info.restorable) {
      if (!mounted) return;
      setState(() => _error = info.verdict == BackupVerdict.notPharmacy
          ? 'الملف ده مش نسخة من دفاتر الصيدلية'
          : 'الملف تالف');
      return;
    }
    await BackupFiles.replaceDatabase(picked.path);
    if (!mounted) return;
    setState(() {
      _error = null;
      _tickets = 0;
      _purchases = 0;
      _vendors = 0;
    });
    await _open();
  }

  /// Nothing left to open: the broken file is kept under its own name, never
  /// deleted, and the shop starts from the shelf and the history that ship with
  /// the app.
  Future<void> _startFresh() async {
    try {
      final file = await BackupFiles.databaseFile();
      if (file.existsSync()) {
        final stamp = DateTime.now().millisecondsSinceEpoch;
        await file.rename('${file.path}.broken-$stamp');
      }
      for (final suffix in ['-wal', '-shm']) {
        final side = File('${file.path}$suffix');
        if (side.existsSync()) side.deleteSync();
      }
      if (!mounted) return;
      setState(() {
        _error = null;
        _tickets = 0;
        _purchases = 0;
        _vendors = 0;
      });
      await _open();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }
}
