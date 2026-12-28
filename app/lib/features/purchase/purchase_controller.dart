import '../../data/error_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pharma_core/pharma_core.dart';

import '../../data/providers.dart';

/// One line being typed on the supplier invoice. The four fields the
/// pharmacist enters live here, so a half-typed number never breaks the
/// totals.
class PurchaseLineInput {
  const PurchaseLineInput({
    required this.item,
    this.packs = 1,
    this.bonus = 0,
    this.publicPrice,
    this.pharmacistPrice,
    this.discount,
    this.expiryDate = '',
  });

  final Item item;
  final int packs;
  final int bonus;
  final Money? publicPrice;
  final Money? pharmacistPrice;
  /// The line's own discount: pounds or a percent, off each box or the line.
  final LineDiscount? discount;
  final String expiryDate;

  PurchaseLineDraft toDraft() => PurchaseLineDraft(
        item: item,
        packs: packs,
        bonus: bonus,
        salesPrice: publicPrice ?? item.salesPrice,
        // The line's money is built on سعر الجمهور, and on nothing else: سعر
        // الصيدلي is that price less the line's percent, worked out once. The
        // item's stored cost is what he paid last time - using it as the base
        // charged the supplier's discount twice.
        costPrice: publicPrice ?? item.salesPrice,
        discount: discount,
        // A date he typed is the line's date, as he typed it. An untouched
        // field leaves the catalog's own date exactly as it is: the catalog is
        // a fallback, never a replacement for a date he gave.
        expiryDate: expiryDate.isEmpty ? item.expiryDate : expiryDate,
      );

  PurchaseLineInput copyWith({
    Item? item,
    int? packs,
    int? bonus,
    Money? publicPrice,
    Money? pharmacistPrice,
    LineDiscount? discount,
    bool clearDiscount = false,
    String? expiryDate,
  }) {
    return PurchaseLineInput(
      item: item ?? this.item,
      packs: packs ?? this.packs,
      bonus: bonus ?? this.bonus,
      publicPrice: publicPrice ?? this.publicPrice,
      pharmacistPrice: pharmacistPrice ?? this.pharmacistPrice,
      discount: clearDiscount ? null : (discount ?? this.discount),
      expiryDate: expiryDate ?? this.expiryDate,
    );
  }
}

class PurchaseState {
  const PurchaseState({
    this.vendor,
    this.invoiceCode = '',
    this.lines = const [],
    this.saving = false,
    this.error,
    this.saved,
    this.belowMinimum = false,
  });

  final Vendor? vendor;
  final String invoiceCode;
  final List<PurchaseLineInput> lines;
  final bool saving;
  final String? error;
  final PurchaseInvoice? saved;
  final bool belowMinimum;

  List<PurchaseLine> get priced => lines
      .map((line) => PurchaseLine.price(
            id: 'preview-${line.item.id}',
            item: line.item,
            packs: line.packs,
            bonus: line.bonus,
            salesPrice: line.publicPrice,
            // Always the public price: the percent is applied to it here, and
            // only here, so no path can discount the discount.
            costPrice: line.publicPrice ?? line.item.salesPrice,
            discount: line.discount,
            expiryDate: line.expiryDate.isEmpty ? null : line.expiryDate,
          ))
      .toList();

  Money get total =>
      priced.fold(Money.zero, (Money sum, PurchaseLine line) => sum + line.lineTotal);

  /// Everything the lines' own discounts took off, the number that shows
  /// under the total as خصم المورد.
  Money get discountTotal => priced.fold(
      Money.zero, (Money sum, PurchaseLine line) => sum + line.discountAmount);

  /// The invoice before the line discounts, so gross − discount = total.
  Money get grossTotal => priced.fold(
      Money.zero, (Money sum, PurchaseLine line) => sum + line.grossValue);

  Money get publicTotal => priced.fold(
      Money.zero, (Money sum, PurchaseLine line) => sum + line.publicValue);

  int get boxes =>
      lines.fold(0, (int sum, PurchaseLineInput line) => sum + line.packs);

  PurchaseState copyWith({
    Vendor? vendor,
    String? invoiceCode,
    List<PurchaseLineInput>? lines,
    bool? saving,
    String? error,
    PurchaseInvoice? saved,
    bool? belowMinimum,
    bool clearError = false,
    bool clearSaved = false,
  }) {
    return PurchaseState(
      vendor: vendor ?? this.vendor,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      lines: lines ?? this.lines,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
      saved: clearSaved ? null : (saved ?? this.saved),
      belowMinimum: belowMinimum ?? this.belowMinimum,
    );
  }
}

