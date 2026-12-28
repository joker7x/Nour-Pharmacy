import 'dart:typed_data';

import 'package:pharma_core/pharma_core.dart';

import 'label_png.dart';
import 'print_log.dart';
import 'label_render.dart';
import 'label_template.dart';
import 'label_tspl.dart';
import 'printer_usb.dart';

/// What came of one tap on طباعة: either the bytes that went down the cable, or
/// one short Arabic sentence saying why nothing did.
class LabelPrintResult {
  const LabelPrintResult.sent(this.written, this.device, this.bytes,
      {this.note})
      : message = null;
  const LabelPrintResult.failed(this.message)
      : note = null,
        written = 0,
        device = '',
        bytes = 0;

  final String? message;

  /// Said only when the bytes took a different road than the app's own USB
  /// claim, so he is never left wondering which one printed.
  final String? note;
  final int written;
  final String device;
  final int bytes;

  bool get ok => message == null;
}

/// Pages a batch of copies becomes. Two stickers a page in the two-up modes,
/// one in the single mode; the last page of an odd batch carries one sticker
/// and leaves its second cell empty instead of printing a blank label. The
/// stickers that come out are always exactly `copies`.
({int full, int tail}) labelPageSplit(int copies, {required bool twoUp}) {
  final count = copies < 1 ? 1 : copies;
  if (!twoUp) return (full: count, tail: 0);
  return (full: count ~/ 2, tail: count.isOdd ? 1 : 0);
}

/// The page height he settled on for his roll, by wire name so an obfuscated
/// build reads back what the previous one wrote. Absent or unrecognised means
/// one sticker a page: a page exactly one label tall leaves the printer no
/// blank to skip over, which is the fault he reported on the two-up page.
Future<String> pageModeOf(PharmacyStore store) async {
  final raw = (await store.appSettings())[kLabelPageKey];
  return raw == 'sticker' || raw == 'page25' || raw == 'page28'
      ? raw!
      : 'sticker';
}

/// Stored name of the page-height setting.
const String kLabelPageKey = 'label.page';

/// Prints a label on the USB printer, with no dialog and no choice of device.
///
/// The device he printed on last time is remembered and used again whenever it
/// is attached; the only thing that ever stops a print is no printer at all,
/// two of them at once, or the printer answering with paper or a lid.
class LabelPrinter {
  const LabelPrinter({this.usb = const UsbPrinter()});

  final UsbPrinter usb;

  static const String _remembered = 'printer.device';

  Future<List<UsbDeviceInfo>> attached() async =>
      (await usb.devices()).where((device) => device.canPrint).toList();

