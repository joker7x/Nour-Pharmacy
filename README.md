# نور فارما — BS Pharmacy

**آخر نسخة: 0.9.101 (versionCode 4161)** · الكود: `c15c35e` · الـAPK:
[`nour-0.9.101-2161-arm64.apk`](https://github.com/joker7x/Nour-Pharmacy/releases/download/v0.9.101/nour-0.9.101-2161-arm64.apk)
(sha256 `8e653601d3ae68235336bdc346093a484db2294596cf8411eb9af09896aa0e7a`)

A Flutter app for the pharmacy counter: selling, supplier invoices, and reading
a supplier invoice from a photograph, a voice note or typed words. The source in
this repository is the source each release was built from; the tag `vX.Y.Z`
points at the commit that built that release.

```
packages/pharma_core/   pure Dart: money, models, use cases, SQLite (drift), stores
app/                    Flutter UI: counter, stock, supplier invoice, AI reading
cloud/                  Cloudflare Worker + D1: sync, catalogue, invoice reading
tools/                  build and measurement scripts
signing/                the release key (never regenerate it)
```

## Run it

```
cd app
flutter pub get
flutter run
```

The app seeds a demo shelf on an empty database, so it opens with something to
sell.

## What it does

- **Counter**: cash sales only, integer piasters, strips break a pack, a replayed
  sale is a no-op through the stock ledger.
- **Supplier invoice**: whole boxes only, expiry as MM-YY, totals that must tie.
- **AI invoice reading**: a photograph is read twice — the whole page for the
  numbers, the name column cut out and enlarged for the names — and each line is
  tied to the shop's own catalogue. A line that is not certain comes back as
  «اختار» with a shortlist; nothing is written until he confirms.
- **The shop's own dictionary**: the names the shop uses for its items
  (`aliases`), learned from his picks and generated once per item, consulted
  before any guessing.
- **Sync**: the app mirrors to its own Cloudflare Worker and D1 database.

## Data model

`packages/pharma_core` holds the tables and the `lines` JSON documents. Two
decisions worth knowing:

1. **Money is an integer of piasters**, rendered as `NUMERIC(12,2)` on the way to
   Postgres, so `0.10 x 1000` is exactly `100.00`.
2. **Stock is a ledger.** `stock_movements` is append-only with a unique key on
   `(ref_type, ref_id, item_id)`, and `items.stock_packs` is a cache of it. That
   is what makes a replayed sale a no-op instead of a double deduction.

## Palette

`app/lib/theme/tokens.dart` holds the palettes and one line,
`const Palette kPalette = corely;`, that decides which one the app draws.

## Releases

Every release is an APK built from the tagged commit, with its sha256 in the
release notes. `master` is the only branch.
