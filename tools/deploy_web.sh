#!/usr/bin/env bash
# Builds the browser demo and puts it up, or refuses.
#
# Order matters: build, then take his data out of the bundle, then check that
# it really is gone, then publish. If the check fails nothing is published.
set -euo pipefail
cd "$(dirname "$0")/.."
site="${SITE:-nour-pharmacy-test.surge.sh}"
source /downloads/toolchain/env.sh
(cd app && flutter build web --release)
rm -f app/build/web/assets/assets/catalog_v5.json \
      app/build/web/assets/assets/pharmafly-history-v2.tsv.gz \
      app/build/web/assets/assets/pharmacy-base.sqlite.gz
tools/check_web_bundle.sh app/build/web
grep -q '"version"' app/build/web/version.json
echo "version.json: $(cat app/build/web/version.json)"
(cd app && npx --yes surge build/web "$site")
