import 'package:flutter_test/flutter_test.dart';
import 'package:pharma_core/pharma_core.dart';
import 'package:pharmacy_app/data/invoice_filter.dart';

PosTicket ticket({
  required String number,
  required String date,
  String status = 'completed',
  String item = 'أوجمنتين 1 جم',
}) =>
    PosTicket(
      id: 't$number',
      ticketNumber: number,
      type: 'cash',
      date: date,
      time: '10:00',
      createdAt: '2026-12-19T10:00:00',
      shiftId: 1,
      cashierName: 'محمد',
      lines: [
        SaleLine.price(
          id: 'l$number',
          item: Item(
            id: 1,
            itemCode: '6221045000341',
            name: item,
            parts: 1,
            salesPrice: Money.parse('24.00'),
            costPrice: Money.parse('16.00'),
          ),
          packs: 1,
        ),
      ],
      subtotal: Money.parse('24.00'),
      discount: Money.zero,
      grandTotal: Money.parse('24.00'),
      paidAmount: Money.parse('24.00'),
      changeAmount: Money.zero,
      paymentMethod: 'cash',
      status: status,
    );

PurchaseInvoice purchase({
  required String number,
  required String date,
  required int vendorId,
  required String vendor,
  String status = 'received',
}) =>
    PurchaseInvoice(
      id: 'p$number',
      invoiceCode: number,
      vendorId: vendorId,
      vendorName: vendor,
      invoiceDate: date,
      time: '11:00',
      lines: [
        PurchaseLine.price(
          id: 'pl$number',
          item: Item(
            id: 1,
            itemCode: '6221045000341',
            name: 'ABIMOL 500MG 20TAB',
            parts: 2,
            salesPrice: Money.parse('24.00'),
            costPrice: Money.parse('16.93'),
          ),
          packs: 3,
        ),
      ],
      subtotal: Money.parse('50.79'),
      taxTotal: Money.zero,
      discountTotal: Money.zero,
      grandTotal: Money.parse('50.79'),
      status: status,
    );

void main() {
  final now = DateTime(2026, 12, 19);

  test('the period covers the days he asked for', () {
    expect(const InvoiceFilter(period: InvoicePeriod.today).days(now),
        (DateTime(2026, 12, 19), DateTime(2026, 12, 19)));
    // The archive opens on everything: a default week would hide his history.
    expect(const InvoiceFilter().days(now),
        (DateTime(2000, 1, 1), DateTime(2026, 12, 19)));
    expect(const InvoiceFilter(period: InvoicePeriod.week).days(now),
        (DateTime(2026, 12, 13), DateTime(2026, 12, 19)));
    expect(const InvoiceFilter(period: InvoicePeriod.thisMonth).days(now),
        (DateTime(2026, 12, 1), DateTime(2026, 12, 19)));
    expect(const InvoiceFilter(period: InvoicePeriod.month).days(now),
        (DateTime(2026, 11, 20), DateTime(2026, 12, 19)));
    expect(
        InvoiceFilter(
                period: InvoicePeriod.custom,
                from: DateTime(2026, 11, 1),
                to: DateTime(2026, 11, 30))
            .days(now),
        (DateTime(2026, 11, 1), DateTime(2026, 11, 30)));
  });

  test('a day is inside or outside the range', () {
    final (from, to) = const InvoiceFilter(period: InvoicePeriod.week).days(now);
    expect(dayInRange('19/12/2026', from, to), isTrue);
    expect(dayInRange('13/12/2026', from, to), isTrue);
    expect(dayInRange('12/12/2026', from, to), isFalse);
    expect(dayInRange('22/11/2026', from, to), isFalse);
    // A custom period with nothing typed covers every day there is.
    final (wideFrom, wideTo) = const InvoiceFilter(period: InvoicePeriod.custom).days(now);
    expect(dayInRange('22/11/2024', wideFrom, wideTo), isTrue);
  });

  test('the number narrows to one invoice', () {
    const filter = InvoiceFilter(query: '915062');
    expect(
        filter.matchesTicket(ticket(number: 'PF-915062', date: '19/12/2026')),
        isTrue);
    expect(
        filter.matchesTicket(ticket(number: 'PF-915063', date: '19/12/2026')),
        isFalse);
  });

  test('the item narrows to the invoices that carry it', () {
    const filter = InvoiceFilter(query: 'أوجمنتين');
    expect(
        filter.matchesTicket(ticket(number: '1', date: '19/12/2026')), isTrue);
    expect(
        filter.matchesTicket(
            ticket(number: '2', date: '19/12/2026', item: 'كتافلام')),
        isFalse);
  });

  test('the state narrows to returns, and the count says so', () {
    const filter = InvoiceFilter(status: 'returned');
    expect(filter.matchesTicket(ticket(number: '1', date: '19/12/2026')),
        isFalse);
    expect(
        filter.matchesTicket(
            ticket(number: '2', date: '19/12/2026', status: 'returned')),
        isTrue);
    expect(filter.narrowed, 1);
  });

  test('a supplier narrows the purchases to that supplier', () {
    const filter = InvoiceFilter(vendorId: 3944);
    expect(
        filter.matchesPurchase(purchase(
            number: '10',
            date: '2026-08-22',
            vendorId: 3944,
            vendor: 'داتا قديمه صيدلية بسمه سمير')),
        isTrue);
    expect(
        filter.matchesPurchase(purchase(
            number: '11',
            date: '2026-08-22',
            vendorId: 12,
            vendor: 'GERACO MEDICAL')),
        isFalse);
  });

  test('nothing narrowed is the default', () {
    expect(const InvoiceFilter().isDefault, isTrue);
    expect(const InvoiceFilter().narrowed, 0);
    expect(const InvoiceFilter(period: InvoicePeriod.month).narrowed, 1);
  });
}
