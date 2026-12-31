import test from 'node:test';
import assert from 'node:assert/strict';
import {
  normalizeAr, parseExpiry, parseNumber, matchInvoice, cleanExtraction, readJson,
  buildInvoice, barcodeRepairs, ean13Valid, tiesUp, priceBand, normalizeLatin,
  decide, packCounts, aliasKeys, aliasHit, cleanNames,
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
  // The vision model sometimes answers with the object already parsed.
  assert.deepEqual(readJson({ supplier: 'x', lines: [] }), { supplier: 'x', lines: [] });
  assert.equal(readJson([{ supplier: 'x' }]), null, 'an array is not a reading');
});

// The whole answer the app draws: lines, the supplier, and the counts the
// screen writes at the top. The counts have to add up to the lines, or the
// header tells him something the list does not.
const vendors = [
  { id: 'v1', name: 'Ibn Sina Pharma', nameAr: 'ابن سينا' },
  { id: 'v2', name: 'Egyptian Drug Stores', nameAr: 'المصرية للأدوية' },
];

test('the counts on the header add up to the lines under them', () => {
  const raw = {
    supplier: 'ابن سينا',
    lines: [
      { name: 'أوجمنتين 1 جم', barcode: '6221048100123', packs: 10, discount: 15, expiry: '6/2028', cost: 870 },
      { name: 'بنادول اكسترا', barcode: '', packs: 5, expiry: '9/2027', cost: 210 },
      { name: 'حاجة مش موجودة خالص', barcode: '', packs: 2 },
      { name: '', packs: 4 },
    ],
  };
  const answer = buildInvoice(raw, { catalog, vendors });
  assert.equal(answer.lines.length, 3, 'the nameless line is dropped');
  const { lines, matched, candidates, unsure } = answer.counts;
  assert.equal(lines, 3);
  assert.equal(matched + candidates + unsure, lines);
  assert.equal(matched, 2, 'the barcode line and the exact name line');
  assert.equal(answer.lines[0].item.id, 1);
  assert.equal(answer.lines[1].item.id, 3);
});

test('the supplier the page prints is tied to the shop\'s own vendor list', () => {
  const named = buildInvoice({ supplier: 'ابن سينا', lines: [] }, { catalog, vendors });
  assert.equal(named.vendor.status, 'matched');
  assert.equal(named.vendor.item.id, 'v1');

  const unknown = buildInvoice({ supplier: 'مورد مش عندي', lines: [] }, { catalog, vendors });
  assert.notEqual(unknown.vendor.status, 'matched', 'a stranger is never picked for him');
  assert.equal(unknown.supplier, 'مورد مش عندي', 'what the page said is still shown');
});

test('a line the catalogue cannot place comes back unsure with nothing chosen', () => {
  const answer = buildInvoice({ lines: [{ name: 'zzz qqq', packs: 1 }] }, { catalog, vendors });
  assert.equal(answer.lines[0].status, 'unsure');
  assert.equal(answer.lines[0].item, null);
  assert.deepEqual(answer.lines[0].candidates, []);
  assert.deepEqual(answer.counts, { lines: 1, matched: 0, candidates: 0, unsure: 1 });
});

test('an empty reading is an empty answer, not a guess', () => {
  const answer = buildInvoice({ lines: [] }, { catalog, vendors });
  assert.deepEqual(answer.lines, []);
  assert.equal(answer.vendor.status, 'unsure');
  assert.deepEqual(answer.counts, { lines: 0, matched: 0, candidates: 0, unsure: 0 });
});


// The live run: the vision model dropped one zero out of a 13-digit barcode on
// three of eight lines, and each line fell to unsure even though the item was
// sitting in the catalogue. The check digit says where the zero goes back.
test('a barcode that lost one zero finds its item again', () => {
  const real = '6221045000341';
  assert.equal(ean13Valid(real), true);
  assert.equal(ean13Valid('622104500341'), false, 'twelve digits is not a barcode');
  const repairs = barcodeRepairs('622104500341');
  assert.ok(repairs.includes(real), 'the printed barcode is among the repairs');
  assert.ok(repairs.every(ean13Valid), 'every repair carries a valid check digit');
  assert.equal(new Set(repairs).size, repairs.length, 'no repair is offered twice');
  const cat = [{ id: 'i1', name: 'ابيمول', barcodes: [real], barcode: real }];
  const out = buildInvoice({ supplier: '', lines: [{ name: 'سير', barcode: '622104500341', packs: 10, cost: 24 }] }, { catalog: cat });
  assert.equal(out.lines[0].status, 'matched');
  assert.equal(out.lines[0].item.id, 'i1');
  assert.equal(out.lines[0].barcode, '622104500341', 'the line still shows what the reader saw');
});

