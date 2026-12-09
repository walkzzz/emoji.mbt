#!/usr/bin/env bash
# local_ci.sh — 本地 CI（与 .github/workflows/ci.yml 的 jobs 对齐，含形式化证明）
# 用法：bash scripts/local_ci.sh [--quick]
#   --quick  跳过变异矩阵（慢项），其余与 CI 相同（prove 仍执行）
set -u
FAIL=0
cd "$(dirname "$0")/.." || exit 1   # 仓根（模块根）

step() { echo ""; echo "=== $1 ==="; }
run()  { echo "> $*"; "$@" || { echo "FAILED: $*"; FAIL=1; }; }

step "fmt：moon fmt --check"
run moon fmt --check
# standalone .mbtx 排版随工具链版本变化：只检查包内 .mbt（GAP-9）

step "check --deny-warn --target all"
run moon check --deny-warn --target all

step "test 四目标（native / js / wasm / wasm-gc）"
for t in native js wasm wasm-gc; do
  run moon test --target $t
done

step "contract：mbti 漂移检查"
moon info >/dev/null 2>&1
git diff --exit-code -- '*.mbti' || { echo "FAILED: mbti drift（运行 moon info 并提交）"; FAIL=1; }

step "metrics：状态向量 + 覆盖率 + 变更覆盖 + Flaky 门禁"
run node scripts/metrics.mjs --check --repeat 2 --base HEAD

step "ledger：缺陷台账闭环"
run node scripts/check_ledger.mjs

step "data：vendor crate 解包 + 生成器复现（crate → gen → fmt → diff）"
if node scripts/extract_upstream.mjs \
   && moon run data/gen.mbtx >/dev/null 2>&1 \
   && moon fmt >/dev/null 2>&1; then
  git diff --exit-code -- data/emoji_data.mbt data/index_data.mbt \
    || { echo "FAILED: 数据表与生成器输出不一致（勿手改生成物）"; FAIL=1; }
else
  echo "FAILED: 数据管线（extract_upstream / gen.mbtx / moon fmt）"
  FAIL=1
fi

step "prove：moon prove（WSL 通道——Windows 本地有 \\\\? mkdir bug）"
WSL_DIR="${WSL_DIR:-/mnt/e/AA_WP/forMoonHankson/emoji.mbt}"
if command -v wsl >/dev/null 2>&1; then
  wsl -e bash -c "cd '$WSL_DIR' && ~/.moon/bin/moon prove" || { echo "FAILED: moon prove"; FAIL=1; }
else
  echo "WARN: 未检测到 wsl——prove 无法执行（Windows 本地有平台 bug）；可用 WSL_DIR 指定"
fi

if [ "${1:-}" != "--quick" ]; then
  step "mutation：变异矩阵（慢，--quick 跳过）"
  run moon run scripts/mutation_test.mbtx
fi

echo ""
if [ "$FAIL" -ne 0 ]; then
  echo "LOCAL CI FAILED"
  exit 1
fi
echo "LOCAL CI OK"