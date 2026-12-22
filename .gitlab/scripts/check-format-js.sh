#!/usr/bin/env bash
# Prettier over the files of upstream's script format-js that differ from the upstream commit the
# fork stands on (CUSTOM.md, Upstream updates).
set -euo pipefail
cd "$(dirname "$0")/../.."

# That commit is the target of the newest sync merge.
upstream=$(git log -1 --topo-order --merges --grep='^Intake-Target: ' --format='%(trailers:key=Intake-Target,valueonly,separator=)')
: "${upstream:?no sync merge found: the check needs the full history}"

echo "Prettier over the files that differ from upstream's ${upstream:0:8}"
git diff -z --name-only --diff-filter=d "$upstream" -- ':(glob)src/**/*.'{js,ts,tsx} ':(glob)FabricExample/**/*.'{js,ts,tsx} ':(glob)apps/**/*.'{js,ts,tsx} |
  xargs -0 -r yarn prettier --check
