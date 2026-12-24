#!/usr/bin/env bash
# Fails loudly if his data is in a browser bundle.
#
# His catalog and his PharmaFly history are his shop's books. They belong
# inside the APK, where only his phone can read them. A web build is a public
# page: if either file reaches one, the build stops here instead of shipping.
set -euo pipefail
dir="${1:-app/build/web}"
bad=0
for name in catalog_v5.json pharmafly-history-v2.tsv.gz pharmacy-base.sqlite.gz; do
  hits="$(find "$dir" -name "$name" -print 2>/dev/null || true)"
  if [ -n "$hits" ]; then
    echo "REFUSING: his data is in the web bundle ($name):" >&2
    echo "$hits" >&2
    bad=1
  fi
done
# Anything large and json/tsv/gz under assets is his data by another name.
big="$(find "$dir" -type f -size +500k \( -name '*.json' -o -name '*.tsv' -o -name '*.gz' -o -name '*.sqlite' \) -print 2>/dev/null || true)"
if [ -n "$big" ]; then
  echo "REFUSING: large data files in the web bundle:" >&2
  echo "$big" >&2
  bad=1
fi
if [ "$bad" -ne 0 ]; then
  echo "check_web_bundle: FAILED" >&2
  exit 1
fi
echo "check_web_bundle: clean ($dir)"
