#!/bin/bash
# Build lean4export for families/107-exact phase 2 (PLAN.md, amendment 2026-11-29 b).
# Source: official leanprover/lean4export at tag v4.34.0 (076e8e57...), unmodified,
# except that lean-toolchain is set to v4.34.1 -- the toolchain upstream
# openai/math pins -- so that it can read the project's v4.34.1 .olean files.
set -euo pipefail
export PATH=$HOME/.elan/bin:$PATH
export http_proxy=http://127.0.0.1:7897 https_proxy=http://127.0.0.1:7897
T=~/dev/runs/107-exact/tools
mkdir -p "$T" && cd "$T"
[ -d lean4export ] || git -c http.version=HTTP/1.1 clone -q https://github.com/leanprover/lean4export
cd lean4export
git checkout -q v4.34.0
test "$(git rev-parse HEAD)" = 076e8e57707e813375e8f9da8bf989799ace9680
echo "before: $(cat lean-toolchain)"
echo "leanprover/lean4:v4.34.1" > lean-toolchain
echo "--- the only change to the checkout:"
git diff
lake build 2>&1 | tail -5
ls -la .lake/build/bin/lean4export
echo "BUILD_LEAN4EXPORT_DONE"
