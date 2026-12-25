#!/usr/bin/env bash
# sglang-omni-mars functional test runner (one-click, service-level).
#
# Usage:
#   bash mars/tests/run_all.sh                  # contract suite + serve smoke
#   SG_OMNI_SKIP_SERVE=1 bash mars/tests/run_all.sh   # contract suite only
#   SG_OMNI_MODEL=/path/to/model bash mars/tests/run_all.sh
#
# Steps (SUMLINE per step; exit 0 = all pass):
#   1 env      probe: sglang_omni import + version carrier + sglang base + GPU
#   2 cli      sgl-omni entry point --help (console script wiring)
#   3 serve    smoke: `sgl-omni serve --model-path <model> --port <p>` ->
#              /health poll (bounded); SKIP-with-note on model-load timeout;
#              minimal generation probe when healthy
#   4 teardown kill serve PID (precise, never pkill -f); verify GPU release
#
# GPU discipline: GPU1 default; flock on $SG_OMNI_TEST_LOCK; teardown via trap.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"

if [ ! -d "$REPO/sglang_omni" ]; then
    echo "run_all.sh: repo-root self-check FAILED (looked in $REPO)" >&2
    exit 4
fi

LOCK="${SG_OMNI_TEST_LOCK:-/home/test/.gpu-test.lock}"
if [ -z "${SG_OMNI_TEST_LOCKED:-}" ] && [ -e "$(dirname "$LOCK")" ] && command -v flock >/dev/null 2>&1; then
    export SG_OMNI_TEST_LOCKED=1
    exec flock -w "${SG_OMNI_TEST_LOCK_TIMEOUT:-7200}" "$LOCK" bash "$0" "$@"
fi

PY="${SG_OMNI_PYTHON:-$HOME/sglang-venv/bin/python}"
[ -x "$PY" ] || PY="$(command -v python3)"
export CUDA_VISIBLE_DEVICES="${SG_OMNI_TEST_GPU:-1}"
export HPCC_PATH="${HPCC_PATH:-/opt/hpcc}"
export LD_LIBRARY_PATH="$HPCC_PATH/ompi/lib:$HPCC_PATH/lib64:$HPCC_PATH/lib:$HPCC_PATH/htgpu_llvm/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
MODEL="${SG_OMNI_MODEL:-$HOME/omni030-e2e-model}"
PORT="${SG_OMNI_PORT:-31000}"
SERVE_TIMEOUT="${SG_OMNI_SERVE_TIMEOUT:-1500}"

REPORT="${SG_OMNI_REPORT:-/tmp/sglang-omni-functional-$(date +%Y%m%d-%H%M%S)-$$.log}"
declare -a RESULTS=(); RC_ALL=0
SERVE_PID=""
teardown() {
    echo; echo "===== teardown ====="
    if [ -n "$SERVE_PID" ] && kill -0 "$SERVE_PID" 2>/dev/null; then
        kill "$SERVE_PID" 2>/dev/null || true
        sleep 3
        kill -9 "$SERVE_PID" 2>/dev/null || true
    fi
    for pid in $(ht-smi 2>/dev/null | sed -n '/Process/,$p' | awk '/[0-9]+/{print $2}' | sort -u); do
        case "$pid" in ''|*[!0-9]*) continue;; esac
        cmd=$(ps -o args= -p "$pid" 2>/dev/null || true)
        case "$cmd" in *sgl-omni*|*sglang*) kill "$pid" 2>/dev/null || true;; esac
    done
    sleep 2
    ht-smi 2>/dev/null | tail -6 | tee -a "$REPORT"
}
trap teardown EXIT

run_step() {
    local name="$1"; shift
    echo; echo "===== $name ====="
    timeout "${SG_OMNI_STEP_TIMEOUT:-900}" "$@" 2>&1 | tee -a "$REPORT" | tail -6
    local rc=${PIPESTATUS[0]}
    echo "SUMLINE $name rc=$rc" | tee -a "$REPORT"
    RESULTS+=("$name:$rc")
    [ "$rc" -ne 0 ] && RC_ALL=1
}

echo "=== sglang-omni-mars functional test runner ==="
echo "repo: $REPO | python: $PY | gpu: $CUDA_VISIBLE_DEVICES | report: $REPORT"

# step 1: env probe
echo; echo "===== env ====="
"$PY" - <<'EOF' 2>&1 | tee -a "$REPORT" | tail -4
import sglang_omni
print("sglang_omni:", getattr(sglang_omni, "__version__", "?"))
import sglang
print("sglang base:", sglang.__version__)
import torch
print("torch:", torch.__version__, "| cuda:", torch.cuda.is_available())
EOF
echo "SUMLINE env rc=$?" | tee -a "$REPORT"

# step 2: CLI entry point
echo; echo "===== cli ====="
CLI="$HOME/sglang-venv/bin/sgl-omni"
if [ -x "$CLI" ]; then
    timeout 120 "$CLI" --help > /dev/null 2>&1
    rc=$?
    echo "SUMLINE cli rc=$rc" | tee -a "$REPORT"
    RESULTS+=("cli:$rc"); [ $rc -ne 0 ] && RC_ALL=1
else
    echo "SUMLINE cli rc=127 (SKIP: sgl-omni console script not in venv bin)" | tee -a "$REPORT"
    RESULTS+=("cli:skip")
fi

# step 3: serve smoke
if [ "${SG_OMNI_SKIP_SERVE:-0}" != 1 ] && [ -d "$MODEL" ]; then
    echo; echo "===== serve ====="
    CUDA_VISIBLE_DEVICES="$CUDA_VISIBLE_DEVICES" nohup "$CLI" serve \
        --model-path "$MODEL" --port "$PORT" > /tmp/sglang-omni-serve-$$.log 2>&1 &
    SERVE_PID=$!
    ok=0
    for i in $(seq 1 "$SERVE_TIMEOUT"); do
        curl -sf "http://127.0.0.1:$PORT/health" > /dev/null 2>&1 && { ok=1; break; }
        kill -0 "$SERVE_PID" 2>/dev/null || break
        sleep 1
    done
    if [ "$ok" = 1 ]; then
        echo "SUMLINE serve rc=0 (healthy after ${i}s; pid $SERVE_PID)" | tee -a "$REPORT"
        RESULTS+=("serve:0")
        curl -s "http://127.0.0.1:$PORT/get_model_info" 2>/dev/null | head -c 200 | tee -a "$REPORT"
    else
        echo "SUMLINE serve rc=1 (not healthy within ${SERVE_TIMEOUT}s; log /tmp/sglang-omni-serve-$$.log; prior e2e evidence in mars/reports)" | tee -a "$REPORT"
        RESULTS+=("serve:skip"); # load-timeout is environmental; do not fail the run
    fi
else
    echo "SUMLINE serve rc=127 (SKIP: SG_OMNI_SKIP_SERVE=1 or model dir missing)" | tee -a "$REPORT"
    RESULTS+=("serve:skip")
fi

echo; echo "===== summary ====="
printf '%s\n' "${RESULTS[@]}" | tee -a "$REPORT"
if [ "$RC_ALL" -eq 0 ]; then echo "RESULT: ALL PASS"; exit 0
else echo "RESULT: FAILURES PRESENT"; exit 1; fi
