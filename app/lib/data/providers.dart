import 'ai/ai_invoice_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import 'revision.dart';

/// The opened sqlite database. Declared in store_io.dart, because the browser
/// build has no database at all and must not import the drift/native code.
final databaseProvider = Provider<Object>((ref) {
  throw StateError('databaseProvider must be overridden in main()');
});

final storeProvider = Provider<PharmacyStore>((ref) {
  throw StateError('storeProvider must be overridden in main()');
});

final saveSaleProvider = Provider<SaveSale>((ref) {
  return _BumpingSaveSale(
      store: ref.watch(storeProvider), books: ref.watch(booksRevisionProvider));
});

/// The shop's own worker, asked to read a supplier invoice. Nothing it
/// returns is written: the review screen decides what to save.
final aiInvoiceClientProvider = Provider<AiInvoiceClient>((ref) {
  return AiInvoiceClient();
});

final savePurchaseProvider = Provider<SavePurchase>((ref) {
  return SavePurchase(store: ref.watch(storeProvider));
});

final voidSaleProvider = Provider<VoidSale>((ref) {
  return _BumpingVoidSale(
      store: ref.watch(storeProvider), books: ref.watch(booksRevisionProvider));
});

final voidPurchaseProvider = Provider<VoidPurchase>((ref) {
  return VoidPurchase(store: ref.watch(storeProvider));
});

final returnSaleProvider = Provider<ReturnSale>((ref) {
  return _BumpingReturnSale(
      store: ref.watch(storeProvider), books: ref.watch(booksRevisionProvider));
});

final nameTicketCustomerProvider = Provider<NameTicketCustomer>((ref) {
  return NameTicketCustomer(store: ref.watch(storeProvider));
});

/// The shift the app is selling on. A real shift screen will set this; until
/// then the counter opens a shift at launch.
final shiftIdProvider = StateProvider<int>((ref) => 1);

/// The three writes that change what other screens show. They do exactly what
/// the plain use case does, and then bump the counter, so no screen has to
/// remember to tell the others.
class _BumpingSaveSale extends SaveSale {
  _BumpingSaveSale({required super.store, required this.books});
  final BooksRevision books;

  @override
  Future<SaveSaleResult> call(SaleRequest request) async {
    final result = await super.call(request);
    books.bump();
    return result;
  }
}

class _BumpingVoidSale extends VoidSale {
  _BumpingVoidSale({required super.store, required this.books});
  final BooksRevision books;

  @override
  Future<PosTicket> call(String ticketId) async {
    final ticket = await super.call(ticketId);
    books.bump();
    return ticket;
  }
}

class _BumpingReturnSale extends ReturnSale {
  _BumpingReturnSale({required super.store, required this.books});
  final BooksRevision books;

  @override
  Future<PosTicket> call(String ticketId, {List<int>? lineIndexes}) async {
    final ticket = await super.call(ticketId, lineIndexes: lineIndexes);
    books.bump();
    return ticket;
  }
}
