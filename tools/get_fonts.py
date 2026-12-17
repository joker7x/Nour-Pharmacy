import urllib.request, re, os
from fontTools.ttLib import TTFont
from fontTools.merge import Merger

base = '/downloads/pharmacy-app/app/assets/fonts'
names = {'400': 'Regular', '500': 'Medium', '600': 'SemiBold', '700': 'Bold'}
PAT = re.compile(r"src: url\(([^)]+)\)")


def fetch(weight, subset):
    url = ('https://fonts.googleapis.com/css?family=IBM+Plex+Sans+Arabic:%s'
           '&subset=%s' % (weight, subset))
    css = urllib.request.urlopen(url, timeout=30).read().decode()
    m = PAT.search(css)
    if not m:
        return None, 'no-face'
    data = urllib.request.urlopen(m.group(1), timeout=40).read()
    if data[:4] != bytes([0, 1, 0, 0]):
        return None, 'bad-magic ' + data[:4].hex()
    p = '/tmp/f-%s-%s.ttf' % (weight, subset)
    open(p, 'wb').write(data)
    return p, 'ok %d' % len(data)


for w, name in names.items():
    parts = []
    for subset in ('arabic', 'latin'):
        p, note = fetch(w, subset)
        print(name, subset, note)
        if p:
            parts.append(p)
    if len(parts) == 2:
        try:
            merged = Merger().merge([TTFont(p) for p in parts])
            dest = os.path.join(base, 'IBMPlexSansArabic-%s.ttf' % name)
            merged.save(dest)
            cm = TTFont(dest).getBestCmap()
            print(name, 'saved', os.path.getsize(dest),
                  'arabic' if ord('ا') in cm else 'NO-ARABIC',
                  'digits' if ord('0') in cm else 'NO-DIGITS', len(cm))
        except Exception as e:
            print(name, 'merge failed', str(e)[:120])
    elif len(parts) == 1:
        dest = os.path.join(base, 'IBMPlexSansArabic-%s.ttf' % name)
        open(dest, 'wb').write(open(parts[0], 'rb').read())
        cm = TTFont(dest).getBestCmap()
        print(name, 'single', os.path.getsize(dest),
              'arabic' if ord('ا') in cm else 'NO-ARABIC', len(cm))
