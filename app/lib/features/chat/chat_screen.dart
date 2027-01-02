import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/ai/name_column.dart';
import '../../data/chat/chat_client.dart';
import '../../data/sync/sync_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

/// The chat where a supplier invoice is opened: he sends a photograph of the
/// page, the lines come back matched to his own catalogue, a line that is not
/// certain is settled in one card, and a spoken command changes the invoice and
/// shows what changed.
///
/// Nothing here adds money up. The server owns the invoice and computes every
/// figure; the screen draws what it is told and never a second opinion.

/// Arabic-Indic digits, the way the rest of this screen writes numbers.
String arNum(num value, {int decimals = 2}) {
  final text = value.toStringAsFixed(decimals);
  final out = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (char == '.') {
      out.write('٫');
    } else if (char == ',') {
      out.write('٬');
    } else {
      out.write(_arabicDigits[char] ?? char);
    }
  }
  return out.toString();
}

const Map<String, String> _arabicDigits = {
  '0': '٠', '1': '١', '2': '٢', '3': '٣', '4': '٤',
  '5': '٥', '6': '٦', '7': '٧', '8': '٨', '9': '٩',
};

String arCount(int value, {required String one, required String two, required String many}) {
  final n = value.abs();
  if (n == 2) return '٢ $two';
  if (n >= 3 && n <= 10) return '${arNum(n, decimals: 0)} $many';
  return '${arNum(n, decimals: 0)} $one';
}