  Future<LabelPrintResult> print({
    required PharmacyStore store,
    required Item item,
    required int copies,
    required String pharmacy,
    LabelTemplate? template,
    /// A device the caller already resolved, so a batch of stickers opens the
    /// cable once instead of once a line.
    UsbDeviceInfo? on,
    /// False for every sticker after the first in a batch: the printer is
    /// already calibrated, and calibrating again feeds paper for nothing.
    bool calibrate = true,
    /// True only when he has chosen a sticker with no bar on it, for an item
    /// that has nothing to carry in one. The bar is then left off the sticker
    /// instead of the print being refused.
    bool allowNoBar = false,
  }) async {
    var device = on;
    if (device == null) {
      final devices = await attached();
      if (devices.isEmpty) {
        return const LabelPrintResult.failed(
            'الطابعة مش متوصلة. اتأكد إن كابل USB راكب في الموبايل والطابعة مولعة، وبعدين جرّب تاني.');
      }
      final settings = await store.appSettings();
      final wanted = settings[_remembered];
      final remembered =
          devices.where((candidate) => candidate.key == wanted).toList();
      if (remembered.isEmpty && devices.length > 1) {
        return const LabelPrintResult.failed(
            'فيه أكتر من طابعة متوصلة. سيب واحدة بس على الكابل وجرّب تاني.');
      }
      device = remembered.isNotEmpty ? remembered.first : devices.first;
    }
    final settings = await store.appSettings();

    var chosen = (template ?? templateFor(settings)).copyWith(copies: copies);
    if (allowNoBar) {
      // No bar, and nothing pretending to be one: the field comes off the
      // sticker rather than printing an empty band.
      final kept = chosen.fields
          .where((f) => f.kind != LabelFieldKind.barcode)
          .toList();
      if (kept.length != chosen.fields.length) {
        chosen = chosen.copyWith(fields: kept);
      }
    }
    // His own name, from the label's setting if he set one, otherwise the shop
    // name the receipt prints. If neither is set the sticker carries no name:
    // it never falls back to a sample.
    final values = labelValuesFor(item, settings, pharmacy: pharmacy);
    // The whole sticker is drawn here, bars included, and the printer is sent
    // nothing but the picture: the same model as the label software he was
    // shown, where the browser rasterized the sticker and the driver printed
    // the image. Nothing printer-side draws a bar.
    // The bar the sticker carries is the one he told it to carry: the box's
    // own barcode when it has one, not the app's internal code.
    final bar = chosen.fields
        .where((field) => field.kind == LabelFieldKind.barcode && field.visible)
        .firstOrNull;
    final probe = await renderLabel(chosen, values);
    // The bar carries what it can fit on the paper: the composite payload
    // gives up its expiry, then the box barcode, before it gives up the bar.
    final choice = bar == null
        ? BarChoice(item.itemCode)
        : chosen.design != null
            // An imported design already decided what the bar carries and how
            // wide it is drawn; re-fitting it here would refuse a bar the
            // design itself has room for.
            ? BarChoice(values.barcode.trim().isEmpty
                ? values.code.trim()
                : values.barcode.trim())
            : values.barChoice(bar, room: probe.barcodeWidth);
    // An item with no barcode and no numeric code of its own has nothing to
    // put in a bar: printing a bar out of letters makes a sticker that looks
    // printed and scans as nothing, which is worse than saying so.
    final numeric = RegExp(r'^[0-9]+$').hasMatch(values.code.trim());
    if (!allowNoBar && values.barcode.trim().isEmpty && !numeric) {
      const message = 'الصنف ده مفيهوش باركود ولا كود أرقام. '
          'حطله باركود أو كود من شاشة الصنف، وبعدين اطبع الليبل.';
      await PrintLog(store).add(PrintEntry(
          at: DateTime.now(),
          device: device.name,
          kind: 'label',
          ok: false,
          message: message));
      return const LabelPrintResult.failed(message);
    }
    if (!allowNoBar && choice.value.isEmpty) {
      const message = 'الصنف ده مفيهوش كود يتطبع. صحّح كود الصنف أو باركوده الأول، '
          'وبعدين اطبع الليبل.';
      await PrintLog(store).add(PrintEntry(
          at: DateTime.now(),
          device: device.name,
          kind: 'label',
          ok: false,
          message: message));
      return const LabelPrintResult.failed(message);
    }

    // One sticker, at its own size, sent once with the copies on the printer's
    // own PRINT line: a gap roll indexes sticker by sticker, so the printer
    // feeds to the next gap itself and ten copies come out as ten consecutive
    // stickers. Composing a page here is what made the print walk down the
    // roll and leave a blank where a sticker should be.
    final sticker = await renderLabel(chosen, values, drawBars: true);
    // A design with a bar in it that came out with no bar at all: the code
    // does not fit the space the design leaves at two dots a module, and a
    // bar drawn thinner than that would not scan. Say so instead of handing
    // him a sticker that looks printed and reads as nothing.
    if (chosen.design != null &&
        chosen.design!.hasBarcode &&
        !sticker.hasBarcode) {
      const message = 'الكود ده مش داخل في القالب عند 2 نقطة للموديول. '
          'القالب بيحجز مسافة للسعر والصلاحية على الجنبين، '
          'والبار محتاج مساحة أوسع.';
      await PrintLog(store).add(PrintEntry(
          at: DateTime.now(),
          device: device.name,
          kind: 'label',
          ok: false,
          message: message));
      return const LabelPrintResult.failed(message);
    }
    final count = copies < 1 ? 1 : copies;
    // His paper is a page, not a sticker: 41 x 28 mm carrying two 38 x 12.5 mm
    // labels, which is what his old software printed and what the printer's
    // media is set to. Ten stickers are five pages; an odd one leaves the last
    // cell empty on the last page, exactly as PharmaFly leaves it.
    //
    // The single sticker stays for the blind-feed switch: if his paper ever
    // turns out to be a plain 14 mm pitch with no page, that is the job that
    // fits it.
    final design = chosen.design;
    var job = Uint8List(0);
    final int pages;
    if (design != null && !chosen.blindFeed) {
      // How tall the page the printer indexes is: his paper decides, not the
      // app. A page height that is not the roll's own is exactly what makes a
      // printer print one sticker and skip the next, so it is a setting he can
      // settle on his roll without waiting for a new build:
      //   12.5 mm  one sticker a page
      //   25 mm    two stickers a page
      //   28 mm    two stickers a page, the height of his own design file
      final mode = await pageModeOf(store);
      final twoUp = mode != 'sticker';
      final heightMm = mode == 'sticker'
          ? chosen.heightMm
          : mode == 'page25'
              ? 25.0
              : design.pageHeightCm * 10;
      final split = labelPageSplit(count, twoUp: twoUp);
      final buffer = BytesBuilder(copy: false);
      if (split.full > 0) {
        buffer.add(labelPageJob(
          sticker: sticker,
          template: chosen,
          pages: split.full,
          pageWidthMm: design.pageWidthCm * 10,
          pageHeightMm: heightMm,
          cellDots: (chosen.heightMm * 8).round(),
          leftDots: (design.leftMarginCm * 80).round(),
          cells: 2,
        ));
      }
      if (split.tail > 0) {
        buffer.add(labelPageJob(
          sticker: sticker,
          template: chosen,
          pages: split.tail,
          pageWidthMm: design.pageWidthCm * 10,
          pageHeightMm: heightMm,
          cellDots: (chosen.heightMm * 8).round(),
          leftDots: (design.leftMarginCm * 80).round(),
          cells: 1,
        ));
      }
      pages = split.full + split.tail;
      job = buffer.toBytes();
    } else {
      pages = 0;
      job = labelJob(
        label: sticker,
        code: choice.value,
        template: chosen,
        allowEan: choice.allowEan,
        barsInBitmap: true,
        copies: count,
      );
    }
    // Calibrate first: the printer measures the gap on his roll itself, and
    // from then on it indexes by that measurement. The job carries no GAP line
    // of its own, because a gap the app declares is a guess about paper it
    // cannot see — and a guess out by a millimetre is exactly what makes the
    // printer print one sticker and skip the next.
    if (calibrate) await _deliver(device, calibrateJob());
    final last = await _deliver(device, job);
    final bytes = job.length;
    await PrintLog(store).add(PrintEntry(
        at: DateTime.now(),
        device: device.name,
        kind: 'label',
        ok: last.ok,
        message: last.ok
            ? (pages > 0
                ? '$count ليبل في $pages صفحة'
                : '$count ليبل في مهمة واحدة')
            : (last.message ?? '')));
    if (last.ok) {
      await store.setAppSetting(_remembered, device.key);
      return LabelPrintResult.sent(bytes, last.device, bytes);
    }
    return last;
  }