test('a repair that no catalogue row carries changes nothing', () => {
  const out = buildInvoice({ lines: [{ name: 'zzz', barcode: '622104500341', packs: 1 }] },
    { catalog: [{ id: 'i9', name: 'ايفيركس', barcodes: ['6224000437435'], barcode: '6224000437435' }] });
  assert.notEqual(out.lines[0].status, 'matched');
  assert.equal(out.lines[0].item, null, 'no item is chosen on a repair nobody carries');
});

test('a thirteen digit barcode is never repaired', () => {
  assert.deepEqual(barcodeRepairs('6221045000341'), []);
  assert.deepEqual(barcodeRepairs('123'), []);
});

// The photographed invoice he sent: the label prints the day first, and the
// reader that only looked at the first two numbers turned 01/09/2029 into
// January 2009 for every one of its sixteen lines.
test('a date printed day first reads the month, not the day', () => {
  assert.equal(parseExpiry('01/09/2029'), '09-29');
  assert.equal(parseExpiry('01-05-2029'), '05-29');
  assert.equal(parseExpiry('2029-09-01'), '09-29');
  assert.equal(parseExpiry('01/09/29'), '09-29');
  assert.equal(parseExpiry('09/2029'), '09-29', 'month and year still read');
});


// The photographed invoice that came back with the columns slid across: 34%
// landed in the boxes column, and the line's own arithmetic stopped adding up.
// A line whose money does not tie is not a line he can approve.
test('a line whose money does not add up is never matched', () => {
  const line = { cost: 41, packs: 34, discount: 34, total: 54.12 };
  assert.equal(tiesUp(line), false, '34 boxes at 41.00 is not 54.12');
  assert.equal(tiesUp({ cost: 41, packs: 2, discount: 34, total: 54.12 }), true);
  assert.equal(tiesUp({ cost: 112, packs: 2, discount: 25, total: 168 }), true);
  assert.equal(tiesUp({ cost: 39, packs: 3, discount: 30, total: 81.9 }), true);
  assert.equal(tiesUp({ cost: 41, packs: 2, discount: 34 }), null, 'no printed total, nothing to check');

  const cat = [{ id: 'i1', name: 'ميكسيدرم كريم', nameAr: 'ميكسيدرم كريم', barcodes: ['D0180'], barcode: 'D0180' }];
  const out = buildInvoice({
    supplier: '',
    lines: [{ name: 'ميكسيدرم كريم', barcode: 'D0180', packs: 34, discount: 34, cost: 41, total: 54.12 }],
  }, { catalog: cat });
  assert.equal(out.lines[0].status, 'unsure', 'the barcode is right and the line still does not tie');
  assert.equal(out.lines[0].item, null);

  const good = buildInvoice({
    supplier: '',
    lines: [{ name: 'ميكسيدرم كريم', barcode: 'D0180', packs: 2, discount: 34, cost: 41, total: 54.12 }],
  }, { catalog: cat });
  assert.equal(good.lines[0].status, 'matched');
});


// The price on the line is سعر الجمهور, the same number his catalogue carries
// for that box. On a twenty-thousand item catalogue that is the strongest
// filter there is, and it is the one the photographed invoice made usable:
// every unit price came back right.
test('the same dose written two ways folds to one name', () => {
  assert.equal(normalizeAr('ميكسيدرم كريم ٣٠جم كبير'), normalizeAr('ميكسيدرم كريم 30 جم كبير'));
  assert.equal(normalizeAr('1كجم'), normalizeAr('1000 جم'));
  assert.equal(normalizeAr('٥٠٠ مجم'), normalizeAr('500mg'));
  assert.equal(normalizeAr('كبسولة'), normalizeAr('كبسول'));
  assert.equal(normalizeAr('اقراص'), normalizeAr('قرص'));
});

