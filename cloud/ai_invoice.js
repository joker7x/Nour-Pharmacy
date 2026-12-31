// Reading a supplier invoice and tying its lines to the shop's own catalogue.
//
// Nothing here writes. Every function answers a question about what a line
// says and which item it most likely is; the shop's books are only touched by
// the screen he approves, through the same savePurchase the app already has.

// --- text ---------------------------------------------------------------

const AR_DIGITS = '٠١٢٣٤٥٦٧٨٩';

/** Arabic that reads the same to a pharmacist reads the same here: the hamza
 *  spellings, the taa marbuta, the alef maqsura, the harakat and the tatweel
 *  all fold to one letter, so «اوجمنتين» finds «أوجمنتين». */
export function normalizeAr(text) {
  if (!text) return '';
  let out = String(text).toLowerCase();
  out = out.replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
  out = out.replace(/[\u064B-\u0652\u0670\u0640]/g, ''); // harakat + tatweel
  out = out.replace(/[أإآٱ]/g, 'ا');
  out = out.replace(/ى/g, 'ي');
  out = out.replace(/ة/g, 'ه');
  out = out.replace(/ؤ/g, 'و');
  out = out.replace(/ئ/g, 'ي');
  out = out.replace(/[^\p{L}\p{N}]+/gu, ' ');
  return foldDoses(out.trim().replace(/\s+/g, ' '));
}

// «٣٠جم» على الفاتورة و«30 جم» في الكتالوج و«1كجم» كلهم بيقصدوا نفس الحاجة،
// وكذلك «كبسولة» و«كبسول» و«أقراص» و«قرص». من غير الفلد ده الاسم بيدخل
// المقارنة مختلف وهو في الحقيقة واحد.
const DOSE_UNITS = {
  'كجم': ['g', 1000], 'كيلو': ['g', 1000], 'كيلوجرام': ['g', 1000], 'kg': ['g', 1000],
  'جم': ['g', 1], 'جرام': ['g', 1], 'جرامs': ['g', 1], 'g': ['g', 1], 'gm': ['g', 1], 'gr': ['g', 1],
  'مجم': ['mg', 1], 'ملجم': ['mg', 1], 'مليجرام': ['mg', 1], 'mg': ['mg', 1],
  'مل': ['ml', 1], 'مللي': ['ml', 1], 'مليلتر': ['ml', 1], 'ml': ['ml', 1],
  'ميكروجرام': ['mcg', 1], 'mcg': ['mcg', 1], 'i.u': ['iu', 1], 'iu': ['iu', 1],
};
const DOSE_FORMS = {
  'كبسوله': 'كبسول', 'كبسولات': 'كبسول', 'كبسول': 'كبسول',
  'اقراص': 'قرص', 'قرص': 'قرص', 'تابلت': 'قرص', 'tab': 'قرص',
  'امبول': 'امبول', 'امبلج': 'امبول', 'امبولات': 'امبول', 'امبوله': 'امبول', 'امبولج': 'امبول',
  'نقط': 'نقط', 'قطره': 'نقط', 'قطرات': 'نقط',
  'اكياس': 'كيس', 'كيس': 'كيس', 'sachet': 'كيس',
  'لبوس': 'لبوس', 'اقماع': 'لبوس', 'لبوسه': 'لبوس',
  'فوار': 'فوار', 'مرهم': 'مرهم', 'كريم': 'كريم', 'جل': 'جل', 'شامبو': 'شامبو',
  'سبراي': 'سبراي', 'بخاخ': 'سبراي', 'غسول': 'غسول', 'لوشن': 'لوشن', 'قطرهعين': 'نقط',
};

/** «1كجم» is «1000g» and «٣٠جم» is «30g»: one way to write a dose, so two
 *  names that say the same dose look the same. */
function foldDoses(text) {
  const tokens = text.split(' ');
  const out = [];
  for (let i = 0; i < tokens.length; i++) {
    const token = tokens[i];
    const form = DOSE_FORMS[token];
    if (form) { out.push(form); continue; }
    const split = token.match(/^(\d+(?:\.\d+)?)([^\d].*)$/);
    const number = split ? Number(split[1]) : null;
    const unitWord = split ? split[2] : '';
    const unit = DOSE_UNITS[unitWord || token] || (unitWord ? DOSE_UNITS[unitWord] : null);
    if (number !== null && unit) {
      out.push(`${number * unit[1]}${unit[0]}`);
      continue;
    }
    // «30 جم»: the number and the unit arrived as two words.
    const next = tokens[i + 1];
    if (/^\d+(?:\.\d+)?$/.test(token) && next && DOSE_UNITS[next]) {
      const [name, scale] = DOSE_UNITS[next];
      out.push(`${Number(token) * scale}${name}`);
      i++;
      continue;
    }
    out.push(token);
  }
  return out.join(' ');
}

/** 6/2028, 06-28, 2028-06, يونيو 2028, ٦/٢٠٢٨ all become 06-28: the shape the
 *  label prints and the shop writes. */