  /// The app's own USB claim first; when Android will not give up the device,
  /// the identical bytes go to RawBT with a line saying so.
  Future<LabelPrintResult> _deliver(UsbDeviceInfo device, Uint8List job) async {
    final outcome = await usb.print(
      vendorId: device.vendorId,
      productId: device.productId,
      bytes: job,
    );
    if (outcome.ok) {
      return LabelPrintResult.sent(
          outcome.written, 'USB مباشر — ${device.name}', job.length);
    }
    const deviceLevel = {
      'no_endpoint',
      'claim_failed',
      'open_failed',
      'permission_denied',
      'no_plugin',
    };
    if (deviceLevel.contains(outcome.code)) {
      // No silent handover to another app. RawBT has its own rotation and its
      // own idea of the paper, and a label that comes out sideways from a road
      // we did not take is worse than a label that did not print at all.
      return LabelPrintResult.failed(
          '${outcome.error ?? 'أندرويد مش ساب التطبيق يمسك الطابعة.'} '
          'افصل الكابل وركّبه تاني وجرّب — الليبل مش هيتبعت لأي تطبيق تاني.');
    }
    final status = await usb.status(
      vendorId: device.vendorId,
      productId: device.productId,
    );
    return LabelPrintResult.failed(printerStatusMessage(status) ??
        outcome.error ??
        'الطابعة ماردتش. اتأكد إن الكابل بيوصّل بيانات مش شحن بس.');
  }

