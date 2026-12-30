import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// A voice note recorded on the phone and handed over as bytes.
///
/// The file lives in the app's own temp folder for the length of the request
/// and is deleted as soon as it is read: the note is not kept, because nothing
/// about an invoice is kept on the phone until he presses save.
class VoiceNote {
  VoiceNote._(this._recorder, this.path);

  final AudioRecorder _recorder;
  final String path;

  static Future<VoiceNote?> start() async {
    final recorder = AudioRecorder();
    if (!await recorder.hasPermission()) {
      await recorder.dispose();
      return null;
    }
    final dir = await getTemporaryDirectory();
    final path = p.join(
        dir.path, 'invoice-${DateTime.now().millisecondsSinceEpoch}.wav');
    // 16 kHz mono wav: what a speech model wants, and small enough to send in
    // one request.
    await recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 128000,
      ),
      path: path,
    );
    return VoiceNote._(recorder, path);
  }

  /// Stops the recording and returns the bytes, deleting the file.
  Future<List<int>?> stop() async {
    final file = await _recorder.stop();
    await _recorder.dispose();
    final target = file ?? path;
    final handle = File(target);
    if (!await handle.exists()) return null;
    final bytes = await handle.readAsBytes();
    try {
      await handle.delete();
    } catch (_) {
      // A temp file that outlives the request is not worth a failure.
    }
    return bytes.isEmpty ? null : bytes;
  }

  Future<void> cancel() async {
    try {
      await _recorder.cancel();
    } catch (_) {
      // Already stopped.
    }
    await _recorder.dispose();
    final handle = File(path);
    if (await handle.exists()) {
      try {
        await handle.delete();
      } catch (_) {}
    }
  }
}
