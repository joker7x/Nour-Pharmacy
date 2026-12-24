# Nour Pharmacy — نور فارما

The pharmacy counter app: a Flutter phone app for a real shop, built and used
daily behind a counter in Egypt. It sells, takes supplier invoices, prints
labels on a USB thermal printer, counts the shelf, and keeps its own local
database.

This repository is the complete source of release **0.9.20**, the build that
first printed labels correctly on the shop's XP-233B printer. The tag `v0.9.20`
is that build; it does not move.

```
packages/pharma_core/   pure Dart: money, models, use cases, SQLite (drift), stores
app/                    the Flutter app: every screen, the label renderer, tests
docs/                   notes on the label format and the printer
tools/                  build and proof scripts
```

## What it does

- **البيع** — a sale screen with packs and loose strips, discounts, returns,
  held carts, and a printed receipt.
- **فاتورة مشتريات** — supplier invoices by the whole box, with bonus, expiry
  and per-line discounts; supplier returns; an archive with filters.
- **الليبل** — labels printed straight from the phone over USB. The design is
  imported from a PharmaFly `.fld` file, drawn in the app at the printer's own
  resolution, and printed as a page of two stickers, which is the geometry the
  printer's media is set to.
- **جرد المخزون** — a shelf count that never writes a correction against a
  balance that moved under it.
- **الأصناف اللي بتتحرك** — what actually sold, ranked from the shop's own
  tickets.
- Reports, shifts, shortages, expiry, dead stock, customers, suppliers.

Arabic-first, RTL, cash only: no credit, no accounts receivable, no statements.

## Build it

```
cd app
flutter pub get
flutter build apk --release --split-per-abi --target-platform android-arm64
```

Requires Flutter 3.x and an Android SDK. The release build signs with a keystore
only if `signing/keystore.properties` exists; without it, the build still
compiles and produces an unsigned (debug-signed) APK.

### Two data files are not in this repository

`app/pubspec.yaml` lists two assets that belong to the shop and are deliberately
excluded here:

| asset | what it is |
| --- | --- |
| `assets/pharmafly-history-v2.tsv.gz` | the shop's imported PharmaFly history: 49,250 tickets, 1,718 supplier invoices, 584 suppliers |
| `assets/pharmacy-base.sqlite.gz` | a database snapshot used by the migration tooling |

Also excluded: `packages/pharma_core/test/fixtures/from-053.sqlite`, a database
fixture used by one upgrade test.

To build from a clean checkout, either supply those files yourself, or drop the
two `assets/` lines from `app/pubspec.yaml` — everything else builds and runs
without them; the app simply starts with an empty shelf instead of the shop's
history. Nothing else in the tree depends on them.

No keystore, no signing properties, no tokens and no customer data are in this
repository.

## Tests

```
cd app && flutter test
cd packages/pharma_core && dart test
```

The suite covers the money maths, the sale and invoice flows, the stock ledger,
the label job byte for byte, the count's balance checks, and screenshot goldens
at 392 × 850 with the real fonts.

## Notes

- `docs/printer-usb.md` — what the USB printer does and does not answer.
- Label format: `app/lib/data/label_design.dart` reads and writes the PharmaFly
  `.fld` format, including the page geometry that decides where the second
  sticker sits.
