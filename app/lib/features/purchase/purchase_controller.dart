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
    this.discountPercent,
    this.expiryDate = '',
  });

  final Item item;
  final int packs;
  final int bonus;
  final Money? publicPrice;
  final Money? pharmacistPrice;
  final int? discountPercent;
  final String expiryDate;

  PurchaseLineDraft toDraft() => PurchaseLineDraft(
        item: item,
        packs: packs,
        bonus: bonus,
        salesPrice: publicPrice ?? item.salesPrice,
        costPrice: pharmacistPrice ?? item.costPrice,
        tradeDiscountBasisPoints: (discountPercent ?? 0) * 100,
        expiryDate: expiryDate.isEmpty ? item.expiryDate : expiryDate,
      );

  PurchaseLineInput copyWith({
    int? packs,
    int? bonus,
    Money? publicPrice,
    Money? pharmacistPrice,
    int? discountPercent,
    String? expiryDate,
  }) {
    return PurchaseLineInput(
      item: item,
      packs: packs ?? this.packs,
      bonus: bonus ?? this.bonus,
      publicPrice: publicPrice ?? this.publicPrice,
      pharmacistPrice: pharmacistPrice ?? this.pharmacistPrice,
      discountPercent: discountPercent ?? this.discountPercent,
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
            costPrice: line.pharmacistPrice,
            tradeDiscountBasisPoints: (line.discountPercent ?? 0) * 100,
            expiryDate: line.expiryDate.isEmpty ? null : line.expiryDate,
          ))
      .toList();

  Money get total =>
      priced.fold(Money.zero, (Money sum, PurchaseLine line) => sum + line.lineTotal);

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

  @override
  PurchaseState build() => const PurchaseState();

  String get invoiceId => _invoiceId ??= _ids.next();

  void setVendor(Vendor vendor) =>
      state = state.copyWith(vendor: vendor, clearError: true);

  void setInvoiceCode(String code) => state = state.copyWith(invoiceCode: code);

  void addItem(Item item) {
    final lines = [...state.lines];
    final index = lines.indexWhere((line) => line.item.id == item.id);
    if (index >= 0) {
      lines[index] = lines[index].copyWith(packs: lines[index].packs + 1);
    } else {
      lines.add(PurchaseLineInput(item: item));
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
        vendor: vendor,
        invoiceCode: state.invoiceCode.isEmpty ? '-' : state.invoiceCode,
        at: DateTime.now(),
        lines: state.lines.map((line) => line.toDraft()).toList(),
      ));
      _invoiceId = null;
      state = PurchaseState(
        vendor: vendor,
        invoiceCode: '',
        saved: result.invoice,
        belowMinimum: result.belowMinimum,
      );
      return result.invoice;
    } catch (error) {
      state = state.copyWith(saving: false, error: 'ماحصلش الحفظ: $error');
      return null;
    }
  }
}

final purchaseControllerProvider =
    NotifierProvider<PurchaseController, PurchaseState>(PurchaseController.new);
