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
  return out.trim().replace(/\s+/g, ' ');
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
const namesCache = new WeakMap();

/** The catalogue's names, normalized once per item. A shop with twenty
 *  thousand items and a sixteen-line invoice would otherwise fold the same
 *  Arabic a million times, and the reading takes longer than the model. */
function namesOf(item) {
  let names = namesCache.get(item);
  if (!names) {
    names = [item.name, item.nameAr, item.englishName].filter(Boolean).map(normalizeAr);
    namesCache.set(item, names);
  }
  return names;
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
  return { score: Math.min(best, 0.99), by: best >= 0.9 ? 'name' : 'fuzzy' };
}

/** The decision for one line, and the reason for it.
 *  matched   - one item is certain (barcode, or a name far ahead of the rest)
 *  candidates- a short list worth showing, none of them certain
 *  unsure    - nothing close: he picks, and the line never guesses */
export function decide(line, catalog, { limit = 3 } = {}) {
  const scored = catalog
    .map((item) => ({ item, ...scoreItem(line, item) }))
    .filter((row) => row.score > 0.35)
    .sort((a, b) => b.score - a.score);
  if (scored.length === 0) return { status: 'unsure', item: null, candidates: [], score: 0 };
  const [first, second] = scored;
  const margin = first.score - (second ? second.score : 0);
  const certain = first.score >= 0.99 ||
    (first.score >= 0.92 && margin >= 0.06);
  const candidates = scored.slice(0, limit).map((row) => ({
    id: row.item.id,
    name: row.item.name,
    nameAr: row.item.nameAr ?? null,
    packs: row.item.parts ?? null,
    cost: row.item.costPrice ?? null,
    sales: row.item.salesPrice ?? null,
    score: Number(row.score.toFixed(3)),
    by: row.by,
  }));
  if (certain) {
    return { status: 'matched', item: candidates[0], candidates, score: first.score };
  }
  return { status: 'candidates', item: null, candidates, score: first.score };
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

export function matchInvoice(lines, catalog) {
  return lines.map((line, index) => {
    const ties = tiesUp(line);
    const decided = decide(line, catalog);
    if (ties === false) {
      return { index, ...line, status: 'unsure', item: null, candidates: decided.candidates, score: 0 };
    }
    return { index, ...line, ...decided };
  });
}

// --- reading ------------------------------------------------------------

export const EXTRACT_PROMPT = `أنت تقرأ فاتورة مورد لصيدلية مصرية. أرجع JSON فقط بدون أي كلام.
الشكل: {"supplier": "اسم المورد كما هو مطبوع", "lines": [{"name": "اسم الصنف كما هو مطبوع", "barcode": "الباركود أو كود الصنف إن وجد", "packs": عدد العلب, "discount": نسبة الخصم, "expiry": "تاريخ الصلاحية", "cost": سعر الوحدة قبل الخصم, "total": الإجمالي المطبوع للسطر}]}
اقرأ رؤوس الأعمدة الأول، لأن ترتيبها بيختلف من فاتورة لفاتورة. في الغالب من اليمين: الصنف، الكمية (علب)، السعر، الخصم، الإجمالي، الصلاحية.
- cost = سعر الوحدة من عمود «السعر» قبل الخصم. مش الإجمالي ومش صافي الفاتورة.
- discount = نسبة الخصم من عمود «الخصم» كرقم (34 يعني 34%). لو الخانة فاضية أو شرطة يبقى null.
- packs = الكمية من عمود «الكمية» أو «علب».
- expiry = تاريخ الصلاحية زي ما هو مطبوع، حتى لو يوم/شهر/سنة.
- supplier = اسم الشركة المطبوع أعلى الفاتورة. مش أول صنف في الجدول.
- خانة الاسم نص عربي فقط، ممنوع تحط فيها رقم أو سعر.
تحقق قبل ما تكتب الرد: total لازم يساوي cost × packs ناقص discount. لو مش متساوي في سطر، اقرأ السطر ده تاني من الصورة، ولو لسه مش متساوي اكتب total اللي مطبوع زي ما هو — البرنامج بيعرف يكشف عدم الاتساق.
قواعد: لا تخترع سطراً غير موجود. لو خانة مش موجودة سيبها null. الأرقام أرقام لاتينية بدون فواصل. تاريخ الصلاحية زي ما هو مكتوب.`;

/** The whole answer the app draws: what the model read, what each line most
 *  likely is, and the supplier if it names one of the shop's own vendors.
 *  Nothing here decides anything for him: a line that is not certain comes
 *  back as candidates or unsure, and the screen makes him pick. */
export function buildInvoice(raw, { catalog = [], vendors = [], limit = 3 } = {}) {
  const clean = cleanExtraction(raw);
  const lines = matchInvoice(clean.lines, catalog).map((line) => ({
    index: line.index,
    name: line.name,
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
