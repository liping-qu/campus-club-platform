#!/usr/bin/env bash
# 非 GUI 模式运行 JMeter 压测：先执行预热轮（消除 JIT 冷启动 3.7x 偏差），再跑正式轮并输出 HTML 报告。
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8090}"
THREADS="${THREADS:-32}"
LOOPS="${LOOPS:-188}" # 32 * 188 ≈ 6016 请求，与 bench/loadtest.js 口径对齐
LABEL="${1:-cache-on}"

RESULTS_DIR="$DIR/results/$LABEL"
REPORT_DIR="$DIR/report/$LABEL"
rm -rf "$RESULTS_DIR" "$REPORT_DIR"
mkdir -p "$RESULTS_DIR"

echo "[1/2] Warm-up run (discarded to avoid JVM JIT cold-start skew)..."
jmeter -n -t "$DIR/campus-club-loadtest.jmx" \
  -Jhost="$HOST" -Jport="$PORT" -Jthreads=16 -Jrampup=1 -Jloops=80 \
  -l "$RESULTS_DIR/warmup.jtl" >/dev/null

echo "[2/2] Formal run ($THREADS threads x $LOOPS loops) + HTML Dashboard..."
jmeter -n -t "$DIR/campus-club-loadtest.jmx" \
  -Jhost="$HOST" -Jport="$PORT" -Jthreads="$THREADS" -Jrampup=2 -Jloops="$LOOPS" \
  -l "$RESULTS_DIR/result.jtl" \
  -e -o "$REPORT_DIR"

echo "Done! HTML report: $REPORT_DIR/index.html"
