import '../../data/error_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';

class SaleState {
  const SaleState({
    this.lines = const [],
    this.paymentMethod = 'cash',
    this.saving = false,
    this.error,
    this.lastTicket,
    this.customerName,
    this.customerPhone,
    this.editingNumber,
    this.invoiceDiscount = Money.zero,
  });

  final List<SaleLineDraft> lines;
  final String paymentMethod;
  final bool saving;
  final String? error;

  /// Set once a save succeeds, so the screen can confirm and start a new cart.
  final PosTicket? lastTicket;

  /// The customer this sale is for, when he named one. Null on a walk-in.
  final String? customerName;
  final String? customerPhone;

  /// The number of the ticket being corrected, when this cart came from a
  /// saved one. Null on a new sale.
  final String? editingNumber;

  /// A round amount off the whole invoice, as he says it at the counter.
  /// Zero unless he typed one.
  final Money invoiceDiscount;

  SaleQuote get quote => SaleQuote.of(lines);

  /// Everything taken off this invoice: the line discounts plus the one he
  /// said out loud.
  Money get discountTotal => quote.discount + invoiceDiscount;

  /// What the customer actually pays. Never below zero.
  Money get grandTotal {
    final left = quote.grandTotal - invoiceDiscount;
    return left.piasters < 0 ? Money.zero : left;
  }
  bool get isEmpty => lines.isEmpty;

  SaleState copyWith({
    List<SaleLineDraft>? lines,
    String? paymentMethod,
    bool? saving,
    String? error,
    PosTicket? lastTicket,
    String? customerName,
    String? customerPhone,
    String? editingNumber,
    Money? invoiceDiscount,
    bool clearError = false,
    bool clearTicket = false,
    bool clearCustomer = false,
  }) {
    return SaleState(
      lines: lines ?? this.lines,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
      lastTicket: clearTicket ? null : (lastTicket ?? this.lastTicket),
      customerName:
          clearCustomer ? null : (customerName ?? this.customerName),
      customerPhone:
          clearCustomer ? null : (customerPhone ?? this.customerPhone),
      editingNumber: editingNumber ?? this.editingNumber,
      invoiceDiscount: invoiceDiscount ?? this.invoiceDiscount,
    );
  }
}

class SaleController extends Notifier<SaleState> {
  final IdGenerator _ids = UlidGenerator();

  /// One id per cart. Retrying a failed save reuses it, so the ticket can
  /// never land twice.
  String? _ticketId;
  bool _replacing = false;

  /// The number of the ticket being corrected, so the screen can say so.

  @override
  SaleState build() => const SaleState();

  String get ticketId => _ticketId ??= _ids.next();

  /// Sets the amount off the whole invoice. Zero clears it.
  void setInvoiceDiscount(Money amount) {
    state = state.copyWith(invoiceDiscount: amount);
  }

  /// Opens a saved ticket in the cart: its lines come back, the number stays,
  /// and saving writes over that ticket instead of making a second one.
  Future<void> edit(PosTicket ticket) async {
    final store = ref.read(storeProvider);
    final lines = <SaleLineDraft>[];
    for (final line in ticket.lines) {
      final item = await store.itemById(line.itemId);
      if (item == null) continue;
      lines.add(SaleLineDraft(
        item: item,
        packs: line.packs,
        units: line.units,
        discountBasisPoints: line.discountBasisPoints,
      ));
    }
    _ticketId = ticket.id;
    _replacing = true;
    state = SaleState(
      editingNumber: ticket.ticketNumber,
      lines: lines,
      paymentMethod: ticket.paymentMethod,
      customerName: ticket.customerName,
      customerPhone: ticket.customerPhone,
    );
  }

  /// What one line of this item is counted in when it is first added: a strip
  /// for an item that splits, a whole box for one that does not. No sheet, no
  /// question before the line exists.
  SaleUnit defaultUnit(Item item) =>
      item.isDivisible ? SaleUnit.strip : SaleUnit.pack;

  SaleUnit unitOf(SaleLineDraft line) =>
      line.units > 0 ? SaleUnit.strip : SaleUnit.pack;

