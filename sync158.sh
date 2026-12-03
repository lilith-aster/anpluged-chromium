#!/bin/bash
set -euo pipefail
ROOT=/home/lilith/Projects/anpluged-chromium
export PATH="$ROOT/depot_tools:$PATH" DEPOT_TOOLS_UPDATE=0
V=158.0.8127.107
cd "$ROOT/src"
echo "[$(date +%T)] fetch tag $V"
git fetch --depth 1 origin +refs/tags/$V:refs/tags/$V
git checkout -f $V
echo "[$(date +%T)] gclient sync"
cd "$ROOT"
gclient sync -D --no-history --nohooks -f --reset --jobs 16
echo "[$(date +%T)] runhooks"
gclient runhooks
echo "[$(date +%T)] DONE"