  /// The label he printed himself at the pharmacy: the shop, the box that is
  /// not stock, and a one-pound item. One tap, no dialog.
  Future<LabelPrintResult> printTestLabel({
    required PharmacyStore store,
    required String pharmacy,
    LabelTemplate? template,
  }) async {
    final devices = await attached();
    if (devices.isEmpty) {
      return const LabelPrintResult.failed(
          'الطابعة مش متوصلة. اتأكد إن كابل USB راكب في الموبايل والطابعة مولعة، وبعدين جرّب تاني.');
    }
    final settings = await store.appSettings();
    final wanted = settings[_remembered];
    final remembered = devices.where((device) => device.key == wanted).toList();
    if (remembered.isEmpty && devices.length > 1) {
      return const LabelPrintResult.failed(
          'فيه أكتر من طابعة متوصلة. سيب واحدة بس على الكابل وجرّب تاني.');
    }
    final device = remembered.isNotEmpty ? remembered.first : devices.first;
    final chosen = template ?? templateFor(settings);
    final label = await renderLabel(
      chosen,
      LabelValues(
        pharmacy: pharmacy,
        itemName: 'مبيعات غير مكودة',
        price: '1.00 جم',
        code: 'I1',
      ),
    );
    final job = labelJob(label: label, code: 'I1', template: chosen);
    final result = await _deliver(device, job);
    if (result.ok) await store.setAppSetting(_remembered, device.key);
    return result;
  }

  /// The label as he designed it, or the one the app ships with.
  static LabelTemplate templateFor(Map<String, String> settings) {
    final saved = LabelTemplate.decodeAll(settings['label.templates'] ?? '');
    final wanted = settings['label.default'] ?? '';
    final chosen = saved.where((t) => t.name == wanted);
    // His imported design wins over the app's own layout whenever the saved
    // default does not name one of his templates: a sticker printed with the
    // shipped 38 x 25 geometry on a 12.5 mm roll is the wrong label, and the
    // design he imported is the one he asked for.
    final designed = saved.where((t) => t.design != null);
    final base = chosen.isNotEmpty
        ? chosen.first
        : designed.isNotEmpty
            ? designed.first
            : (saved.isNotEmpty ? saved.first : LabelTemplate.shipped);
    return base.copyWith(
        rotation: int.tryParse(settings['printer.rotation'] ?? '') ?? base.rotation);
  }

  /// His own words for the box, with the count in front of it.
  static String _labelName(Item item) => item.name;

  static String _expiry(String iso) {
    final parts = iso.split('-');
    if (parts.length >= 2) return '${parts[1]}/${parts[0]}';
    return iso;
  }
}

/// The byte a TSPL printer answers with, read into something he can act on.
String? printerStatusMessage(int? status) {
  if (status == null) return null;
  if (status & 0x01 != 0) return 'غطا الطابعة مفتوح. اقفل الغطا وجرّب تاني.';
  if (status & 0x04 != 0) return 'الورق خلص. حط رول ليبل جديد وجرّب تاني.';
  if (status & 0x02 != 0) return 'الورق متعلق جوه الطابعة. افتح الغطا وشده.';
  return null;
}

/// One label as a PNG, for looking at what the printer will print.
Future<Uint8List> labelPreviewPng({
  required String pharmacy,
  required String name,
  required String price,
  String expiry = '',
}) async =>
    dotsToPng(await labelDots(
      pharmacy: pharmacy,
      name: name,
      price: price,
      expiry: expiry,
    ));

/// What a sticker says, from his own settings and his own item.
///
/// The name on the sticker is his shop's name: the label's own setting when he
/// set one, otherwise the same name the receipt prints. When neither is set
/// the sticker carries no name at all. It used to fall back to a sample
/// pharmacy that belongs to nobody, and that sample printed on every sticker.
/// The sample names the app used to write into his settings. A shop that
/// saved the label screen before this was fixed has one of these stored, and
/// it would keep printing; they are read as "no name".
const List<String> kSampleLabelNames = [
  'صيدلية الزين الحديثة',
  'صيدلية الزين الجديدة',
];

/// [pharmacy] is the name the screen is showing right now. The preview draws
/// it, so the paper has to draw it too: a name typed and not yet saved used to
/// appear in the preview and vanish on the sticker, which is the same label
/// disagreeing with itself.
LabelValues labelValuesFor(Item item, Map<String, String> settings,
    {String? pharmacy}) {
  final typed = (pharmacy ?? '').trim();
  final stored = (settings['label.pharmacy'] ?? '').trim();
  final labelShop = kSampleLabelNames.contains(stored) ? '' : stored;
  final shopName = (settings['shop_name'] ?? '').trim();
  final chosen =
      typed.isNotEmpty ? typed : (labelShop.isNotEmpty ? labelShop : shopName);
  return LabelValues(
    pharmacy: kSampleLabelNames.contains(chosen) ? '' : chosen,
    itemName: LabelPrinter._labelName(item),
    price: '${item.salesPrice.grouped} جم',
    code: item.itemCode,
    barcode: item.barcodes.isEmpty ? '' : item.barcodes.first,
    expiry: LabelPrinter._expiry(item.expiryDate),
  );
}