  int quantityOf(SaleLineDraft line) =>
      line.units > 0 ? line.units : line.packs;

  /// One tap on the scanner, or one tap on a search result: the line is there
  /// at one of its default unit, and scanning it again counts one more.
  void scan(Item item) {
    final unit = defaultUnit(item);
    final index = state.lines.indexWhere((line) => line.item.id == item.id);
    if (index < 0) {
      addItem(item,
          packs: unit == SaleUnit.pack ? 1 : 0,
          units: unit == SaleUnit.strip ? 1 : 0);
      return;
    }
    final current = state.lines[index];
    addItem(item,
        packs: unitOf(current) == SaleUnit.pack ? 1 : 0,
        units: unitOf(current) == SaleUnit.strip ? 1 : 0);
  }

  /// Switches the whole line to the other unit, keeping the number he counted:
  /// five strips become five boxes, and the price and the stock follow the
  /// unit.
  void setUnit(int index, SaleUnit unit) {
    if (index < 0 || index >= state.lines.length) return;
    final current = state.lines[index];
    final quantity = quantityOf(current);
    final lines = [...state.lines];
    lines[index] = _normalised(
      current.item,
      packs: unit == SaleUnit.pack ? quantity : 0,
      units: unit == SaleUnit.strip ? quantity : 0,
      discountBasisPoints: current.discountBasisPoints,
    );
    state = state.copyWith(lines: lines, clearError: true);
  }

  /// Counts strips as whole boxes once there are enough of them.
  ///
  /// A box is charged at the box price, so a box's worth of strips has to read
  /// as a box on the line too: two strips of a two-per-box item are one box at
  /// 24.00, never two strips at the rounded strip price. Only the strips left
  /// over inside a box stay strips.
  SaleLineDraft _normalised(
    Item item, {
    required int packs,
    required int units,
    required int discountBasisPoints,
  }) {
    final per = item.parts < 1 ? 1 : item.parts;
    if (units < per) {
      return SaleLineDraft(
        item: item,
        packs: packs,
        units: units,
        discountBasisPoints: discountBasisPoints,
      );
    }
    final total = packs * per + units;
    return SaleLineDraft(
      item: item,
      packs: total ~/ per,
      units: total % per,
      discountBasisPoints: discountBasisPoints,
    );
  }

  /// Sets the count of the unit the line is on; zero takes the line off.
  void setQuantity(int index, int quantity) {
    if (index < 0 || index >= state.lines.length) return;
    final current = state.lines[index];
    final unit = unitOf(current);
    if (quantity <= 0) {
      removeAt(index);
      return;
    }
    final lines = [...state.lines];
    lines[index] = _normalised(
      current.item,
      packs: unit == SaleUnit.pack ? quantity : 0,
      units: unit == SaleUnit.strip ? quantity : 0,
      discountBasisPoints: current.discountBasisPoints,
    );
    state = state.copyWith(lines: lines, clearError: true);
  }

  /// Puts a whole list of lines back, for an undo.
  void setLines(List<SaleLineDraft> lines) =>
      state = state.copyWith(lines: [...lines], clearError: true);

  void bump(int index, int delta) {
    if (index < 0 || index >= state.lines.length) return;
    setQuantity(index, quantityOf(state.lines[index]) + delta);
  }

  void addItem(Item item, {int packs = 1, int units = 0}) {
    final lines = [...state.lines];
    final index = lines.indexWhere((line) => line.item.id == item.id);
    if (index >= 0 && units == 0 && lines[index].units == 0) {
      final current = lines[index];
      lines[index] = SaleLineDraft(
        item: current.item,
        packs: current.packs + packs,
        units: current.units,
        discountBasisPoints: current.discountBasisPoints,
      );
    } else if (index >= 0) {
      final current = lines[index];
      lines[index] = _normalised(
        current.item,
        packs: current.packs,
        units: current.units + units,
        discountBasisPoints: current.discountBasisPoints,
      );
    } else {
      lines.add(_normalised(item,
          packs: packs, units: units, discountBasisPoints: 0));
    }
    state = state.copyWith(lines: lines, clearError: true);
  }