test('a price only one item carries, with a name that agrees, is certain', () => {
  const catalog = [
    { id: 'a', name: 'MIXIDERM CREAM 30GM', nameAr: 'ميكسيدرم كريم ٣٠جم كبير', salesPrice: 41, barcodes: [] },
    { id: 'b', name: 'PANADOL EXTRA', nameAr: 'بنادول اكسترا', salesPrice: 42, barcodes: [] },
    { id: 'c', name: 'CEFOTAX', nameAr: 'سيفوتاكس 1 جم', salesPrice: 55, barcodes: [] },
  ];
  assert.equal(priceBand({ cost: 41 }, catalog).length, 1);
  const out = buildInvoice({ lines: [{ name: 'ميكسيدرم كريم 30 جم كبير', cost: 41, packs: 2, discount: 34 }] },
    { catalog });
  assert.equal(out.lines[0].status, 'matched');
  assert.equal(out.lines[0].item.id, 'a');
  assert.equal(out.lines[0].candidates[0].by, 'price');
});

test('two items at the same price are never decided by price alone', () => {
  const catalog = [
    { id: 'a', name: 'DICLAK 75', nameAr: 'ديكلاك ٧٥ مجم', salesPrice: 135, barcodes: [] },
    { id: 'b', name: 'DICLAK 50', nameAr: 'ديكلاك ٥٠ مجم', salesPrice: 135, barcodes: [] },
  ];
  const out = buildInvoice({ lines: [{ name: 'ديكلاك ٧٥ مجم', cost: 135, packs: 3 }] }, { catalog });
  assert.equal(out.lines[0].status, 'matched', 'the exact name separates them');
  assert.equal(out.lines[0].item.id, 'a');

  const shared = buildInvoice({ lines: [{ name: 'ديكلاك ٧٥ مجم شريط', cost: 135, packs: 3 }] }, { catalog });
  assert.notEqual(shared.lines[0].status, 'matched',
    'a name that fits both of them at the same price is not a decision');

  const vague = buildInvoice({ lines: [{ name: 'ديكلاك', cost: 135, packs: 3 }] }, { catalog });
  assert.notEqual(vague.lines[0].status, 'matched', 'a name that fits both is not a decision');
  assert.equal(vague.lines[0].candidates.length, 2);
});


// His catalogue is written in Latin and the invoice is Arabic. The Latin name
// the reader returns is the only one that can meet it, so both sides fold the
// same way: caps/cap, gm/g, tabs/tab, and no punctuation.
test('a Latin name folds the way the catalogue writes it', () => {
  assert.equal(normalizeLatin('HIPAMAX 20CAP.'), 'hipamax 20cap');
  assert.equal(normalizeLatin('VOLTAREN 1% 25GM EMULGEL'), 'voltaren 1% 25g emulgel');
  assert.equal(normalizeLatin('PANADOL EXTRA 20TAB'), 'panadol extra 20tab');
  const catalog = [
    { id: 'h', name: 'HIPAMAX 20CAP.', nameAr: null, salesPrice: 112, barcodes: [] },
    { id: 'v', name: 'VOLTAREN 1% 25GM EMULGEL', nameAr: 'فولتارين 1% ايملجل 25 جم', salesPrice: 39, barcodes: [] },
  ];
  const out = buildInvoice({ lines: [{ name: 'هيباماكس بلس كبسول', name_latin: 'HIPAMAX PLUS 20CAP', cost: 112, packs: 2, discount: 25, total: 168 }] }, { catalog });
  assert.equal(out.lines[0].status, 'matched', 'the Latin name finds his item');
  assert.equal(out.lines[0].item.id, 'h');
});

// --- the box holds as many as the line says ------------------------------

test('a name that says twelve tablets does not confirm a row of twenty', () => {
  const catalog = [
    { id: 'a', name: 'SIALONGE 20MG 4 TAB', nameAr: 'سيالونج ٢٠ مجم ٤ اقراص', salesPrice: 60, costPrice: 40 },
    { id: 'b', name: 'SIALONGE 20MG 2 TAB', nameAr: 'سيالونج ٢٠ مجم ٢ اقراص', salesPrice: 60, costPrice: 40 },
  ];
  const line = { name: 'سيالونج ٢ اقراص', nameLatin: 'SIALONGE 2 TAB', cost: 60 };
  const decided = decide(line, catalog);
  assert.equal(decided.item?.id, 'b');
  assert.equal(decided.status, 'matched');
});

