import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/history_import.dart';
import 'data/providers.dart';
import 'theme/tokens.dart';

/// The one thing that happens before the counter opens: his old invoices are
/// brought in from the PharmaFly export. It is done once, in batches, behind a
/// screen that shows the real count — not a spinner, and not a frozen app.
class Boot extends ConsumerStatefulWidget {
  const Boot({super.key});

  @override
  ConsumerState<Boot> createState() => _BootState();
}

class _BootState extends ConsumerState<Boot> {
  bool _ready = false;
  String? _error;
  int _tickets = 0;
  int _purchases = 0;
  int _vendors = 0;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      final store = ref.read(storeProvider);
      await importHistory(store, onProgress: (section, done) {
        if (!mounted) return;
        setState(() {
          if (section == 't') _tickets = done;
          if (section == 'p') _purchases = done;
          if (section == 'v') _vendors = done;
        });
      });
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const PharmacyApp();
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('بنستورد فواتيرك القديمة',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: kPalette.ink)),
        const SizedBox(height: 8),
        Text('مرة واحدة بس، وبعدها التطبيق يفتح على طول',
            style: TextStyle(fontSize: 13, color: kPalette.muted)),
        const SizedBox(height: 22),
        LinearProgressIndicator(
          minHeight: 6,
          backgroundColor: kPalette.tint,
          color: kPalette.accent,
        ),
        const SizedBox(height: 14),
        _line('فواتير البيع', _tickets, 49250),
        _line('فواتير المشتريات', _purchases, 1718),
        _line('الموردين', _vendors, 584),
      ],
    );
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
          Text('الاستيراد وقف',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kPalette.ink)),
          const SizedBox(height: 8),
          Text('مفيش حاجة ضاعت: اللي دخل محفوظ، والباقي هيكمّل لما تحاول تاني.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: kPalette.muted)),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              setState(() => _error = null);
              _run();
            },
            child: const Text('حاول تاني'),
          ),
        ],
      );
}