String money(num value) => '${arNum(value)} $kCurrency';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key})
      : previewMessages = null,
        previewDraft = null,
        previewPhotos = null;

  /// The same screen drawn from canned data, with no network and no timers, so
  /// the prove harness can photograph it. Only `tool/prove_chat.dart` uses it.
  const ChatScreen.preview({
    super.key,
    required this.previewMessages,
    required this.previewDraft,
    this.previewPhotos = const {},
  });

  final List<ChatMessage>? previewMessages;
  final ChatDraft? previewDraft;
  final Map<String, Uint8List>? previewPhotos;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ChatClient _client = ChatClient();
  final ScrollController _scroll = ScrollController();
  final TextEditingController _input = TextEditingController();

  String? _threadId;
  List<ChatMessage> _messages = const [];
  ChatDraft? _draft;
  double? _firstTotal;
  bool _pending = false;
  bool _loading = true;
  bool _sending = false;
  bool _busyCard = false;
  String? _error;

  /// The photograph he picked, kept on the phone: the thread shows the copy it
  /// already has instead of asking the server for bytes it never stored.
  final Map<String, Uint8List> _photos = {};

  Timer? _poll;
  Timer? _tick;
  DateTime _now = DateTime.now();
  String? _token;

  @override
  void initState() {
    super.initState();
    final preview = widget.previewMessages;
    if (preview != null) {
      _loading = false;
      _messages = preview;
      _draft = widget.previewDraft;
      _firstTotal = widget.previewDraft?.total;
      _photos.addAll(widget.previewPhotos ?? const {});
      return;
    }
    _open();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  Future<String?> _auth() async {
    _token ??= await ref.read(syncEngineProvider).token();
    return _token;
  }

  Future<void> _open() async {
    final token = await _auth();
    if (token == null) {
      setState(() {
        _loading = false;
        _error = 'الجهاز مش مربوط بالحساب. سجّل الدخول من «المزيد ← المزامنة».';
      });
      return;
    }
    await _refresh(quiet: true);
  }

  Future<void> _refresh({bool quiet = false}) async {
    final token = await _auth();
    if (token == null) return;
    try {
      final thread = await _client.thread(token, threadId: _threadId);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _threadId = thread.threadId.isEmpty ? _threadId : thread.threadId;
        _messages = thread.messages;
        _draft = thread.draft;
        _firstTotal ??= thread.draft?.total;
        _pending = thread.pending;
        _error = null;
      });
      _afterFrameScroll();
      _syncTimers();
    } on ChatException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!quiet) _error = error.message;
      });
    }
  }

  /// Polling is a cost he pays for on mobile data: it runs only while a message
  /// he sent is still waiting for its answer, and stops the moment it lands.
  void _syncTimers() {
    if (_pending) {
      _poll ??= Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        _refresh();
      });
      _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _now = DateTime.now());
      });
    } else {
      _poll?.cancel();
      _poll = null;
      _tick?.cancel();
      _tick = null;
    }
  }

  void _afterFrameScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  void _say(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  // --- sending ------------------------------------------------------------

  Future<void> _pickPhoto() async {
    if (_sending) return;
    const type = XTypeGroup(
      label: 'صور',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    final file = await openFile(acceptedTypeGroups: const [type]);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      _say('الصورة فاضية. جرّب صورة تانية.');
      return;
    }
    // Small enough to leave the shop on a slow line, and made off the frame
    // that draws the screen so the bubble appears at once.
    final prepared = await preparePhoto(bytes);
    final photo = prepared['photo'] ?? bytes;
    if (!mounted) return;

    final tempId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _sending = true;
      _error = null;
      _photos[tempId] = photo;
      _messages = [
        ..._messages,
        ChatMessage(
          id: tempId,
          seq: (_messages.isEmpty ? 0 : _messages.last.seq) + 1,
          role: 'user',
          kind: 'photo',
          text: '',
          status: 'sending',
          at: DateTime.now(),
        ),
      ];
      _pending = true;
    });
    _afterFrameScroll();
    _syncTimers();

    final token = await _auth();
    if (token == null) return;
    try {
      final result = await _client.sendPhoto(
        token,
        image: base64Encode(photo),
        mime: 'image/jpeg',
        threadId: _threadId,
      );
      if (!mounted) return;
      setState(() {
        _threadId = result.threadId;
        final bytesForPhoto = _photos.remove(tempId);
        if (bytesForPhoto != null) _photos[result.messageId] = bytesForPhoto;
        _messages = _messages
            .map((message) => message.id == tempId
                ? ChatMessage(
                    id: result.messageId,
                    seq: result.seq,
                    role: 'user',
                    kind: 'photo',
                    text: '',
                    status: 'queued',
                    at: message.at,
                  )
                : message)
            .toList(growable: false);
        _sending = false;
      });
      _refresh(quiet: true);
    } on ChatException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _pending = false;
        _messages = _messages
            .map((message) => message.id == tempId
                ? ChatMessage(
                    id: tempId,
                    seq: message.seq,
                    role: 'user',
                    kind: 'photo',
                    text: '',
                    status: 'failed',
                    at: message.at,
                  )
                : message)
            .toList(growable: false);
      });
      _say(error.message);
      _syncTimers();
    }
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    _input.clear();
    final token = await _auth();
    if (token == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final result =
          await _client.sendText(token, text, threadId: _threadId);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _threadId = result.threadId;
        _pending = true;
      });
      _refresh(quiet: true);
      _syncTimers();
    } on ChatException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      _say(error.message);
    }
  }

  Future<void> _pickCandidate(int lineNo, String itemId) async {
    final token = await _auth();
    final threadId = _threadId;
    if (token == null || threadId == null || _busyCard) return;
    setState(() => _busyCard = true);
    try {
      await _client.pick(token, threadId: threadId, lineNo: lineNo, itemId: itemId);
      await _refresh(quiet: true);
    } on ChatException catch (error) {
      _say(error.message);
    } finally {
      if (mounted) setState(() => _busyCard = false);
    }
  }

  Future<void> _act(String action) async {
    final token = await _auth();
    final threadId = _threadId;
    if (token == null || threadId == null || _busyCard) return;
    setState(() => _busyCard = true);
    try {
      await _client.act(token, threadId: threadId, action: action);
      await _refresh(quiet: true);
    } on ChatException catch (error) {
      _say(error.message);
    } finally {
      if (mounted) setState(() => _busyCard = false);
    }
  }

  // --- the screen ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return SubPage(
      title: 'مساعد نور',
      subtitle: draft == null
          ? 'شات الفواتير'
          : 'فاتورة ${draft.number.isEmpty ? '' : arNum(int.tryParse(draft.number) ?? 0, decimals: 0)}'
              '${draft.supplier.isEmpty ? '' : ' · ${draft.supplier}'}',
      back: '/purchase',
      body: Column(
        children: [
          if (draft != null) _InvoiceDock(draft: draft, firstTotal: _firstTotal),
          if (_error != null) _ErrorStrip(message: _error!, onClose: () => setState(() => _error = null)),
          Expanded(child: _body()),
        ],
      ),
      footer: _Composer(
        controller: _input,
        busy: _sending,
        onPhoto: _pickPhoto,
        onSend: _sendText,
      ),
    );
  }

  Widget _body() {
    final palette = kPalette;
    if (_loading) {
      return Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: palette.accent),
        ),
      );
    }
    if (_messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
        children: [
          Text('فاتورة جديدة من صورة واحدة',
              style: TextStyle(
                  fontSize: 21, fontWeight: FontWeight.w700, color: palette.ink, height: 1.4)),
          const SizedBox(height: 8),
          Text(
            'صوّر الطلبية، وأنا أطلع السطور وأطابقها على كتالوج الصيدلية. '
            'مفيش حاجة بتتحفظ غير لما توافق.',
            style: TextStyle(fontSize: 13, color: palette.muted, height: 1.75),
          ),
          const SizedBox(height: 18),
          _ActionRow(
            icon: Icons.photo_camera_rounded,
            title: 'صوّر الطلبية',
            subtitle: 'أسرع وأدق — بقرا السطور بنفسي',
            primary: true,
            onTap: _pickPhoto,
          ),
          const SizedBox(height: 8),
          _ActionRow(
            icon: Icons.mic_rounded,
            title: 'اكتب أو قول اللي عايزه',
            subtitle: '«شيل السطر ٧ والخصم ١٥»',
            onTap: () => _input.text.isEmpty ? null : null,
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[_messages.length - 1 - index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _message(message),
        );
      },
    );
  }

  Widget _message(ChatMessage message) {
    if (message.kind == 'photo') return _photoBubble(message);
    if (message.kind == 'note') return _noteBubble(message);
    if (message.kind == 'card') {
      // A card with nothing in it is a blank bubble, and a blank bubble reads
      // as the app being broken. The server refuses to write one; the screen
      // refuses to draw one.
      if (message.data == null) return const SizedBox.shrink();
      switch (message.card) {
        case 'invoice':
          return _InvoiceCard(
            data: message.data!,
            onLines: () => _showLines(message.data!),
          );
        case 'choice':
          return _ChoiceCard(
            data: message.data!,
            busy: _busyCard,
            onPick: (itemId) =>
                _pickCandidate((message.data!['line'] as num).toInt(), itemId),
            onMissing: () => _pickCandidate((message.data!['line'] as num).toInt(), ''),
          );
        case 'result':
          return _ResultCard(
            data: message.data!,
            busy: _busyCard,
            onSave: () => _act('save'),
            onUndo: () => _act('undo'),
          );
        default:
          return const SizedBox.shrink();
      }
    }
    if (message.text.trim().isEmpty) return const SizedBox.shrink();
    return message.isUser ? _textBubble(message) : _assistantBubble(message);
  }

  Widget _textBubble(ChatMessage message) {
    final palette = kPalette;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: palette.accent,
          borderRadius: BorderRadius.circular(Radii.field),
        ),
        child: Text(message.text,
            style: TextStyle(fontSize: 14, height: 1.6, color: palette.onAccent)),
      ),
    );
  }

  Widget _photoBubble(ChatMessage message) {
    final palette = kPalette;
    final bytes = _photos[message.id];
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.field),
            child: bytes == null
                ? Container(
                    width: 190,
                    height: 130,
                    color: palette.tint,
                    alignment: Alignment.center,
                    child: Icon(Icons.receipt_long_rounded,
                        size: 26, color: palette.accent),
                  )
                : Image.memory(bytes, width: 190, fit: BoxFit.cover, gaplessPlayback: true),
          ),
          const SizedBox(height: 6),
          _statusLine(message),
        ],
      ),
    );
  }

  Widget _statusLine(ChatMessage message) {
    final palette = kPalette;
    final (label, colour, showDot) = switch (message.status) {
      'sending' => ('بيبعت…', palette.muted, true),
      'queued' => ('اتبعتت', palette.muted, true),
      'delivered' => ('وصلت', palette.muted, true),
      'answered' => ('اتقرأت', palette.muted, false),
      'failed' => ('متوصلتش — جرّب تاني', palette.danger, false),
      _ => ('اتبعتت', palette.muted, false),
    };
    final waiting = message.status == 'queued' || message.status == 'delivered';
    final elapsed = _now.difference(message.at).inSeconds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
        ],
        Text(
          waiting ? 'بتتقرا · ${arNum(elapsed < 0 ? 0 : elapsed, decimals: 0)}ث' : label,
          style: TextStyle(fontSize: 11, color: waiting ? palette.accent : colour),
        ),
      ],
    );
  }

  Widget _assistantBubble(ChatMessage message) {
    final palette = kPalette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(color: palette.tint, shape: BoxShape.circle),
          child: Icon(Icons.memory_rounded, size: 15, color: palette.accent),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              message.text,
              style: TextStyle(fontSize: 14.5, height: 1.75, color: palette.ink),
            ),
          ),
        ),
      ],
    );
  }

  Widget _noteBubble(ChatMessage message) {
    final palette = kPalette;
    final reason = (message.data?['reason'] ?? '').toString();
    final text = switch (reason) {
      'email_not_configured' || 'email_sender_missing' =>
        'الشات مش متظبط على السيرفر لسه — ناقص مفتاح الإرسال.',
      'email_failed' => 'الإيميل ماوصلش. جرّب تبعت تاني.',
      _ => message.text,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.warm,
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: palette.onWarm),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12.5, color: palette.onWarm, height: 1.6)),
          ),
        ],
      ),
    );
  }

  void _showLines(Map<String, dynamic> data) {
    final items = (data['items'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (context, controller) => _LinesSheet(items: items, controller: controller),
      ),
    );
  }
}

