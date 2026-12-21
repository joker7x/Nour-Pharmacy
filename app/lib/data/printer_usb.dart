import 'package:flutter/services.dart';

/// One USB device Android can see, as the printer screen reports it.
class UsbDeviceInfo {
  const UsbDeviceInfo({
    required this.name,
    required this.deviceName,
    required this.vendorId,
    required this.productId,
    required this.manufacturer,
    required this.hasPermission,
    required this.bulkOut,
    required this.interfaceClass,
  });

  final String name;
  final String deviceName;
  final int vendorId;
  final int productId;
  final String manufacturer;
  final bool hasPermission;

  /// The endpoint a job is written to, or -1 when the device has none, which
  /// is how a charge-only cable looks from here.
  final int bulkOut;
  final int interfaceClass;

  bool get canPrint => bulkOut >= 0;

  /// The pair that names this printer across launches.
  String get key => '$vendorId:$productId';

  String get vendorHex => vendorId.toRadixString(16).padLeft(4, '0').toUpperCase();
  String get productHex => productId.toRadixString(16).padLeft(4, '0').toUpperCase();

  static UsbDeviceInfo fromMap(Map<dynamic, dynamic> map) {
    final interfaces = (map['interfaces'] as List?) ?? const [];
    var bulkOut = -1;
    var interfaceClass = -1;
    for (final entry in interfaces) {
      final iface = entry as Map;
      final endpoint = (iface['bulkOut'] as num?)?.toInt() ?? -1;
      if (endpoint >= 0) {
        bulkOut = endpoint;
        interfaceClass = (iface['class'] as num?)?.toInt() ?? -1;
      }
    }
    return UsbDeviceInfo(
      name: (map['name'] as String?) ?? '',
      deviceName: (map['deviceName'] as String?) ?? '',
      vendorId: (map['vendorId'] as num?)?.toInt() ?? 0,
      productId: (map['productId'] as num?)?.toInt() ?? 0,
      manufacturer: (map['manufacturer'] as String?) ?? '',
      hasPermission: map['hasPermission'] == true,
      bulkOut: bulkOut,
      interfaceClass: interfaceClass,
    );
  }
}

/// What came back from a job. Either [written] is the number of bytes the
/// printer took, or [error] is the exact text of what went wrong.
class PrintOutcome {
  const PrintOutcome({this.written = 0, this.error, this.code = ''});

  final int written;
  final String? error;
  final String code;

  bool get ok => error == null && written > 0;
}

/// The phone's own USB socket, through the Android USB host API. Nothing here
/// throws: a failure comes back as text for the screen to show.
class UsbPrinter {
  const UsbPrinter();

  static const MethodChannel _channel = MethodChannel('nour.pharmacy/usb');

  Future<List<UsbDeviceInfo>> devices() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('list');
      return (raw ?? const [])
          .map((entry) => UsbDeviceInfo.fromMap(entry as Map))
          .toList();
    } on MissingPluginException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// The printer's own status byte, asked for with the TSPL query. Null when
  /// it does not answer, which is what an unplugged cable looks like.
  Future<int?> status({
    required int vendorId,
    required int productId,
  }) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>('status', {
        'vendorId': vendorId,
        'productId': productId,
      });
      return (raw?['status'] as num?)?.toInt();
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Hands the same bytes to RawBT, which talks to the printer itself. The
  /// answer says whether it took them; a missing RawBT is its own answer.
  Future<PrintOutcome> printThroughRawBt(Uint8List bytes) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'rawbt', {'bytes': bytes});
      if (raw == null) {
        return const PrintOutcome(error: 'مفيش رد من الموبايل.', code: 'no_reply');
      }
      final error = raw['error'] as String?;
      if (error != null) {
        return PrintOutcome(error: error, code: (raw['code'] as String?) ?? '');
      }
      return PrintOutcome(written: (raw['bytes'] as num?)?.toInt() ?? 0);
    } on MissingPluginException {
      return const PrintOutcome(
          error: 'الطابعة بتشتغل على الأندرويد بس.', code: 'no_plugin');
    } catch (error) {
      return PrintOutcome(error: '$error', code: 'threw');
    }
  }

  Future<PrintOutcome> print({
    required int vendorId,
    required int productId,
    required Uint8List bytes,
  }) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>('print', {
        'vendorId': vendorId,
        'productId': productId,
        'bytes': bytes,
      });
      if (raw == null) {
        return const PrintOutcome(error: 'مفيش رد من الموبايل.', code: 'no_reply');
      }
      final error = raw['error'] as String?;
      if (error != null) {
        return PrintOutcome(error: error, code: (raw['code'] as String?) ?? '');
      }
      return PrintOutcome(written: (raw['written'] as num?)?.toInt() ?? 0);
    } on MissingPluginException {
      return const PrintOutcome(
          error: 'الطابعة بتشتغل على الأندرويد بس.', code: 'no_plugin');
    } catch (error) {
      return PrintOutcome(error: '$error', code: 'threw');
    }
  }
}
