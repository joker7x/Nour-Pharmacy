# الطابعة على USB — where this stands

Parked on 20 December 2026: he took the printer home, so nothing here has been
on a real XP-233B yet. The code is written, compiling and tested as far as a
box without a printer allows. Resume from this file, not from scratch.

## The decision

Printing goes straight down the phone's USB socket from inside the app: Android
USB host, `UsbManager`, permission, claim the interface, bulk transfer. No
Android print dialog, no Wi-Fi discovery, no picker — he asked for automatic
(«خليه يطبع ويختار الطابعه بشكل تلقائي», «عن طريق usb»).

His own finding: the screen he photographed is Android's own print framework,
which only lists network printers, so a USB-attached XP-233B can never appear
there. The OTG cable is confirmed good, and the label itself renders correctly.

## What is done

- `android/app/src/main/kotlin/com/corely/pharmacy_app/UsbPrinter.kt` — the
  channel `nour.pharmacy/usb`:
  - `list` — every USB device with its interfaces and bulk-OUT endpoint.
  - `print` — opens the device, claims the interface, one bulk transfer of the
    whole job; asks Android for permission the first time and remembers it.
  - `status` — writes the TSPL status query `ESC ! ?` (0x1B 0x21 0x3F) and
    reads the printer's answer byte from the bulk-IN endpoint.
  - Every failure answers with a code and an Arabic sentence; nothing throws
    past this class.
- `lib/data/printer_usb.dart` — the Dart side: `devices()`, `print()`,
  `status()`, `UsbDeviceInfo.key` = `vendorId:productId`.
- `lib/data/label_bitmap.dart` — the label as 1-bit dots, drawn with the same
  Arabic font and layout as the on-screen label. 304 × 200 dots, 38 bytes a
  row, highest bit leftmost, a set bit is ink.
- `lib/data/label_tspl.dart` — the TSPL job (see below) and the barcode width
  arithmetic.
- `lib/data/label_printer.dart` — the automatic path: no device → one Arabic
  line about the cable; two devices and none remembered → one Arabic line;
  otherwise print on the remembered device (or the only one) and remember it.
  On failure it asks `status` and turns paper/cover into his words.
- `lib/data/label_png.dart` — the label as a PNG, for looking at it without a
  printer.
- `lib/features/more/printer_screen.dart` — still the diagnostic page: what the
  socket sees, and one test label through the same automatic path.
- `lib/features/more/barcode_screen.dart` — the label button now prints over
  USB; the Android dialog is offered only as a fallback action when no printer
  is attached.
- Tests: `test/label_job_test.dart` proves the size, the bitmap length, the
  command bytes and the copy count, and writes `/downloads/proof/label-38x25.png`.

## The label, exactly

38 × 25 mm at 203 dpi = 8 dots a millimetre = **304 × 200 dots**, 38 bytes a
row, 7600 bytes of bitmap.

```
SIZE 38 mm, 25 mm
GAP 2 mm, 0 mm
DIRECTION 0
CLS
BITMAP 0,0,38,200,0,<7600 bytes of packed dots>
BARCODE 95,72,"128",46,1,0,2,2,"I1"
PRINT 1,1
```

- The words travel as the bitmap because the printer's own font has no Arabic.
- The bar is the printer's own `BARCODE 128` because a scanner reads a bar the
  printer drew far more reliably than one the phone drew. The band it sits in
  (y 72–118) is left blank in the bitmap.
- `BARCODE x,y,"128",height,readable,rotation,narrow,wide,"data"`; x is centred
  with `barcodeModules(code) * narrow`: Code 128 is `11 * (data + 2) + 13`
  modules, digits pair up (code set C). `I1` → 57 modules → 114 dots → x 95.
- `PRINT copies,1`.
- The bitmap bytes on the wire are the **complement** of the rows held in
  memory: TSPL prints a 0 bit. `tsplBits` does that in one place and
  `test/label_job_test.dart` checks every byte of it.
- The write is chunked at 4 KB with the count of bytes that actually left, so a
  half-sent label is reported as `write_partial`, not as success.
- His test label: صيدلية النور / مبيعات غير مكودة / barcode I1 / 1.00 جم.

## What is not proven — do these first on the real printer

1. **Nothing has printed.** No APK with this in it has been built or run.
2. **Orientation.** Now `DIRECTION 0`: the buffer prints the way it is drawn.
   `DIRECTION 1` turns the label a half turn, so an upside-down label means
   switching that one number back.
3. **Ink polarity — settled from the manual, not from the printer.** In TSPL a
   **0 bit prints and a 1 bit leaves the paper white** (TSC TSPL/TSPL2
   programming manual, BITMAP example: rows of `00` are the solid black bar).
   The rows kept in `label_bitmap.dart` use the opposite convention so they can
   be drawn and looked at, and `labelJob` complements every byte on the way out
   (`tsplBits`). Getting this wrong prints a solid black box, which is what the
   0.7.2 build sent to him would have done.
4. **Status bits** (`printerStatusMessage`): 0x01 lid, 0x04 out of paper, 0x02
   jam. Xprinter's mapping may differ; print the raw byte once and correct it.
5. **Vendor/product of his XP-233B** is whatever `list` reports — nothing is
   hardcoded, so it does not matter until the status mapping is checked.

## Next session, in order

1. Build the APK, tap اطبع ليبل تجربة on the printer screen with the printer
   attached: does the device appear, does the label come out, is it the right
   way up and not inverted?
2. Correct DIRECTION / polarity if needed, then check the status byte by
   printing with the lid open and with no paper.
3. Only then touch the label screen path (it is already wired) and the receipt.