class PurchaseController extends Notifier<PurchaseState> {
  final IdGenerator _ids = UlidGenerator();
  String? _invoiceId;
  bool _replacing = false;

  /// The id of the invoice being corrected, so the screen knows whether its
  /// button says حفظ or حفظ التعديل.
  String? get editingId => _replacing ? _invoiceId : null;

  @override
  PurchaseState build() => const PurchaseState();

  String get invoiceId => _invoiceId ??= _ids.next();

  /// Opens an invoice he already saved: the supplier, the number and every
  /// line come back exactly as they were stored, and saving writes over the
  /// same row instead of making a second one.
  Future<void> edit(PurchaseInvoice invoice) async {
    final store = ref.read(storeProvider);
    final vendor = await store.vendorById(invoice.vendorId) ??
        Vendor(
          id: invoice.vendorId,
          name: invoice.vendorName,
          shortname: invoice.vendorName,
          telephone: '',
          type: 'supplier',
          tradeDiscountBasisPoints: 0,
          extraDiscountBasisPoints: 0,
          active: true,
          minimumOrder: Money.zero,
          paymentTermsDays: 0,
        );
    final lines = <PurchaseLineInput>[];
    for (final line in invoice.lines) {
      final item = await store.itemById(line.itemId);
      if (item == null) continue;
      lines.add(PurchaseLineInput(
        item: item,
        packs: line.packs,
        bonus: line.bonus,
        publicPrice: line.salesPrice,
        pharmacistPrice: line.costPrice,
        discount: line.discount,
        expiryDate: line.expiryDate,
      ));
    }
    _invoiceId = invoice.id;
    _replacing = true;
    state = PurchaseState(
      vendor: vendor,
      invoiceCode: invoice.invoiceCode,
      lines: lines,
    );
  }

  void setVendor(Vendor vendor) =>
      state = state.copyWith(vendor: vendor, clearError: true);

  void setInvoiceCode(String code) => state = state.copyWith(invoiceCode: code);

  void addItem(Item item) {
    final lines = [...state.lines];
    final index = lines.indexWhere((line) => line.item.id == item.id);
    if (index >= 0) {
      lines[index] = lines[index].copyWith(packs: lines[index].packs + 1);
    } else {
      // The supplier's invoice prints سعر الجمهور and a discount percent, so
      // the line opens on that price: what he pays per box is that price less
      // the percent, and the app never asks him to work it out himself.
      lines.add(PurchaseLineInput(
        item: item,
        publicPrice: item.salesPrice,
        // The supplier's paper prints سعر الجمهور and a percent off it, so the
        // line opens on the public price. What he paid for the last box lives
        // on the item, not here: seeding it as the base charged the percent
        // twice (150 -> 100.50 -> 70.35 instead of 105.00).
        pharmacistPrice: item.salesPrice,
      ));
    }
    state = state.copyWith(lines: lines, clearError: true);
  }

  void update(int index, PurchaseLineInput Function(PurchaseLineInput) change) {
    if (index < 0 || index >= state.lines.length) return;
    final lines = [...state.lines];
    lines[index] = change(lines[index]);
    state = state.copyWith(lines: lines, clearError: true);
  }

  void removeAt(int index) {
    final lines = [...state.lines]..removeAt(index);
    state = state.copyWith(lines: lines, clearError: true);
  }

  Future<PurchaseInvoice?> save() async {
    final vendor = state.vendor;
    if (vendor == null || state.lines.isEmpty || state.saving) return null;
    state = state.copyWith(saving: true, clearError: true, clearSaved: true);
    try {
      final result = await ref.read(savePurchaseProvider)(PurchaseRequest(
        invoiceId: invoiceId,
        replace: _replacing,
        vendor: vendor,
        invoiceCode: state.invoiceCode.isEmpty ? '-' : state.invoiceCode,
        at: DateTime.now(),
        lines: state.lines.map((line) => line.toDraft()).toList(),
      ));
      _invoiceId = null;
      _replacing = false;
      state = PurchaseState(
        vendor: vendor,
        invoiceCode: '',
        saved: result.invoice,
        belowMinimum: result.belowMinimum,
      );
      return result.invoice;
    } catch (error) {
      state = state.copyWith(saving: false, error: 'ماحصلش الحفظ — ${plainError(error)}');
      return null;
    }
  }
}

final purchaseControllerProvider =
    NotifierProvider<PurchaseController, PurchaseState>(PurchaseController.new);