export function parseExpiry(text) {
  if (!text) return '';
  const latin = String(text).replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
  const months = ['يناير', 'فبراير', 'مارس', 'ابريل', 'مايو', 'يونيو', 'يوليو',
    'اغسطس', 'سبتمبر', 'اكتوبر', 'نوفمبر', 'ديسمبر'];
  const norm = normalizeAr(latin);
  const named = months.findIndex((m) => norm.includes(normalizeAr(m)));
  const two = (n) => String(n).padStart(2, '0');
  if (named >= 0) {
    const year = (latin.match(/20\d{2}/) || [])[0];
    if (year) return `${two(named + 1)}-${year.slice(2)}`;
  }
  // A full date first: 01/09/2029 is the day, then the month, then the year on
  // every supplier invoice he has shown us; 2029-09-01 is the other way round.
  const full = latin.match(/(\d{1,4})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{2,4})/);
  if (full) {
    const first = Number(full[1]);
    const middle = Number(full[2]);
    const last = Number(full[3]);
    if (String(full[1]).length === 4) {
      if (middle >= 1 && middle <= 12) return `${two(middle)}-${String(first).slice(2)}`;
    } else {
      const year = last < 100 ? 2000 + last : last;
      if (middle >= 1 && middle <= 12) return `${two(middle)}-${String(year).slice(2)}`;
      if (first >= 1 && first <= 12) return `${two(first)}-${String(year).slice(2)}`;
    }
  }
  let m = latin.match(/(\d{1,2})\s*[/\-.]\s*(20\d{2}|\d{2})/);
  if (m) {
    const month = Number(m[1]);
    let year = Number(m[2]);
    if (month >= 1 && month <= 12) {
      if (year < 100) year += 2000;
      return `${two(month)}-${String(year).slice(2)}`;
    }
  }
  m = latin.match(/(20\d{2})\s*[/\-.]\s*(\d{1,2})/);
  if (m) {
    const month = Number(m[2]);
    if (month >= 1 && month <= 12) return `${two(month)}-${m[1].slice(2)}`;
  }
  return '';
}

export function parseNumber(text) {
  if (text === null || text === undefined) return null;
  const latin = String(text).replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
  const m = latin.replace(/[,\s]/g, '').match(/-?\d+(\.\d+)?/);
  return m ? Number(m[0]) : null;
}

// --- matching -----------------------------------------------------------

