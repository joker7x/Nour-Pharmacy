import 'data/error_text.dart';
import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import 'app.dart';
import 'data/arabic_counts.dart';
import 'data/backup.dart';
import 'data/backup_files.dart';
import 'data/build_tag.dart';
import 'data/invoice_guard.dart';
import 'data/launch_record.dart';
import 'data/history_import.dart';
import 'data/seed.dart' show clearSeedOnce, loadStock;
import 'data/sync/sync_client.dart';
import 'data/sync/sync_engine.dart';
import 'data/frame_stats.dart';
import 'data/providers.dart';
import 'data/store_factory.dart';
import 'features/boot/home_skeleton.dart';
import 'features/boot/login_screen.dart';
import 'features/boot/restore_screen.dart';
import 'widgets/common.dart';
import 'theme/theme.dart';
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

  /// The queue is watched while the app is open, so a row saved at nine in the
  /// morning does not wait for the next launch to reach the server.
  Timer? _pusher;
  Timer? _backup;
  bool _pushing = false;

  /// What the app is doing behind the open counter, and how far along it is.
  bool _maintaining = false;
  String _stepLabel = '';
  int _stepDone = 0;
  int _stepTotal = 4;

  /// A phone with a shop on the server and nothing on it opens on the
  /// download instead of an empty counter.
  bool _showRestore = false;

  /// A phone with nothing on it asks for the number and the password once.
  /// A phone that has been selling opens on the counter and links the shop
  /// from المزيد later — the till is never put behind a login.
  bool _showLogin = false;

  /// How long it took before he could sell, in milliseconds.
  int _opened = 0;
  final Stopwatch _clock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _pusher?.cancel();
    _backup?.cancel();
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
      setState(() => _error =
          '$error\n\n${stack.toString().split('\n').take(6).join('\n')}');
    }
  }

  /// The counter opens here, and nothing about his shelf or his history is
  /// read first: the file is open, and the screens fill in as they ask. The
  /// work that used to stand in front of this - the demo shelf, his stock
  /// list, the old invoices, the daily copy - runs behind the open counter
  /// with a line that says which one it is on.
  Future<void> _import(List<Override> overrides) async {
    final store = ProviderContainer(overrides: overrides).read(storeProvider);
    _watchdog?.cancel();
    // The counter is his, and it comes first. Nothing reads his shelf, his
    // history or the sync state between the file opening and his own screen:
    // the two questions that could put a different screen in front of him - a
    // wiped phone that should download, a new phone that should sign in - are
    // asked after the counter is on the glass, and they replace it only when
    // the answer is yes. That is the whole of the freeze he reported: the
    // shelf used to be loaded in full, to its last row, before he saw a thing.
    if (!mounted) return;
    setState(() {
      _ready = true;
      _opened = _clock.elapsedMilliseconds;
    });
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted) return;
    // The launch says how it went the moment the counter is up, not when the
    // work behind it finishes. A launch he closes after two seconds still
    // reports itself, and the step timings of the launch before ride along
    // with it, so a phone that is always shut early still tells us where the
    // time went.
    unawaited(_reportLaunch(store));
    unawaited(_maintain(store));
    final answer = await _whoIsThis(store);
    if (!mounted) return;
    if (answer.restore || answer.login) {
      setState(() {
        _showRestore = answer.restore;
        _showLogin = answer.login;
      });
    }
  }

  /// Whether this phone is a shop on the server with nothing on it, or a phone
  /// that has never been set up. Both answers are counts, never the shelf
  /// itself: a shop with fifty thousand rows answers in the time a shop with
  /// none does.
  Future<({bool restore, bool login})> _whoIsThis(PharmacyStore store) async {
    try {
      final token = await store.syncValue(SyncEngine.tokenKey);
      final shelf = await store.itemsPageCount();
      final tickets = await store.ticketCount();
      final login =
          (token == null || token.isEmpty) && shelf == 0 && tickets == 0;
      var restore = false;
      if (token != null && token.isNotEmpty) {
        // A phone that has pulled before remembers the catalogue version it
        // holds, so a shop whose shelf happens to be empty is not mistaken for
        // a phone that was wiped. And this screen never shows on a phone that
        // already has its shop: no flash of it on every launch.
        final version = await store.syncValue(SyncEngine.catalogVersionKey);
        final pulled = version != null && version != '0';
        restore = !pulled &&
            await store.itemsInStockCount() == 0 &&
            await store.ticketCount() == 0;
      }
      return (restore: restore, login: login);
    } catch (_) {
      return (restore: false, login: false);
    }
  }

  /// One launch's numbers, sent as soon as there is a counter to stand behind.
  /// Fire and forget: it costs a request, never a frame, and a failure is
  /// written down so the next launch can report the reason instead of the
  /// record simply never arriving.
  Future<void> _reportLaunch(PharmacyStore store) async {
    try {
      final settings = await store.appSettings();
      final previous = settings['diag.launch'] ?? '';
      final diag = <String, dynamic>{
        'build': buildTag,
        'open': _opened,
        'at': DateTime.now().toIso8601String(),
        'frames': FrameStats.snapshot,
        'prev': previous.isEmpty ? null : _decoded(previous),
        'lastSend': settings['diag.last_send'] ?? '',
      };
      await store.setAppSetting('diag.pending', jsonEncode(diag));
      await sendLaunchRecord(store);
    } catch (_) {
      // Nothing to say and nothing to change on the counter.
    }
  }

  /// A stored record read back, or null when it is not the JSON object it
  /// should be.
  static Object? _decoded(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  /// Everything that is true once, run behind the counter. Each step is
  /// guarded by its own mark, so a step that was interrupted last time starts
  /// again - and this time he can see which one it is instead of watching a
  /// bar that does not move.
  Future<void> _maintain(PharmacyStore store) async {
    const total = 5;
    var done = 0;
    final marks = <String, int>{};
    Future<void> step(String label, Future<void> Function() work) async {
      final watch = Stopwatch()..start();
      if (mounted) {
        setState(() {
          _maintaining = true;
          _stepLabel = label;
          _stepDone = done;
          _stepTotal = total;
        });
      }
      // A breath between steps: the line that says which step this is gets a
      // frame of its own before the next one takes the thread, so the counter
      // stays his while the work happens behind it.
      await Future<void>.delayed(Duration.zero);
      try {
        await work();
      } finally {
        watch.stop();
        marks[label] = watch.elapsedMilliseconds;
        done += 1;
      }
    }

    try {
      // The counter is already up, so the file itself has to be proven open
      // before anything else: a damaged database must still land on the screen
      // that says so and offers his own copy back, not on an empty shelf.
      try {
        await store.appSettings();
      } catch (error) {
        if (mounted) {
          setState(() {
            _maintaining = false;
            _ready = false;
            _error = plainError(error);
          });
        }
        return;
      }
      await step('بنشيل صنف التجربة', () => clearSeedOnce(store));
      await step('بنحمّل قائمة أصنافك', () => loadStock(store));
      await step('بنستورد فواتيرك القديمة', () async {
        await importHistory(store, onProgress: (section, count) {
          if (!mounted) return;
          setState(() {
            if (section == 't') _tickets = count;
            if (section == 'p') _purchases = count;
            if (section == 'v') _vendors = count;
          });
        });
      });
      final diag = {
        'open': _opened,
        'total': _clock.elapsedMilliseconds,
        'steps': marks,
        'frames': FrameStats.snapshot,
        'backupMs': await store.appSettings().then(
            (settings) => settings['backup.lastMs'] ?? ''),
        'at': DateTime.now().toIso8601String(),
      };
      await store.setAppSetting('diag.launch', jsonEncode(diag));
      // The same numbers go to the server, so the shop's own agent can read
      // how the launch went on this phone without asking him for anything.
      // Fire and forget, and after the counter is up: a diagnostic that costs
      // a frame is worse than no diagnostic.
      unawaited(() async {
        try {
          // The same record again, this time with every step timed. Kept until
          // it lands: his line drops, and a launch that could not report
          // itself is sent by the next one that can. Only the newest is kept -
          // one record, replaced, never a queue that grows.
          final full = <String, dynamic>{...diag, 'build': buildTag};
          await store.setAppSetting('diag.pending', jsonEncode(full));
          await sendLaunchRecord(store);
        } catch (_) {
          // Nothing to do and nothing to say.
        }
      }());
    } catch (error) {
      // A step that fails never takes the counter with it: its mark stays
      // unset, so the next launch tries the same step again.
      try {
        await store.setAppSetting(
            'diag.launch', '{"open":$_opened,"failed":"$error"}');
      } catch (_) {}
    } finally {
      if (mounted) {
        setState(() {
          _maintaining = false;
          _stepDone = total;
        });
      }
      // The shop is his the moment the counter is down. The sync is the one
      // step that talks to a network for twenty seconds, and it used to hold
      // the counter up while it did: he read that as the app freezing. It runs
      // now with nothing in front of it, and the sync screen says so.
      unawaited(_syncBehindTheCounter(store));
      // The copy of the database was the longest step of the opening - 724 ms
      // on his phone, five of eight frames over budget - and nothing on the
      // glass waited on it. It runs now a second after the counter is up, on
      // its own. The day is marked only once a file exists, so a launch that
      // closes before it runs is caught up by the next one, exactly as before.
      _backup = Timer(const Duration(seconds: 1), () => _backupAfterTheCounter(store));
      _pusher = Timer.periodic(const Duration(seconds: 5), (_) => _pushQueue(store));
    }
  }

  Future<void> _pushQueue(PharmacyStore store) async {
    if (_pushing) return;
    _pushing = true;
    try {
      final engine = SyncEngine(store, SyncClient());
      final token = await engine.token();
      if (token == null || token.isEmpty) return;
      if (await store.pendingOutbox().then((rows) => rows.isEmpty)) return;
      await engine.drain();
    } catch (_) {
      // The queue keeps its rows; the next tick tries again.
    } finally {
      _pushing = false;
    }
  }

  /// The day's copy, taken with nothing in front of it.
  Future<void> _backupAfterTheCounter(PharmacyStore store) async {
    final watch = Stopwatch()..start();
    await _backupToday(store);
    watch.stop();
    try {
      await store.setAppSetting('backup.lastMs', '${watch.elapsedMilliseconds}');
    } catch (_) {}
  }

  /// Everything that talks to the server, run after the counter is gone.
  ///
  /// One burst per launch: it stops when the budget runs out or when he starts
  /// selling, keeps its cursor, and the next launch carries on from there. No
  /// step here is allowed to put a counter back on the glass.
  Future<void> _syncBehindTheCounter(PharmacyStore store) async {
    final watch = Stopwatch()..start();
    try {
      final engine = SyncEngine(store, SyncClient());
      final token = await engine.token();
      if (token == null || token.isEmpty) return;
      // A breath after the counter: the first screen paints, then this starts.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await store.setSyncValue('sync.busy', DateTime.now().toIso8601String());
      await engine.drain();
      // The history goes up in the same launch, page after page, until it is
      // done: a cap of 150 operations a launch left the queue growing all day
      // and one supplier invoice never arriving. It still stops the moment he
      // opens an invoice to write, and picks up where it stopped.
      var pushedAny = false;
      for (var round = 0; round < 40; round++) {
        if (!await engine.hasNewHistory()) break;
        if (invoiceOpen.value) break;
        final report = await engine.pushHistory(
            maxOps: 500, mayContinue: () => !invoiceOpen.value);
        if (report.pushed > 0 || report.duplicates > 0) pushedAny = true;
        if (report.pushed == 0 && report.duplicates == 0) break;
      }
      if (!pushedAny) await engine.pullCatalog();
    } catch (error) {
      // No network, the server is down, or the server refused a batch: the
      // queue keeps its rows and the next launch tries again — but the reason
      // is written down, so the mirror can say it instead of the upload simply
      // stopping.
      try {
        final text = plainError(error);
        await store.setSyncValue(
            'sync.push.error', '${DateTime.now().toIso8601String()} $text');
      } catch (_) {}
    } finally {
      watch.stop();
      try {
        await store.setSyncValue('sync.busy', '');
        await store.setSyncValue('sync.last', '${watch.elapsedMilliseconds}');
      } catch (_) {}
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
      if (_showLogin) {
        return ProviderScope(
          overrides: overrides,
          child: LoginScreen(
            onDone: () => setState(() {
              _showLogin = false;
              _showRestore = true;
            }),
          ),
        );
      }
      if (_showRestore) {
        return ProviderScope(
          overrides: overrides,
          child: RestoreScreen(
            onDone: () => setState(() => _showRestore = false),
            onStartFresh: () => setState(() => _showRestore = false),
          ),
        );
      }
      return ProviderScope(
        overrides: overrides,
        child: Stack(
          children: [
            const PharmacyApp(),
            // The counter is his; the work behind it is ours, and it says so
            // without standing in his way.
            if (_maintaining)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _maintenanceBar(),
              ),
          ],
        ),
      );
    }
    // Before the books are open: his own counter, drawn from constants, with
    // grey bars where the numbers will land. It costs one static frame and
    // nothing else - no database, no decode, no animation beyond the strip.
    final importing = _tickets > 0 || _purchases > 0 || _vendors > 0;
    final step = _stepTotal == 0 ? 0 : _stepDone + 1;
    final percent = _error != null || _stepTotal == 0
        ? null
        : (step * 100 / _stepTotal).round();
    // A damaged file is not a slow launch: that one keeps its own screen,
    // with the two ways out of it - his own backup, or starting fresh.
    if (_error != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(kPalette),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: _failed(),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: HomeSkeleton(
          shop: '',
          date: arabicDate(DateTime.now()),
          title: _slow
              ? 'بياخد وقت أطول من المعتاد'
              : (_stepLabel.isEmpty ? 'بنجهّز الأصناف' : _stepLabel),
          detail: _slow
              ? 'بنكمّل على الأصناف — استنى شوية أو جرّب تاني'
              : importing
                  ? '${groupDigits(_tickets)} فاتورة · من الفون'
                  : (_stepTotal == 0 ? 'من الفون' : '$step من $_stepTotal'),
          percent: percent,
          slow: _slow,
          onRetry: _slow
              ? () {
                  setState(() => _slow = false);
                  _open();
                }
              : null,
        ),
      ),
    );
  }

  /// A thin line at the top of his screen while the app catches up on
  /// something it only does once: which step, how many of how many.
  Widget _maintenanceBar() => Material(
        color: kPalette.tonal,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(_stepLabel,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: kPalette.ink)),
                    const Spacer(),
                    Text('${_stepDone + 1} من $_stepTotal',
                        style: TextStyle(fontSize: 12, color: kPalette.muted)),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  minHeight: 4,
                  value: _stepTotal == 0 ? null : (_stepDone + 1) / _stepTotal,
                  backgroundColor: kPalette.surface,
                  color: kPalette.accent,
                ),
              ],
            ),
          ),
        ),
      );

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
          Text(
              'الملف اللي فيه الدفاتر مش راضي يتفتح. مفيش حاجة اتمسحت، '
              'ومفيش حاجة اتغيرت. ترجّع نسخة محفوظة عندك، أو تبدأ من جديد.',
              textAlign: TextAlign.center,
              style:
                  TextStyle(fontSize: 13, height: 1.5, color: kPalette.muted)),
          const SizedBox(height: 14),
          SizedBox(
            height: Sizes.button,
            child: FilledButton.icon(
              onPressed: _restoreFromBackup,
              icon: const Icon(Icons.settings_backup_restore_rounded, size: 18),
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
      await BackupFiles.moveBrokenAside();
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