// --- the invoice, pinned under the header ---------------------------------

class _InvoiceDock extends StatelessWidget {
  const _InvoiceDock({required this.draft, this.firstTotal});

  final ChatDraft draft;
  final double? firstTotal;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final changed = firstTotal != null && (firstTotal! - draft.total).abs() > 0.005;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: CustomPaint(
        foregroundPainter: _ZigzagPainter(palette.app),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: palette.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('إجمالي الفاتورة',
                      style: TextStyle(fontSize: 11.5, color: palette.muted)),
                  const Spacer(),
                  if (draft.saved)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: palette.tint,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Text('محفوظة',
                          style: TextStyle(fontSize: 10.5, color: palette.accent)),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    arNum(draft.total),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      letterSpacing: -1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(kCurrency, style: TextStyle(fontSize: 12, color: palette.muted)),
                  const Spacer(),
                  if (changed)
                    Text(
                      arNum(firstTotal!),
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.muted,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: palette.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.pill),
                child: Row(
                  children: [
                    Expanded(
                      flex: draft.lines == 0 ? 1 : (draft.matched * 100 ~/ draft.lines).clamp(1, 100),
                      child: Container(height: 4, color: palette.accent),
                    ),
                    Expanded(
                      flex: draft.lines == 0 ? 0 : 100 - (draft.matched * 100 ~/ draft.lines).clamp(1, 100),
                      child: Container(height: 4, color: palette.line),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _dot(palette, palette.accent),
                  const SizedBox(width: 5),
                  Text('${arNum(draft.matched, decimals: 0)} مطابق',
                      style: TextStyle(fontSize: 11.5, color: palette.muted)),
                  const SizedBox(width: 12),
                  if (draft.choice > 0) ...[
                    _dot(palette, palette.warn),
                    const SizedBox(width: 5),
                    Text('${arNum(draft.choice, decimals: 0)} محتاجين اختيارك',
                        style: TextStyle(fontSize: 11.5, color: palette.onWarm)),
                    const SizedBox(width: 12),
                  ],
                  const Spacer(),
                  Text(
                    arCount(draft.lines, one: 'سطر', two: 'سطرين', many: 'سطور'),
                    style: TextStyle(fontSize: 11.5, color: palette.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Palette palette, Color colour) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
      );
}

/// The torn edge of a receipt: what makes the dock read as a paper slip under
/// the header rather than another card.
class _ZigzagPainter extends CustomPainter {
  _ZigzagPainter(this.colour);
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    const tooth = 9.0;
    final paint = Paint()..color = colour;
    final path = Path();
    final top = size.height - 7;
    path.moveTo(0, top);
    var x = 0.0;
    var down = false;
    while (x < size.width) {
      x += tooth;
      path.lineTo(x, down ? top + 7 : top);
      down = !down;
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ZigzagPainter oldDelegate) => oldDelegate.colour != colour;
}

// --- cards ----------------------------------------------------------------

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.data, required this.onLines});

  final Map<String, dynamic> data;
  final VoidCallback onLines;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final lines = (data['lines'] as num?)?.toInt() ?? 0;
    final matched = (data['matched'] as num?)?.toInt() ?? 0;
    final choice = (data['choice'] as num?)?.toInt() ?? 0;
    final total = (data['total'] as num?)?.toDouble() ?? 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, size: 17, color: palette.accent),
              const SizedBox(width: 6),
              Text('فاتورة مبدئية',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.ink)),
              const Spacer(),
              Text(money(total),
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${arCount(lines, one: 'سطر', two: 'سطرين', many: 'سطور')} · '
            '${arNum(matched, decimals: 0)} مطابق'
            '${choice > 0 ? ' · ${arNum(choice, decimals: 0)} محتاجين اختيارك' : ''}',
            style: TextStyle(fontSize: 12, color: palette.muted, height: 1.6),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: onLines,
                  style: TextButton.styleFrom(
                    foregroundColor: palette.accent,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.field)),
                  ),
                  child: const Text('السطور', style: TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChoiceCard extends StatefulWidget {
  const _ChoiceCard({
    required this.data,
    required this.busy,
    required this.onPick,
    required this.onMissing,
  });

  final Map<String, dynamic> data;
  final bool busy;
  final ValueChanged<String> onPick;
  final VoidCallback onMissing;

  @override
  State<_ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<_ChoiceCard> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final data = widget.data;
    final line = (data['line'] as num?)?.toInt() ?? 0;
    final name = data['name']?.toString() ?? '';
    final packs = (data['packs'] as num?)?.toInt() ?? 1;
    final cost = (data['cost'] as num?)?.toDouble() ?? 0;
    final discount = (data['discount'] as num?)?.toDouble() ?? 0;
    final candidates = (data['candidates'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.warn.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: palette.warm, borderRadius: BorderRadius.circular(Radii.pill)),
                child: Text('سطر ${arNum(line, decimals: 0)}',
                    style: TextStyle(fontSize: 10.5, color: palette.onWarm)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: palette.ink)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${arNum(packs, decimals: 0)} علبة · ${money(cost)}'
            '${discount > 0 ? ' · خصم ${arNum(discount, decimals: 0)}٪' : ''}',
            style: TextStyle(fontSize: 12, color: palette.muted),
          ),
          const SizedBox(height: 10),
          Text('مش متأكد من السطر ده. أقرب حاجتين في كتالوجك:',
              style: TextStyle(fontSize: 12, color: palette.muted, height: 1.6)),
          const SizedBox(height: 8),
          for (final candidate in candidates)
            _candidateRow(candidate, palette),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: (_selected == null || widget.busy)
                      ? null
                      : () => widget.onPick(_selected!),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button)),
                  ),
                  child: Text('أكّد الاختيار', style: TextStyle(fontSize: 13, color: palette.onAccent)),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: widget.busy ? null : widget.onMissing,
                style: TextButton.styleFrom(
                  foregroundColor: palette.muted,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                child: const Text('مش موجود', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _candidateRow(Map<String, dynamic> candidate, Palette palette) {
    final id = candidate['id']?.toString() ?? '';
    final selected = _selected == id;
    final name = (candidate['nameAr']?.toString().isNotEmpty ?? false)
        ? candidate['nameAr'].toString()
        : candidate['name']?.toString() ?? '';
    final cost = (candidate['cost'] as num?)?.toDouble();
    final percent = (candidate['percent'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: widget.busy ? null : () => setState(() => _selected = id),
        borderRadius: BorderRadius.circular(Radii.field),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? palette.tint : palette.surface,
            borderRadius: BorderRadius.circular(Radii.field),
            border: Border.all(color: selected ? palette.accent : palette.line),
          ),
          child: Row(
            children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 17, color: selected ? palette.accent : palette.line),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: palette.ink, height: 1.5)),
              ),
              if (cost != null)
                Text(money(cost),
                    style: TextStyle(fontSize: 12, color: palette.muted)),
              const SizedBox(width: 8),
              Text('${arNum(percent, decimals: 0)}٪',
                  style: TextStyle(fontSize: 11, color: palette.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.data,
    required this.busy,
    required this.onSave,
    required this.onUndo,
  });

  final Map<String, dynamic> data;
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final actions = (data['actions'] as List? ?? const []).map((e) => e.toString()).toList();
    final diff = (data['diff'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
    final totals = (data['totals'] as Map<String, dynamic>?) ?? const {};
    final before = (totals['before'] as num?)?.toDouble() ?? 0;
    final after = (totals['after'] as num?)?.toDouble() ?? 0;
    final saved = data['saved'] == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, size: 17, color: palette.accent),
              const SizedBox(width: 6),
              Text('نفّذت أمرك',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.ink)),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(actions.join(' · '),
                style: TextStyle(fontSize: 11.5, color: palette.muted, height: 1.6)),
          ],
          if (diff.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: palette.line)),
              ),
              child: Column(
                children: [
                  for (final row in diff)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${row['name'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: palette.ink),
                            ),
                          ),
                          Text(
                            '${(row['delta'] as num? ?? 0) > 0 ? '+' : '−'}${arNum(((row['delta'] as num? ?? 0)).abs())}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: (row['delta'] as num? ?? 0) > 0 ? palette.danger : palette.accent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('الإجمالي',
                  style: TextStyle(fontSize: 11.5, color: palette.muted)),
              const SizedBox(width: 8),
              Text(arNum(after),
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              const SizedBox(width: 4),
              Text(kCurrency, style: TextStyle(fontSize: 11, color: palette.muted)),
              const Spacer(),
              if ((before - after).abs() > 0.005)
                Text(arNum(before),
                    style: TextStyle(
                        fontSize: 12,
                        color: palette.muted,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: palette.muted)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: busy || saved ? null : onSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.button)),
                  ),
                  child: Text(saved ? 'اتحفظت' : 'سجّل الفاتورة',
                      style: TextStyle(fontSize: 13, color: palette.onAccent)),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: busy ? null : onUndo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.ink,
                  side: BorderSide(color: palette.line),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.button)),
                ),
                child: const Text('رجّع', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinesSheet extends StatelessWidget {
  const _LinesSheet({required this.items, required this.controller});

  final List<Map<String, dynamic>> items;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Text('السطور',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.ink)),
              const SizedBox(width: 8),
              Text('${arNum(items.length, decimals: 0)} سطر',
                  style: TextStyle(fontSize: 12, color: palette.muted)),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            itemCount: items.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: palette.line),
            itemBuilder: (context, index) {
              final item = items[index];
              final status = item['status']?.toString() ?? '';
              final colour = switch (status) {
                'matched' => palette.accent,
                'choice' => palette.warn,
                _ => palette.danger,
              };
              final label = switch (status) {
                'matched' => 'مطابق',
                'choice' => 'محتاج اختيارك',
                _ => 'مش في الكتالوج',
              };
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(arNum((item['no'] as num?)?.toInt() ?? index + 1, decimals: 0),
                          style: TextStyle(fontSize: 11.5, color: palette.muted)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['name']?.toString() ?? '',
                              style: TextStyle(fontSize: 13, color: palette.ink, height: 1.5)),
                          const SizedBox(height: 2),
                          Text(
                            '${arNum((item['packs'] as num?)?.toInt() ?? 1, decimals: 0)} علبة · '
                            '${money((item['cost'] as num?)?.toDouble() ?? 0)}'
                            '${((item['discount'] as num?)?.toDouble() ?? 0) > 0 ? ' · خصم ${arNum((item['discount'] as num?)?.toDouble() ?? 0, decimals: 0)}٪' : ''}',
                            style: TextStyle(fontSize: 11.5, color: palette.muted),
                          ),
                          const SizedBox(height: 2),
                          Text(label, style: TextStyle(fontSize: 10.5, color: colour)),
                        ],
                      ),
                    ),
                    Text(money((item['total'] as num?)?.toDouble() ?? 0),
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: palette.ink,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.card),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: primary ? palette.accent : palette.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: primary ? palette.accent : palette.line),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: primary ? Colors.white.withValues(alpha: 0.16) : palette.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: primary ? palette.onAccent : palette.accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: primary ? palette.onAccent : palette.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 11.5,
                          color: primary
                              ? palette.onAccent.withValues(alpha: 0.85)
                              : palette.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded,
                size: 18, color: primary ? palette.onAccent : palette.muted),
          ],
        ),
      ),
    );
  }
}

class _ErrorStrip extends StatelessWidget {
  const _ErrorStrip({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.hot,
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 16, color: palette.onHot),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: TextStyle(fontSize: 12, color: palette.onHot, height: 1.6)),
          ),
          InkWell(
            onTap: onClose,
            child: Icon(Icons.close_rounded, size: 15, color: palette.onHot),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.busy,
    required this.onPhoto,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onPhoto;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return Row(
      children: [
        InkWell(
          onTap: busy ? null : onSend,
          borderRadius: BorderRadius.circular(Radii.pill),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
            ),
            child: busy
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: palette.onAccent),
                  )
                : Icon(Icons.send_rounded, size: 20, color: palette.onAccent),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(color: palette.line),
            ),
            child: Center(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: TextStyle(fontSize: 13.5, color: palette.ink),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'اكتب أمر… أو دوس على الكاميرا',
                  hintStyle: TextStyle(fontSize: 13, color: palette.muted),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: busy ? null : onPhoto,
          borderRadius: BorderRadius.circular(Radii.pill),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: palette.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.photo_camera_rounded, size: 20, color: palette.accent),
          ),
        ),
      ],
    );
  }
}
