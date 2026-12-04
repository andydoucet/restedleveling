#!/usr/bin/env bash
# The timeline's renders (1.4.2, ILL-1299 follow-up): scene_NN_<name>.png from tools/sim/timeline/NN_<name>.lua, in
# wow-ui-sim with the real addon (see tools/render.sh: sandboxed copies only; exits non-zero on any Lua error from our
# addon). Cases t142 (Andy's 1.4.1 timeline screenshot), t142two (two characters) and t142cap (past the 12-day cap).
#   tools/render_timeline.sh <outdir> [scene-filter]
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:?usage: tools/render_timeline.sh <outdir> [filter]}
mkdir -p "$OUT"
rm -f "$OUT"/scene_*.png "$OUT"/*.log
RL_SCENES="$ROOT/tools/sim/timeline" RL_MAX_SCENES=8 exec "$ROOT/tools/render.sh" "$OUT" "${2:-}"
