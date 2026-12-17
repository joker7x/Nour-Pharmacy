# تطبيق الصيدلية — pharmacy-app

A Flutter rewrite of Corely Desktop for the pharmacy counter, built on the same
data model. This repository holds the sale and supplier-invoice flows end to
end, on a local database, with the cloud outbox in place but not yet draining
anywhere.

```
packages/pharma_core/   pure Dart: money, models, use cases, SQLite (drift), stores
app/                    Flutter UI: home, sale, supplier invoice
```

## Run it

```
cd app
flutter pub get
flutter run
```

The app seeds a demo shelf on an empty database, so it opens with something to
sell. It never connects to Neon.

## What is verified

`packages/pharma_core` — 33 tests, analyzer clean:

- money is integer piasters; `0.10 x 1000` is exactly `100.00`
- strip price rounds to the piaster, a whole pack never drifts
- the mockup sale: `175.00 + 24.00 + 46.00 = 245.00`, less `2.40`, `242.60`
- the mockup supplier invoice: `620.00 + 330.60 + 408.00 + 255.00 = 1,613.60`,
  72 boxes, `2,282.00` public, `113.60` over the `1,500.00` minimum
- a sale bigger than the shelf is refused and changes nothing
- selling 3 loose strips breaks a pack: 12 packs becomes 11 packs + 7 strips
- the same ticket submitted twice leaves one ticket, one stock ledger and
  unchanged stock — against real SQLite, and again after closing and reopening
  the file
- the same supplier invoice submitted twice receives stock once

`app` — 2 tests: the home screen renders, and the sale controller prices the
cart to `242.60` and saves it once.

## Data model

Tables, column names and the `lines` JSON documents mirror the cloud schema the
desktop app writes (`db/cloud/schema.sql` in the DesktopCarly repo), so rows are
readable by both apps:

`items`, `vendors`, `shifts`, `pos_tickets`, `purchase_invoices`,
`cash_movements`, plus two local-only tables: `stock_movements` (append-only
ledger) and `sync_outbox`.

Two deliberate differences from the desktop build:

1. **Money is an integer of piasters** in the app and in SQLite, rendered as
   `NUMERIC(12,2)` on the way to Postgres. The desktop stores floats, which is
   where its rounding errors come from.
2. **Stock is a ledger.** `items.stock_packs` is a cache of
   `stock_movements`, and the ledger has a unique key on
   `(ref_type, ref_id, item_id)`. That is what makes a replayed sale a no-op
   instead of a double deduction.

## Not built yet

- the outbox does not drain: there is no transport to Neon in this repo, by
  design, because nothing may write to production data
- day close / shift report
- label printing over ESC/POS to the XP-233B
- pull sync and conflict resolution (`rev` is stored, the merge is not written)
- the Arabic UI font: IBM Plex Sans Arabic is referenced by name and falls back
  to the system face until the TTFs are added under `app/assets/fonts`

## Palette

`app/lib/theme/tokens.dart` holds six complete palettes and one line,
`const Palette kPalette = corely;`, that decides which one the app draws. The
palette the pharmacist picks is a one-line change.
