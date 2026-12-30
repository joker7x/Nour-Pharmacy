/// Domain core for the pharmacy app: money, units, pricing, stock and sync.
///
/// Everything the UI needs to compute is here and has no Flutter dependency,
/// so the whole money path is testable on its own.
library;

export 'src/ai/invoice_draft.dart';
export 'src/drug_list.dart';
export 'src/expiry.dart';
export 'src/ids.dart';
export 'src/importer/tsv_stream.dart';
export 'src/importer/pharmafly_import.dart';
export 'src/models/customer.dart';
export 'src/models/expense.dart';
export 'src/models/import_totals.dart';
export 'src/models/item.dart';
export 'src/models/purchase.dart';
export 'src/models/shortage_note.dart';
export 'src/models/sale.dart';
export 'src/models/shift.dart';
export 'src/models/stock.dart';
export 'src/models/sync.dart';
export 'src/money.dart';
export 'src/smart_merge.dart';
export 'src/pricing.dart';
export 'src/store/invoice_summary.dart';
export 'src/store/memory_store.dart';
export 'src/store/pharmacy_store.dart';
export 'src/units.dart';
export 'src/usecases/save_purchase.dart';
export 'src/usecases/day_close.dart';
export 'src/usecases/drawer_totals.dart';
export 'src/store/backup_verdict.dart';
export 'src/usecases/shift_opening.dart';
export 'src/usecases/shift_window.dart';
export 'src/usecases/quote.dart';
export 'src/usecases/save_sale.dart';
export 'src/usecases/void_document.dart';

