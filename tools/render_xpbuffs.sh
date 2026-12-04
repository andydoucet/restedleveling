#!/usr/bin/env bash
# The 1.5 XP buff and timeline-polish renders (ILL-1299 follow-up): scene_NN_<name>.png from tools/sim/xpbuffs, in
# wow-ui-sim with the real addon (see tools/render.sh). Fixture case x150: the t142 roster, whose timeline runs from
# Tue 24 Nov into December, plus XP buff auras the scenes put on (RLBuffs / RLXP in tools/sim/fixture/Fixture.lua).
#   tools/render_xpbuffs.sh <outdir> [scene-filter]
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:?usage: tools/render_xpbuffs.sh <outdir> [filter]}
mkdir -p "$OUT"
rm -f "$OUT"/scene_*.png "$OUT"/*.log
RL_SCENES="$ROOT/tools/sim/xpbuffs" RL_MAX_SCENES=8 exec "$ROOT/tools/render.sh" "$OUT" "${2:-}"
