import test from 'node:test';
import assert from 'node:assert/strict';
import {
  normalizeAr, parseExpiry, parseNumber, matchInvoice, cleanExtraction, readJson,
} from '../ai_invoice.js';

const catalog = [
  { id: 1, name: 'AUGMENTIN 1GM 16TAB', nameAr: 'أوجمنتين 1 جم', barcode: '6221048100123', parts: 16, costPrice: 87 },
  { id: 2, name: 'AUGMENTIN 1GM 12TAB', nameAr: 'أوجمنتين 1 جم 12 قرص', barcode: '6221048100999', parts: 12, costPrice: 70 },
  { id: 3, name: 'PANADOL EXTRA 20TAB', nameAr: 'بنادول اكسترا', barcode: '6221048100456', parts: 20, costPrice: 21 },
  { id: 4, name: 'VOLTAREN 50MG 20TAB', nameAr: 'فولتارين 50 مجم', barcode: '6221048100789', parts: 20, costPrice: 80 },
  { id: 5, name: 'CEFOTAX 1GM VIAL', nameAr: 'سيفوتاكس 1 جم', barcode: '6221048100321', parts: 1, costPrice: 55 },
];

test('the hamza a pharmacist leaves out does not lose the item', () => {
  assert.equal(normalizeAr('أوجمنتين ١ جم'), normalizeAr('اوجمنتين 1 جم'));
  const [line] = matchInvoice([{ name: 'اوجمنتين 1 جم', barcode: '' }], catalog);
  assert.equal(line.status, 'matched');
  assert.equal(line.item.id, 1);
});

test('a barcode wins over a name that looks like two items', () => {
  const [line] = matchInvoice(
    [{ name: 'اوجمنتين 1 جم', barcode: '6221048100999' }], catalog);
  assert.equal(line.status, 'matched');
  assert.equal(line.item.id, 2, 'the barcode is the truth, not the name');
});

test('two items the name cannot separate come back as candidates, never a guess', () => {
  const [line] = matchInvoice([{ name: 'اوجمنتين 1 جم', barcode: '' }], catalog);
  // The exact Arabic name is on item 1, so that one is certain; the ambiguous
  // case is a name that matches both equally:
  const both = [
    { id: 10, name: 'FLAGYL 500MG 20TAB', nameAr: 'فلاجيل 500', barcode: '1', parts: 20 },
    { id: 11, name: 'FLAGYL 500MG 12TAB', nameAr: 'فلاجيل 500', barcode: '2', parts: 12 },
  ];
  const [second] = matchInvoice([{ name: 'فلاجيل 500 مجم', barcode: '' }], both);
  assert.notEqual(second.status, 'matched');
  assert.equal(second.candidates.length, 2);
  assert.equal(second.item, null, 'nothing is picked for him');
});

test('an item the catalogue does not hold is unsure, with nothing invented', () => {
  const [line] = matchInvoice([{ name: 'حاجة مش موجودة خالص', barcode: '' }], catalog);
  assert.equal(line.status, 'unsure');
  assert.equal(line.item, null);
});

test('expiry reads the ways a supplier writes it, and refuses to guess', () => {
  assert.equal(parseExpiry('6/2028'), '06-28');
  assert.equal(parseExpiry('06-28'), '06-28');
  assert.equal(parseExpiry('2028-06'), '06-28');
  assert.equal(parseExpiry('يونيو 2028'), '06-28');
  assert.equal(parseExpiry('٢٠٢٨/٠٦'), '06-28');
  assert.equal(parseExpiry('28-06'), '', 'day first is not guessed');
  assert.equal(parseExpiry(''), '');
});

test('numbers come back as numbers, Arabic digits included', () => {
  assert.equal(parseNumber('١٠'), 10);
  assert.equal(parseNumber('1,240.50'), 1240.5);
  assert.equal(parseNumber('15%'), 15);
  assert.equal(parseNumber(null), null);
});

test('a line with no name never becomes a line he can approve', () => {
  const raw = { supplier: ' ابن سينا ', lines: [
    { name: 'أوجمنتين 1 جم', packs: '10', discount: '15%', expiry: '6/2028', cost: '870.00' },
    { name: '', packs: 3 },
    { name: 'بنادول اكسترا', packs: '5', expiry: '28-06' },
  ] };
  const clean = cleanExtraction(raw);
  assert.equal(clean.supplier, 'ابن سينا');
  assert.equal(clean.lines.length, 2);
  assert.equal(clean.lines[0].packs, 10);
  assert.equal(clean.lines[0].discount, 15);
  assert.equal(clean.lines[0].expiry, '06-28');
  assert.equal(clean.lines[1].expiry, '', 'an unreadable date stays empty');
});

test('JSON wrapped in chatter still reads', () => {
  assert.deepEqual(readJson('تمام، دي الفاتورة:\n{"supplier":"x","lines":[]}\nشكراً'),
    { supplier: 'x', lines: [] });
  assert.equal(readJson('مفيش JSON هنا'), null);
});