test('a line with no count in it still confirms the only box at that price', () => {
  const catalog = [{ id: 'a', name: 'VOLTAREN 1% 25GM EMULGEL', salesPrice: 39, costPrice: 26 }];
  const decided = decide({ name: 'فولتارين ايملجل', nameLatin: 'VOLTAREN 1% EMULGEL', cost: 39 }, catalog);
  assert.equal(decided.status, 'matched');
  assert.equal(decided.item.id, 'a');
});

test('B12 is the vitamin, not twelve tablets', () => {
  assert.deepEqual([...packCounts('دلتافيت ب ١٢ اقراص')], []);
  assert.deepEqual([...packCounts('هيباماكس ٢٠ كبسولة')], [20]);
  assert.deepEqual([...packCounts('CIALONG 4 TAB')], [4]);
});

// --- the shop's own dictionary -------------------------------------------

test('a learned name matches its item without any guessing', () => {
  const catalog = [
    { id: 'x', name: 'DELTAVIT B12 AMP', nameAr: 'دلتافيت ب ١٢ امبول', salesPrice: 100 },
    { id: 'y', name: 'COLoverine 12 TAB', nameAr: 'كولوفيرين', salesPrice: 100 },
  ];
  const aliases = new Map([[normalizeAr('تالوينت ب ١٢ اقراص'), [{ itemId: 'x', source: 'learned' }]]]);
  const decided = decide({ name: 'تالوينت ب ١٢ اقراص', cost: 100 }, catalog, { aliases });
  assert.equal(decided.status, 'matched');
  assert.equal(decided.item.id, 'x');
  assert.equal(decided.item.by, 'alias');
});

test('a name bound to two items is a shortlist, never a match', () => {
  const catalog = [
    { id: 'x', name: 'DELTAVIT B12 AMP', salesPrice: 100 },
    { id: 'y', name: 'DELTAVIT B12 TAB', salesPrice: 100 },
  ];
  const aliases = new Map([[normalizeAr('تالوينت'), [{ itemId: 'x', source: 'generated' }, { itemId: 'y', source: 'generated' }]]]);
  const decided = decide({ name: 'تالوينت', cost: 100 }, catalog, { aliases });
  assert.equal(decided.status, 'candidates');
  assert.equal(decided.candidates.length, 2);
});

test('a learned name beats a generated one', () => {
  const catalog = [
    { id: 'x', name: 'DELTAVIT B12 AMP', salesPrice: 100 },
    { id: 'y', name: 'DELTAVIT B12 TAB', salesPrice: 100 },
  ];
  const aliases = new Map([[
    normalizeAr('تالوينت'),
    [{ itemId: 'x', source: 'generated' }, { itemId: 'y', source: 'learned' }],
  ]]);
  const decided = decide({ name: 'تالوينت', cost: 100 }, catalog, { aliases });
  assert.equal(decided.status, 'matched');
  assert.equal(decided.item.id, 'y');
});

test('a generated name still has to survive the price on the invoice', () => {
  const catalog = [{ id: 'x', name: 'DELTAVIT B12 AMP', salesPrice: 130 }];
  const aliases = new Map([[normalizeAr('تالوينت'), [{ itemId: 'x', source: 'generated' }]]]);
  const wrongPrice = decide({ name: 'تالوينت', cost: 100 }, catalog, { aliases });
  assert.equal(wrongPrice.status, 'candidates');
  const rightPrice = decide({ name: 'تالوينت', cost: 130 }, catalog, { aliases });
  assert.equal(rightPrice.status, 'matched');
});

// --- the names, read on their own ----------------------------------------

test('the name reading gives back only names, in order', () => {
  const raw = { lines: [
    { name: 'هيباماكس بلس كبسول', name_latin: 'HIPAMAX PLUS CAP' },
    { name: '  ', name_latin: '' },
  ] };
  const names = cleanNames(raw);
  assert.equal(names.length, 2);
  assert.equal(names[0].nameLatin, 'HIPAMAX PLUS CAP');
  assert.equal(names[1].name, '');
});
