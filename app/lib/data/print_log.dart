import 'dart:convert';

import 'package:pharma_core/pharma_core.dart';

/// One line in the print log: when, on what, for what, and what went wrong.
/// Nothing from the till itself is kept here — no prices, no customer, no
/// invoice totals — because the log is for the printer, not for the shop.
class PrintEntry {
  const PrintEntry({
    required this.at,
    required this.device,
    required this.kind,
    required this.ok,
    this.message = '',
  });

  final DateTime at;

  /// The printer as it named itself, or 'USB' when it never got that far.
  final String device;

  /// What was being printed: 'label', 'test' or 'receipt'.
  final String kind;
  final bool ok;
  final String message;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'device': device,
        'kind': kind,
        'ok': ok,
        'message': message,
      };

  static PrintEntry fromJson(Map<String, dynamic> json) => PrintEntry(
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime(2000),
        device: json['device'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        ok: json['ok'] as bool? ?? false,
        message: json['message'] as String? ?? '',
      );
}

/// The last few prints, kept in the settings table so the printer screen can
/// say what happened last time without a new table and without a migration.
class PrintLog {
  const PrintLog(this.store);

  final PharmacyStore store;

  static const String _key = 'print.log';

  /// Twenty lines is a week of printing and still one small row.
  static const int keep = 20;

  Future<List<PrintEntry>> read() async {
    final settings = await store.appSettings();
    final raw = settings[_key] ?? '';
    if (raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final entry in list)
          if (entry is Map<String, dynamic>) PrintEntry.fromJson(entry),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(PrintEntry entry) async {
    final entries = [entry, ...await read()];
    final kept = entries.take(keep).toList();
    await store.setAppSetting(
        _key, jsonEncode([for (final e in kept) e.toJson()]));
  }
}
