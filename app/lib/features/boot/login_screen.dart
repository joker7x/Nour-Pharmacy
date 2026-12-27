import '../../data/error_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/sync/sync_client.dart';
import '../../data/providers.dart';
import '../../data/sync/sync_providers.dart';
import '../../theme/theme.dart';
import '../../theme/tokens.dart';

/// The only door into a shop: a phone number and a password he chooses once.
///
/// No shop code, and nothing derived from the device. The same two things open
/// the same shop on another phone, and a phone that already has data keeps it:
/// signing up makes what is on this phone the shop's data.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.onDone,
    this.hasLocalData,
    this.reason,
    this.embedded = false,
  });

  /// Why he is being asked, in his words, when the token was cut off rather
  /// than this being a first open.
  final String? reason;

  /// What to do when the two fields land. Null when the screen was opened
  /// from settings rather than standing in front of the counter: it goes back
  /// to where it came from instead.
  final VoidCallback? onDone;

  /// A phone that has been selling already. Its data becomes the shop's, so
  /// the screen says so instead of asking him to choose. Left null, the
  /// screen reads the phone itself.
  final bool? hasLocalData;

  /// Opened as a page from settings: no app of its own, and a way back. The
  /// screen is the same one the first run shows, so there is one door, not
  /// two that can drift apart.
  final bool embedded;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _hasLocal = false;

  @override
  void initState() {
    super.initState();
    _hasLocal = widget.hasLocalData ?? false;
    if (widget.hasLocalData == null) _readPhone();
  }

  /// A phone that has been selling says so on this screen, because its data
  /// is what the shop gets. Read here so a page opened from settings knows
  /// the same fact the first run does.
  Future<void> _readPhone() async {
    try {
      final store = ref.read(storeProvider);
      final shelf = (await store.allItems()).length;
      final tickets = await store.ticketCount();
      if (!mounted) return;
      setState(() => _hasLocal = shelf > 0 || tickets > 0);
    } catch (_) {
      // Unreadable phone: it still gets the plain screen.
    }
  }

  void _finish() {
    final done = widget.onDone;
    if (done != null) {
      done();
      return;
    }
    if (!mounted) return;
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.pop();
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String _message(Object error) {
    final text = plainError(error);
    return switch (text) {
      'phone_taken' => 'الرقم ده متسجل قبل كده — ادخل بكلمة السر',
      'bad_login' => 'الرقم أو كلمة السر مش مظبوطين',
      'bad_phone' => 'اكتب رقم موبايل مصري صحيح',
      'password_too_short' => 'كلمة السر 8 حروف على الأقل',
      'too_many_attempts' => 'محاولات كتير — استنى شوية وجرّب تاني',
      _ => 'ماحصلش: $text',
    };
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
      if (mounted) _finish();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() => _run(() async {
        await ref
            .read(syncEngineProvider)
            .signIn(_phone.text.trim(), _password.text);
      });

  Future<void> _signUp() => _run(() async {
        await ref
            .read(syncEngineProvider)
            .signUp(_phone.text.trim(), _password.text);
      });

  Future<void> _forgot() async {
    final client = ref.read(syncClientProvider);
    try {
      final ask = await client.resetRequest(_phone.text.trim());
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _ResetDialog(
          requestCode: ask.requestCode,
          minutes: ask.minutes,
          onComplete: (code, password) => client.resetComplete(
            phone: _phone.text.trim(),
            code: code,
            password: password,
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final page = Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: palette.app,
          body: SafeArea(
            child: Column(
              children: [
                if (widget.embedded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: _finish,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.arrow_forward_ios_rounded,
                                size: 18, color: palette.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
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
                      child: Icon(Icons.storefront_rounded,
                          size: 32, color: palette.accent),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('BS Pharmacy',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: palette.ink)),
                  const SizedBox(height: 6),
                  if (widget.reason != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: palette.warm,
                        borderRadius: BorderRadius.circular(Radii.field),
                      ),
                      child: Text(widget.reason!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12.5, color: palette.onWarm)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                      _hasLocal
                          ? 'ادخل برقم الموبايل وكلمة السر، وداتا الصيدلية اللي على الموبايل ده تبقى بتاعتك.'
                          : 'رقم الموبايل وكلمة السر بس. مفيش كود صيدلية.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13, height: 1.6, color: palette.muted)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 15, color: palette.ink),
                    decoration: const InputDecoration(
                      labelText: 'رقم الموبايل',
                      hintText: '01xxxxxxxxx',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    style: TextStyle(fontSize: 15, color: palette.ink),
                    decoration: const InputDecoration(
                      labelText: 'كلمة السر',
                      hintText: '8 حروف على الأقل',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!,
                        style:
                            TextStyle(fontSize: 12.5, color: palette.danger)),
                  ],
                  const Spacer(flex: 3),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _busy ? null : _signIn,
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.accent,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(Radii.button)),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text('ادخل',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: palette.onAccent)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _busy ? null : _signUp,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: palette.line),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(Radii.button)),
                      ),
                      child: Text(
                          _hasLocal
                              ? 'أنشئ صيدليتي بالداتا اللي على الموبايل'
                              : 'أنشئ صيدلية جديدة',
                          style: TextStyle(
                              fontSize: 13.5, color: palette.ink)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : _forgot,
                    child: Text('نسيت كلمة السر',
                        style:
                            TextStyle(fontSize: 12.5, color: palette.muted)),
                  ),
                ],
              ),
            ),
                  ),
              ],
            ),
          ),
        ));
    if (widget.embedded) return page;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(palette),
      home: page,
    );
  }
}

/// The reset that proves the number: one code out to the chat he already uses,
/// one code back that he types here.
class _ResetDialog extends StatefulWidget {
  const _ResetDialog({
    required this.requestCode,
    required this.minutes,
    required this.onComplete,
  });

  final String requestCode;
  final int minutes;
  final Future<void> Function(String code, String password) onComplete;

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return AlertDialog(
      backgroundColor: palette.surface,
      title: Text('نسيت كلمة السر',
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, color: palette.ink)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ابعت الكود ده في شات انستنكت، وهيوصلك كود تدخله هنا:',
              style: TextStyle(fontSize: 12.5, color: palette.muted)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: palette.tint,
              borderRadius: BorderRadius.circular(Radii.field),
            ),
            child: Text(widget.requestCode,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: palette.accent)),
          ),
          const SizedBox(height: 6),
          Text('الكود صالح ${widget.minutes} دقيقة.',
              style: TextStyle(fontSize: 11, color: palette.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'الكود اللي وصلك'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة السر الجديدة'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: TextStyle(fontSize: 12, color: palette.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('رجوع',
              style: TextStyle(fontSize: 14, color: palette.muted)),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    await widget.onComplete(_code.text.trim(), _password.text);
                    if (mounted) Navigator.of(context).pop();
                  } catch (error) {
                    if (mounted) {
                      setState(() {
                        _busy = false;
                        _error = 'الكود أو كلمة السر مش مظبوطين';
                      });
                    }
                  }
                },
          child: Text('غيّر كلمة السر',
              style: TextStyle(fontSize: 14, color: palette.accent)),
        ),
      ],
    );
  }
}