  void setPacks(int index, int packs) {
    final lines = [...state.lines];
    if (index < 0 || index >= lines.length) return;
    final current = lines[index];
    if (packs <= 0 && current.units == 0) {
      lines.removeAt(index);
    } else {
      lines[index] = SaleLineDraft(
        item: current.item,
        packs: packs < 0 ? 0 : packs,
        units: current.units,
        discountBasisPoints: current.discountBasisPoints,
      );
    }
    state = state.copyWith(lines: lines, clearError: true);
  }

  void setUnits(int index, int units) {
    final lines = [...state.lines];
    if (index < 0 || index >= lines.length) return;
    final current = lines[index];
    if (units <= 0 && current.packs == 0) {
      lines.removeAt(index);
    } else {
      lines[index] = _normalised(
        current.item,
        packs: current.packs,
        units: units < 0 ? 0 : units,
        discountBasisPoints: current.discountBasisPoints,
      );
    }
    state = state.copyWith(lines: lines, clearError: true);
  }

  void setDiscount(int index, int basisPoints) {
    final lines = [...state.lines];
    if (index < 0 || index >= lines.length) return;
    final current = lines[index];
    lines[index] = SaleLineDraft(
      item: current.item,
      packs: current.packs,
      units: current.units,
      discountBasisPoints: basisPoints,
    );
    state = state.copyWith(lines: lines, clearError: true);
  }

  void removeAt(int index) {
    final lines = [...state.lines]..removeAt(index);
    state = state.copyWith(lines: lines, clearError: true);
  }

  void clear() {
    _ticketId = null;
    state = const SaleState();
  }

  void setPayment(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  /// The till writes into the shortages notebook by itself: any item this
  /// ticket ran out of goes on today's page, once, without him typing it.
  Future<void> _noteShortages(PosTicket ticket) async {
    final store = ref.read(storeProvider);
    final now = DateTime.now();
    final ids = UlidGenerator();
    for (final line in ticket.lines) {
      final item = await store.itemById(line.itemId);
      if (item == null || item.stripsOnHand > 0) continue;
      // Under zero means this sale went past the shelf. The sale stands; the
      // ticket carries the mark and نواقص carries the note, so he sees what
      // ran out and on which invoice.
      final oversold = item.stripsOnHand < 0;
      await store.insertShortageNoteIfAbsent(ShortageNote(
        id: ids.next(),
        date: formatDate(now),
        time: formatTime(now),
        name: item.name,
        itemId: item.id,
        source: oversold ? 'oversell' : 'sale',
        quantity: oversold ? -item.stripsOnHand : 1,
        note: oversold ? 'فاتورة #${ticket.ticketNumber}' : null,
      ));
    }
  }

  /// Names the customer on this cart. An empty name clears it, so a sale he
  /// typed a name on and then took back is a walk-in again.
  void setCustomer({String? name, String? phone}) {
    final trimmed = (name ?? '').trim();
    state = trimmed.isEmpty
        ? state.copyWith(clearCustomer: true)
        : state.copyWith(customerName: trimmed, customerPhone: phone);
  }

  Future<PosTicket?> save({
    required int shiftId,
    required String cashier,
    Money? paid,
  }) async {
    if (state.lines.isEmpty || state.saving) return null;
    state = state.copyWith(saving: true, clearError: true, clearTicket: true);
    try {
      final result = await ref.read(saveSaleProvider)(SaleRequest(
        ticketId: ticketId,
        lines: state.lines,
        shiftId: shiftId,
        cashierName: cashier,
        at: DateTime.now(),
        paymentMethod: state.paymentMethod,
        paidAmount: paid,
        invoiceDiscount: state.invoiceDiscount,
        customerName: state.customerName,
        customerPhone: state.customerPhone,
        replace: _replacing,
      ));
      _ticketId = null;
      _replacing = false;
      state = SaleState(lastTicket: result.ticket);
      await _noteShortages(result.ticket);
      return result.ticket;
    } catch (error) {
      state = state.copyWith(saving: false, error: 'ماحصلش الحفظ — ${plainError(error)}');
      return null;
    }
  }
}

final saleControllerProvider =
    NotifierProvider<SaleController, SaleState>(SaleController.new);