function editDistance(a, b) {
  if (a === b) return 0;
  if (!a.length) return b.length;
  if (!b.length) return a.length;
  let prev = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const row = [i];
    for (let j = 1; j <= b.length; j++) {
      row[j] = Math.min(prev[j] + 1, row[j - 1] + 1,
        prev[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    }
    prev = row;
  }
  return prev[b.length];
}

function similarity(a, b) {
  if (!a || !b) return 0;
  if (a === b) return 1;
  return 1 - editDistance(a, b) / Math.max(a.length, b.length);
}

/** An EAN-13 barcode carries its own check digit. A reader that drops one
 *  zero turns a barcode that exists into one that cannot exist, and that is
 *  exactly what the vision model did on the first live run (three of eight
 *  lines). Putting a single zero back where the check digit says it belongs
 *  gives back the barcode that was printed; nothing else is offered, and the
 *  repair still has to be an exact barcode in his own catalogue. */
export function ean13Valid(code) {
  const digits = String(code || '');
  if (!/^\d{13}$/.test(digits)) return false;
  let sum = 0;
  for (let i = 0; i < 12; i++) sum += Number(digits[i]) * (i % 2 ? 3 : 1);
  return (10 - (sum % 10)) % 10 === Number(digits[12]);
}

export function barcodeRepairs(code) {
  const digits = String(code || '').replace(/\D/g, '');
  if (digits.length !== 12) return [];
  const out = [];
  for (let i = 0; i <= 12; i++) {
    const candidate = digits.slice(0, i) + '0' + digits.slice(i);
    if (ean13Valid(candidate) && !out.includes(candidate)) out.push(candidate);
  }
  return out;
}

/** How much a catalogue row looks like one line of the invoice, 0..1.
 *  The name, the Arabic name and the barcode all count; a line that carries a
 *  barcode and finds it is certain, whatever its name looks like. */
/** The catalogue is written in Latin — HIPAMAX 20CAP., VOLTAREN 1% 25GM
 *  EMULGEL — while the invoice is Arabic. A name read in Latin is the only
 *  one that can be compared to it, so the same folding is done on both sides:
 *  caps/cap, tabs/t., gm/g, mg, ml, and no punctuation at all. */
export function normalizeLatin(text) {
  if (!text) return '';
  let out = String(text).toLowerCase();
  out = out.replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
  out = out.replace(/[\u064B-\u0652\u0670\u0640]/g, '');
  out = out.replace(/[أإآٱ]/g, 'ا').replace(/ى/g, 'ي').replace(/ة/g, 'ه');
  out = out.replace(/[^\p{L}\p{N}%]+/gu, ' ');
  const forms = {
    capsule: 'cap', caps: 'cap', cap: 'cap', كبسوله: 'cap', كبسول: 'cap',
    tablet: 'tab', tablets: 'tab', tabs: 'tab', tab: 'tab', 't': 'tab',
    supp: 'supp', supps: 'supp', suppository: 'supp',
    gm: 'g', gr: 'g', g: 'g',
    ml: 'ml', cc: 'ml',
    mg: 'mg',
    amp: 'amp', amps: 'amp', ampoule: 'amp',
  };
  return out
    .split(' ')
    .map((token) => forms[token] || token.replace(/^(\d+(?:\.\d+)?)(gm|gr|grams?)$/, '$1g')
      .replace(/^(\d+(?:\.\d+)?)(caps?|capsules?)$/, '$1cap')
      .replace(/^(\d+(?:\.\d+)?)(tabs?|tablets?|t)$/, '$1tab'))
    .filter(Boolean)
    .join(' ')
    .trim();
}

function latinOf(item) {
  let value = namesCache.get(item);
  if (!value) {
    value = {
      ar: [item.name, item.nameAr, item.englishName].filter(Boolean).map(normalizeAr),
      latin: [item.name, item.englishName].filter(Boolean).map(normalizeLatin).filter(Boolean),
      counts: [item.name, item.nameAr, item.englishName].filter(Boolean).map(packCounts),
    };
    namesCache.set(item, value);
  }
  return value;
}

/** How close the Latin name he read is to the Latin name the catalogue holds. */
export function latinScore(line, item) {
  const wanted = normalizeLatin(line.nameLatin || '');
  if (!wanted) return 0;
  const { latin } = latinOf(item);
  if (!latin.length) return 0;
  let best = 0;
  // A strength is the same strength whether it is written 75MG or 75: the
  // catalogue drops the unit, the invoice prints it.
  const bare = (token) => token.replace(/^(\d+(?:\.\d+)?)(mg|g|ml|mcg|%)$/, '$1');
  for (const name of latin) {
    if (!name) continue;
    if (name === wanted) { best = 1; continue; }
    const a = new Set(wanted.split(' ').map(bare));
    const b = new Set(name.split(' ').map(bare));
    let shared = 0;
    for (const token of a) if (b.has(token)) shared++;
    // Every word of one name inside the other: «HIPAMAX 20CAP» and «HIPAMAX
    // PLUS 20CAP» are the same box, and the extra word is the catalogue's.
    if (shared === Math.min(a.size, b.size)) {
      best = Math.max(best, 0.95);
      continue;
    }
    const overlap = shared / Math.max(a.size, b.size);
    const close = similarity(wanted, name);
    best = Math.max(best, overlap * 0.97, close * 0.9);
  }
  return Math.min(best, 1);
}

const namesCache = new WeakMap();

/** The catalogue's names, normalized once per item. A shop with twenty
 *  thousand items and a sixteen-line invoice would otherwise fold the same
 *  Arabic a million times, and the reading takes longer than the model. */
function namesOf(item) {
  const ar = latinOf(item).ar;
  // The names the shop calls this item itself: the Arabic it printed on its own
  // supplier invoices and the Arabic the catalogue already held. They are
  // compared exactly like the catalogue's own name, so «تالوينت» finds
  // «دلتافيت» the same way «دايفوكستارد» finds «دابوكستارد».
  return item.aliasNames && item.aliasNames.length ? ar.concat(item.aliasNames) : ar;
}

/** Every item, with the names the shop uses for it attached. A name belongs to
 *  one item here: a name that points at two items is not evidence for either,
 *  so it is dropped rather than left to break a tie. */
function withAliasNames(catalog, aliases) {
  if (!aliases || !aliases.size) return catalog;
  const byItem = new Map();
  for (const [key, rows] of aliases) {
    const ids = [...new Set(rows.map((row) => String(row.itemId)))];
    if (ids.length !== 1) continue;
    // A made-up name is only usable when it says more than the brand: a bare
    // «اتور» fits every strength of that brand and would quietly pull a line
    // away from the row that actually matched it.
    const made = rows.every((row) => row.source === 'generated');
    if (made && key.split(' ').length < 2) continue;
    const list = byItem.get(ids[0]) || [];
    list.push(key);
    byItem.set(ids[0], list);
  }
  if (!byItem.size) return catalog;
  for (const item of catalog) {
    const names = byItem.get(String(item.id));
    if (names && names.length) item.aliasNames = names;
  }
  return catalog;
}

/** The two readings of the same line: the name column cropped and enlarged, and
 *  the whole page. The crop reads the brand right; the page keeps the dose and
 *  the shape. A line uses whichever of them carries the evidence. */
export function lineNames(line) {
  return [line?.name, line?.nameAlt].map((name) => String(name || '').trim()).filter(Boolean);
}

export function scoreItem(line, item) {
  const barcode = String(line.barcode || '').trim();
  const codes = [item.barcode, ...(item.barcodes || [])].filter(Boolean).map(String);
  if (barcode && codes.includes(barcode)) return { score: 1, by: 'barcode' };
  const repaired = barcodeRepairs(barcode).find((code) => codes.includes(code));
  if (repaired) return { score: 1, by: 'barcode' };

  const wanted = normalizeAr(line.name);
  if (!wanted) return { score: 0, by: 'none' };
  const names = namesOf(item);
  let best = 0;
  for (const name of names) {
    if (!name) continue;
    for (const wanted of [normalizeAr(line.name), normalizeAr(line.nameAlt || '')].filter(Boolean)) {
    if (name === wanted) best = Math.max(best, 1);
    else if (name.startsWith(wanted) || wanted.startsWith(name)) best = Math.max(best, 0.9);
    else {
      // Token overlap first: «اوجمنتين 1 جم» against «اوجمنتين 1 جم 16 قرص».
      // Two names that share no word at all are not worth an edit distance:
      // that comparison is the expensive one and it never scores above 0.35.
      const a = new Set(wanted.split(' '));
      const b = new Set(name.split(' '));
      let shared = 0;
      for (const token of a) if (b.has(token)) shared++;
      if (shared === 0) continue;
      const overlap = shared / Math.max(a.size, b.size);
      best = Math.max(best, overlap * 0.95, similarity(wanted, name) * 0.85);
    }
    }
  }
  return { score: Math.min(best, 0.99), by: best >= 0.9 ? 'name' : 'fuzzy' };
}

/** The words in a name that are not the dose and not the shape: the brand
 *  word, which is what a pharmacist says when he names the item. */
const GENERIC_WORDS = new Set([
  'كريم', 'قرص', 'كبسول', 'امبول', 'نقط', 'كيس', 'لبوس', 'فوار', 'مرهم', 'جل',
  'شامبو', 'سبراي', 'غسول', 'لوشن', 'مجم', 'جم', 'مل', 'كبير', 'صغير', 'وسط',
  'سج', 'شريط', 'شرائط', 'اقراص', 'اقماع', 'قطرات', 'ملين', 'ممتد', 'المفعول',
  'فورت', 'بلس', 'plus', 'forte', 'creme', 'cream', 'tab', 'tabs', 'caps',
]);

function brandWords(text) {
  return normalizeAr(text)
    .split(' ')
    .filter((word) => word.length >= 4 && !/^\d/.test(word) && !GENERIC_WORDS.has(word));
}

/** How close the brand word he read is to a brand word in the catalogue row.
 *  «دايفوكستارد» against «دابوكستارد» is two letters apart and is the same
 *  medicine; the price band has already narrowed what could be this line. */
export function brandScore(line, item) {
  const read = [...new Set(lineNames(line).flatMap((name) => brandWords(name)))];
  if (!read.length) return 0;
  let best = 0;
  for (const name of namesOf(item)) {
    for (const word of brandWords(name)) {
      for (const mine of read) {
        if (mine === word) return 1;
        // What a photograph loses first is the beginning or the end of a name:
        // «هيستام» for LEVOHISTAM, «بيكرلاكسن» for PICOLAX. A brand word that
        // sits inside the catalogue's word — or holds it — is the same brand.
        if (mine.length >= 5 && word.length >= 5 && (word.includes(mine) || mine.includes(word))) {
          best = Math.max(best, 0.82);
          continue;
        }
        best = Math.max(best, similarity(mine, word));
      }
    }
  }
  return best;
}

/** The doses in a name: `60mg`, `30g`, `15ml`, `1%`. */
function doses(text) {
  const raw = String(text || '').toLowerCase().replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
  const found = new Set();
  const pattern = /(\d+(?:\.\d+)?)\s*(%|mcg|mg|ملجم|مجم|امج|كجم|كيلو|جم|جرام|مل|ml|kg|g)/g;
  let m;
  while ((m = pattern.exec(raw)) !== null) {
    const number = Number(m[1]);
    const unit = m[2];
    if (unit === '%') { found.add(`${number}%`); continue; }
    if (unit === 'mg' || unit === 'مجم' || unit === 'ملجم' || unit === 'امج') { found.add(`${number}mg`); continue; }
    if (unit === 'mcg') { found.add(`${number}mcg`); continue; }
    if (unit === 'ml' || unit === 'مل') { found.add(`${number}ml`); continue; }
    if (unit === 'كجم' || unit === 'كيلو' || unit === 'kg') { found.add(`${number * 1000}g`); continue; }
    found.add(`${number}g`);
  }
  return found;
}

/** Does the catalogue row carry a dose the line also carries? A photograph
 *  loses the small print first, so a missing dose is not a disagreement — but
 *  two different doses are, and they are what stops a same-brand, same-price
 *  item of another strength being written into his books. */
export function doseAgrees(line, item) {
  const read = new Set(lineNames(line).flatMap((name) => [...doses(name)]));
  if (!read.size) return true;
  for (const name of namesOf(item)) {
    const theirs = doses(name);
    if (!theirs.size) continue;
    for (const dose of read) if (theirs.has(dose)) return true;
  }
  // The catalogue often writes the strength without its unit — «DICLAC 75 30
  // TAB» is 75mg — while the invoice prints «٧٥ مجم». A bare number that is
  // not the pack count is that strength.
  for (const name of namesOf(item)) {
    const tokens = name.split(' ');
    for (let i = 0; i < tokens.length; i++) {
      const number = tokens[i];
      if (!/^\d+(?:\.\d+)?$/.test(number)) continue;
      const after = tokens[i + 1] || '';
      if (COUNT_FORMS.has(after)) continue;
      for (const dose of read) {
        if (dose.startsWith(`${number}`) && /^(mg|g|ml|mcg|%)/.test(dose.slice(number.length))) return true;
      }
    }
  }
  for (const name of namesOf(item)) if (doses(name).size) return false;
  return true;
}

/** The words that follow a number when the number is how many are in the box:
 *  «١٢ اقراص», «20CAP». A dose is a number too — «٧٥ مجم» — and it is not this. */
const COUNT_FORMS = new Set([
  'قرص', 'اقراص', 'كبسول', 'كبسوله', 'كبسولات', 'امبول', 'امبولات', 'كيس', 'اكياس',
  'لبوس', 'اقماع', 'شريط', 'شرائط', 'نقط', 'قطره', 'قطرات', 'فوار', 'فيال', 'فيالات',
  'tab', 'cap', 'supp', 'amp', 'vial', 'sachet',
]);

/** How many are in the box, as the name says it. Empty when it says nothing:
 *  a photograph loses the small print first, so a count that is not printed is
 *  not a disagreement. */
export function packCounts(text) {
  const tokens = `${normalizeAr(text)} ${normalizeLatin(text)}`.split(' ').filter(Boolean);
  const counts = new Set();
  // «دلتافيت ب ١٢» is the vitamin, not twelve tablets: a number the letter
  // before it owns is part of the brand.
  const BRAND_LETTERS = new Set(['ب', 'b', 'فيتامين', 'vitamin']);
  for (let i = 0; i < tokens.length - 1; i++) {
    if (!/^\d+$/.test(tokens[i]) || !COUNT_FORMS.has(tokens[i + 1])) continue;
    if (i > 0 && BRAND_LETTERS.has(tokens[i - 1])) continue;
    counts.add(Number(tokens[i]));
  }
  return counts;
}

/** Does the box hold as many as the line says it does? «سيالونج ٢ اقراص» and a
 *  catalogue row of four tablets are the same brand at the same price and are
 *  not the same box, and that is exactly how a wrong item reaches his books. */
export function packsAgree(line, item) {
  const read = new Set(lineNames(line).flatMap((name) => [...packCounts(name)]));
  for (const count of packCounts(line.nameLatin || '')) read.add(count);
  if (!read.size) return true;
  let theySaySomething = false;
  for (const counts of latinOf(item).counts) {
    if (!counts.size) continue;
    theySaySomething = true;
    for (const count of read) if (counts.has(count)) return true;
  }
  return !theySaySomething;
}

/** The names to look a line up by: what he read in Latin, then in Arabic,
 *  folded exactly the way they were folded when the shop's dictionary was
 *  written. */
export function aliasKeys(line) {
  const keys = [];
  const latin = normalizeLatin(line?.nameLatin || '');
  if (latin) keys.push(latin);
  const ar = normalizeAr(line?.name || '');
  if (ar) keys.push(ar);
  return [...new Set(keys)];
}

/** What the shop's own dictionary says this name is. A `learned` name — one he
 *  picked himself — beats a `generated` one. A name bound to more than one item
 *  is not an answer at all: it is a shortlist, and he chooses. */
export function aliasHit(line, aliases) {
  if (!aliases || !aliases.size) return null;
  for (const key of aliasKeys(line)) {
    const rows = aliases.get(key);
    if (!rows || !rows.length) continue;
    const learned = rows.filter((row) => row.source === 'learned');
    const use = learned.length ? learned : rows;
    return {
      ids: [...new Set(use.map((row) => String(row.itemId)))],
      source: learned.length ? 'learned' : (use[0].source || 'generated'),
    };
  }
  return null;
}

function asCandidate(item, score, by) {
  return {
    id: item.id,
    name: item.name,
    nameAr: item.nameAr ?? null,
    packs: item.parts ?? null,
    cost: item.costPrice ?? null,
    sales: item.salesPrice ?? null,
    score: Number(score.toFixed(3)),
    by,
  };
}

/** The decision for one line, and the reason for it.
 *  matched   - one item is certain (barcode, or a name far ahead of the rest)
 *  candidates- a short list worth showing, none of them certain
 *  unsure    - nothing close: he picks, and the line never guesses */
export function decide(line, catalog, { limit = 3, aliases = null } = {}) {
  // The shop's own dictionary answers first, before any guessing: this is the
  // name he uses for this item, and it was learned from him or made once for
  // the whole catalogue. One item is an answer; several are a shortlist.
  const known = aliasHit(line, aliases);
  if (known && known.ids.length === 1) {
    const item = catalog.find((row) => String(row.id) === known.ids[0]);
    if (item) {
      // A name he taught himself is his own word and settles the line. A name
      // made up for the catalogue is a guess like any other, so it still has
      // to survive the one check that is printed on the invoice: the price.
      const price = Number(line.cost);
      const sales = Number(item.salesPrice);
      const priced = price > 0 && sales > 0;
      const agrees = !priced || Math.abs(sales - price) <= Math.max(price * 0.01, 0.05);
      if (known.source === 'learned' || agrees) {
        const one = asCandidate(item, 1, 'alias');
        return { status: 'matched', item: one, candidates: [one], score: 1 };
      }
      // The name fits but the money does not: that is not a shortlist, it is a
      // reason to keep reading the catalogue with this name attached.
    }
  }
  // A name two items answer to is not an answer on its own. It is also not a
  // reason to stop looking: the rest of the catalogue is read as usual, and a
  // row that fits the line outright still wins. Only when the line really does
  // come down to those items does he choose between them.
  let boundIds = known && known.ids.length > 1 ? new Set(known.ids) : null;
  if (boundIds) {
    // Two items answer to that name, but only one of them costs what the line
    // says it costs: the price printed on the invoice is what tells the two
    // strengths of the same brand apart, and it is enough to settle the line.
    const price = Number(line.cost);
    const atPrice = price > 0
      ? catalog.filter((row) => {
        if (!boundIds.has(String(row.id))) return false;
        const sales = Number(row.salesPrice);
        return sales > 0 && Math.abs(sales - price) <= Math.max(price * 0.01, 0.05);
      })
      : [];
    if (atPrice.length === 1) {
      const one = asCandidate(atPrice[0], 1, 'alias');
      return { status: 'matched', item: one, candidates: [one], score: 1 };
    }
  }
  // The unit price he is reading is سعر الجمهور, the same number his own
  // catalogue carries for that item. So the price narrows a twenty-thousand
  // item catalogue to the handful of items that can possibly be this line,
  // and the name only has to choose between them.
  const band = priceBand(line, catalog);
  const pool = band.length ? band : catalog;
  const scored = pool
    .map((item) => {
      let score = scoreItem(line, item);
      // Inside the price band the brand word is the evidence that matters: the
      // rest of the printed name is the dose and the shape, and those are the
      // parts a photograph loses first.
      // Only when the printed name is too mangled to compare as a name: a row
      // whose full name matches must never be outranked by a brand word.
      const latin = latinScore(line, item);
      if (latin > score.score) score = { score: latin, by: 'latin' };
      if (band.length && score.by !== 'barcode' && score.score < 0.95) {
        const brand = brandScore(line, item);
        if (brand >= 0.75) score = { score: Math.min(brand, 0.95), by: 'brand' };
      }
      // A barcode is the box itself and needs no agreement. A name that says
      // twelve tablets never confirms a row of twenty, however close the brand
      // word is: it stays a candidate for him to pick from.
      if (score.by !== 'barcode' && !packsAgree(line, item)) {
        return { item, score: Math.min(score.score, 0.5), by: score.by };
      }
      return { item, score: score.score, by: score.by };
    })
    .sort((a, b) => b.score - a.score);
  const strong = scored.filter((row) => row.score > 0.35);
  // Nothing looks like the name and nothing in the catalogue carries that
  // price: there is nothing honest to offer him.
  if (!strong.length && !band.length) {
    return { status: 'unsure', item: null, candidates: [], score: 0 };
  }
  const ranked = strong.length ? strong : scored;
  if (ranked.length === 0) return { status: 'unsure', item: null, candidates: [], score: 0 };
  const [first, second] = ranked;
  const margin = first.score - (second ? second.score : 0);
  const onlyOneAtThisPrice = band.length === 1 && ranked[0].item === band[0];
  // A brand word is strong evidence, not proof: it only decides a line when
  // the row carries the same dose and no other row is close behind it.
  const byBrand = first.by === 'brand';
  const certain = (onlyOneAtThisPrice && first.score >= 0.6) ||
    (byBrand && band.length > 0 && first.score >= 0.8 && margin >= 0.05 &&
      doseAgrees(line, first.item)) ||
    (!byBrand && first.score >= 0.99) ||
    (!byBrand && first.score >= 0.92 && margin >= 0.06);
  const candidates = ranked.slice(0, limit).map((row) => ({
    id: row.item.id,
    name: row.item.name,
    nameAr: row.item.nameAr ?? null,
    packs: row.item.parts ?? null,
    cost: row.item.costPrice ?? null,
    sales: row.item.salesPrice ?? null,
    score: Number(row.score.toFixed(3)),
    by: onlyOneAtThisPrice && row === ranked[0] ? 'price' : row.by,
  }));
  const shortlistOf = (rows) => rows.slice(0, limit).map((row) => asCandidate(row.item, row.score, row.by));
  if (certain && boundIds && boundIds.has(String(first.item.id))) {
    return {
      status: 'candidates',
      item: null,
      candidates: shortlistOf(ranked.filter((row) => boundIds.has(String(row.item.id)))),
      score: first.score,
    };
  }
  if (certain) {
    return { status: 'matched', item: candidates[0], candidates, score: first.score };
  }
  if (boundIds) {
    const bound = ranked.filter((row) => boundIds.has(String(row.item.id)));
    if (bound.length) return { status: 'candidates', item: null, candidates: shortlistOf(bound), score: first.score };
  }
  return { status: 'candidates', item: null, candidates, score: first.score };
}

/** The catalogue rows whose public price is the price on the line, within a
 *  percent: the same box, priced the same. */
export function priceBand(line, catalog) {
  const price = Number(line.cost);
  if (!price || price <= 0) return [];
  const slack = Math.max(price * 0.01, 0.05);
  return catalog.filter((item) => {
    const sales = Number(item.salesPrice);
    return sales > 0 && Math.abs(sales - price) <= slack;
  });
}

/** The whole invoice: what each line says, and what it most likely is. */
/** Does the line's own money add up? price × boxes, less the percent, has to
 *  be the total printed beside it. A reader that slides one column across turns
 *  34% into 34 boxes and the arithmetic stops tying, which is exactly the
 *  signal we want before anything reaches his books. */
export function tiesUp(line) {
  if (!line.total || !line.cost || !line.packs) return null;
  const percent = Number(line.discount ?? 0);
  const expected = Math.round(line.cost * line.packs * (1 - percent / 100) * 100) / 100;
  return Math.abs(expected - line.total) <= 0.05;
}

export function matchInvoice(lines, catalog, options = {}) {
  const prepared = withAliasNames(catalog, options.aliases);
  return lines.map((line, index) => {
    const ties = tiesUp(line);
    const decided = decide(line, prepared, options);
    if (ties === false) {
      return { index, ...line, status: 'unsure', item: null, candidates: decided.candidates, score: 0 };
    }
    return { index, ...line, ...decided };
  });
}

// --- reading ------------------------------------------------------------

export const EXTRACT_PROMPT = `أنت تقرأ فاتورة مورد لصيدلية مصرية. أرجع JSON فقط بدون أي كلام.
الشكل: {"supplier": "اسم المورد كما هو مطبوع", "lines": [{"name": "اسم الصنف كما هو مطبوع بالعربي", "name_latin": "الاسم اللاتيني للصنف زي ما بيتكتب في كتالوجات الأدوية المصرية (مثال: HIPAMAX PLUS 20CAP)", "barcode": "الباركود أو الكود المطبوع جنب الصنف إن وجد", "packs": عدد العلب, "discount": نسبة الخصم, "expiry": "تاريخ الصلاحية", "cost": سعر الوحدة قبل الخصم, "total": الإجمالي المطبوع للسطر}]}
اقرأ رؤوس الأعمدة الأول، لأن ترتيبها بيختلف من فاتورة لفاتورة. في الغالب من اليمين: الصنف، الكمية (علب)، السعر، الخصم، الإجمالي، الصلاحية.
- cost = سعر الوحدة من عمود «السعر» قبل الخصم. مش الإجمالي ومش صافي الفاتورة.
- discount = نسبة الخصم من عمود «الخصم» كرقم (34 يعني 34%). لو الخانة فاضية أو شرطة يبقى null.
- packs = الكمية من عمود «الكمية» أو «علب».
- expiry = تاريخ الصلاحية زي ما هو مطبوع، حتى لو يوم/شهر/سنة.
- supplier = اسم الشركة المطبوع أعلى الفاتورة. مش أول صنف في الجدول.
- barcode = الكود المطبوع في عمود الكود جنب الصنف (زي 2625530 أو YJ695)، ولو مفيش يبقى null. رجّعه دايمًا لو مطبوع.
- name_latin مهم جدًا: اكتب الاسم اللاتيني للصنف حتى لو الفاتورة عربي. مثال: «هيباماكس بلس كبسول» → HIPAMAX PLUS CAP، «فولتارين امبلج ٢٥جم» → VOLTAREN 1% 25GM EMULGEL. اكتب البراند والشكل والجرعة.
- خانة الاسم نص عربي فقط، ممنوع تحط فيها رقم أو سعر.
تحقق قبل ما تكتب الرد: total لازم يساوي cost × packs ناقص discount. لو مش متساوي في سطر، اقرأ السطر ده تاني من الصورة، ولو لسه مش متساوي اكتب total اللي مطبوع زي ما هو — البرنامج بيعرف يكشف عدم الاتساق.
قواعد: لا تخترع سطراً غير موجود. لو خانة مش موجودة سيبها null. الأرقام أرقام لاتينية بدون فواصل. تاريخ الصلاحية زي ما هو مكتوب.`;

/** The names on their own, from a photograph of the name column only. The
 *  numbers come from the whole page; the names come from here, because a name
 *  read at a sixth of the screen is the one thing a photograph keeps losing. */
export const NAMES_PROMPT = `أنت تقرأ عمود أسماء الأصناف في فاتورة مورد لصيدلية مصرية، من فوق لتحت. أرجع JSON فقط بدون أي كلام.
الشكل: {"lines": [{"name": "الاسم العربي كما هو مطبوع", "name_latin": "الاسم اللاتيني زي ما بيتكتب في كتالوجات الأدوية المصرية"}]}
- سطر واحد لكل سطر في الصورة، بنفس الترتيب، ومن غير ما تنط أي سطر أو تخترع سطر.
- مفيش أرقام في الاسم. لو السطر مش مقروء خلي الاسم "".
- name_latin مهم: اكتب البراند والشكل والجرعة (مثال: HIPAMAX PLUS 20CAP).`;

/** The names the second reading found, in order. Nothing else is taken from it:
 *  the numbers keep coming from the whole page, which is what reads them right. */
export function cleanNames(raw) {
  const lines = Array.isArray(raw?.lines) ? raw.lines : (Array.isArray(raw) ? raw : []);
  return lines.map((line) => ({
    name: String(line?.name ?? '').trim(),
    nameLatin: String(line?.name_latin ?? '').trim(),
  }));
}

/** The three fields he can ask the reader to skip. The item and its price are
 *  never on this list: without them a line is not a line. */
export const OPTIONAL_FIELDS = {
  packs: 'عدد العلب',
  discount: 'نسبة الخصم',
  expiry: 'تاريخ الصلاحية',
};

/** The reading prompt, minus whatever he turned off before he took the photo:
 *  a field he does not want is not read, and comes back null. */
export function promptFor(fields) {
  const wanted = Array.isArray(fields) && fields.length
    ? Object.keys(OPTIONAL_FIELDS).filter((field) => fields.includes(field))
    : Object.keys(OPTIONAL_FIELDS);
  const skipped = Object.keys(OPTIONAL_FIELDS).filter((field) => !wanted.includes(field));
  if (!skipped.length) return EXTRACT_PROMPT;
  return `${EXTRACT_PROMPT}\nمتقرأش ${skipped.map((f) => OPTIONAL_FIELDS[f]).join(' و ')} خالص وخليها null، حتى لو مطبوعة في الفاتورة.`;
}

/** The whole answer the app draws: what the model read, what each line most
 *  likely is, and the supplier if it names one of the shop's own vendors.
 *  Nothing here decides anything for him: a line that is not certain comes
 *  back as candidates or unsure, and the screen makes him pick. */
export function buildInvoice(raw, { catalog = [], vendors = [], limit = 3, aliases = null } = {}) {
  const clean = cleanExtraction(raw);
  const lines = matchInvoice(clean.lines, catalog, { limit, aliases }).map((line) => ({
    index: line.index,
    name: line.name,
    nameAlt: line.nameAlt,
    nameLatin: line.nameLatin,
    barcode: line.barcode,
    packs: line.packs,
    discount: line.discount,
    expiry: line.expiry,
    cost: line.cost,
    status: line.status,
    item: line.item,
    candidates: line.candidates,
    score: line.score,
  }));
  const vendor = clean.supplier
    ? decide({ name: clean.supplier }, vendors, { limit })
    : { status: 'unsure', item: null, candidates: [], score: 0 };
  const count = (status) => lines.filter((line) => line.status === status).length;
  return {
    supplier: clean.supplier,
    vendor,
    lines,
    counts: {
      lines: lines.length,
      matched: count('matched'),
      candidates: count('candidates'),
      unsure: count('unsure'),
    },
  };
}

/** Pulls JSON out of whatever the model wrapped it in. The vision model hands
 *  back a string on one run and an already-parsed object on another, so both
 *  are a reading; anything else is not. */
export function readJson(text) {
  if (!text) return null;
  if (typeof text === 'object') return Array.isArray(text) ? null : text;
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    return JSON.parse(text.slice(start, end + 1));
  } catch {
    return null;
  }
}

/** The model's answer as lines this module can match, with the numbers and the
 *  expiry in the shape the app stores. A line with no name is dropped: it is
 *  not a line he can approve. */
export function cleanExtraction(raw) {
  const lines = Array.isArray(raw?.lines) ? raw.lines : [];
  return {
    supplier: typeof raw?.supplier === 'string' ? raw.supplier.trim() : '',
    lines: lines
      .map((line) => ({
        name: String(line?.name ?? '').trim(),
        nameAlt: String(line?.name_page ?? '').trim(),
        nameLatin: String(line?.name_latin ?? '').trim(),
        barcode: String(line?.barcode ?? '').trim(),
        packs: parseNumber(line?.packs),
        discount: parseNumber(line?.discount),
        expiry: parseExpiry(line?.expiry),
        cost: parseNumber(line?.cost),
        total: parseNumber(line?.total),
      }))
      .filter((line) => line.name.length > 1),
  };
}
