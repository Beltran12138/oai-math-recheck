#!/bin/bash
# Phase 2 for families/107-exact (PLAN.md §3 P1-P3, amendment b).
set -uo pipefail
R=~/dev/oai-math-recheck; P=$R/.work/107-exact/proj; UP=$R/.work/107-exact/upstream/lean
W=~/dev/runs/107-exact; S=$W/cmp-proj; YT=~/dev/ym-recheck/tools
L=$R/families/107-exact/logs/phase2-$(date -u +%Y%m%dT%H%M%SZ); mkdir -p "$L"
exec > >(tee -a "$L/run.log") 2>&1
ts(){ date -u +%FT%TZ; }
echo "== $(ts) phase 2 start, logs in $L"
export PATH=$HOME/.elan/bin:$YT/bin:$PATH
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export COMPARATOR_LANDRUN=$YT/bin/landrun
export COMPARATOR_LEAN4EXPORT=$W/tools/lean4export/.lake/build/bin/lean4export
CMP=$YT/comparator/.lake/build/bin/comparator
echo "comparator $(git -C $YT/comparator rev-parse HEAD)"
echo "lean4export $(git -C $W/tools/lean4export rev-parse HEAD) toolchain=$(cat $W/tools/lean4export/lean-toolchain) dirty=$(git -C $W/tools/lean4export status --porcelain | tr '\n' ' ')"
echo "landrun $(sha256sum $COMPARATOR_LANDRUN | cut -c1-16)"

# fresh project: same sources, no .lake/build; packages hard-linked (no rebuild)
[ -e "$S" ] && { echo "ABORT: $S exists; move it aside first"; exit 7; }
mkdir -p "$S/.lake"
cp -a "$P/OAI" "$P/ComparatorChallenges" "$P/lakefile.toml" "$P/lake-manifest.json" "$P/lean-toolchain" "$S/"
cp -al "$P/.lake/packages" "$S/.lake/packages"
cp "$UP/ComparatorChallenges/MatrixExponent.json" "$S/comparator.json"
cd "$S"
[ -d .lake/build ] && { echo "ABORT: .lake/build exists before the sandboxed build"; exit 7; }
(cd "$UP" && find ComparatorChallenges/MatrixExponent.lean $(sed 's|\.|/|g; s|$|.lean|' ../closure.txt | grep '^OAI/') -type f | sort | xargs sha256sum) > "$L/sources.sha256"
sha256sum -c --quiet "$L/sources.sha256" && echo "sources == upstream @ pin: PASS ($(wc -l < $L/sources.sha256) files)" || { echo "sources FAIL"; exit 8; }
cat comparator.json

( while true; do
    a=$(for p in $(pgrep -f '(lean|lake|comparator)'); do awk '/RssAnon/{print $2}' /proc/$p/status 2>/dev/null; done | awk '{s+=$1} END{print s+0}')
    echo -e "$(ts)\t$a\t$(free -m | awk '/Mem:/{print $3}')"; sleep 30; done ) > "$L/mem.tsv" &
SAMPLER=$!

run_cmp(){ local t0=$(date +%s)
  systemd-run --user --wait --pipe --collect --unit=m107x-cmp-$1-$$ \
    --property=RestrictAddressFamilies=~AF_UNIX \
    -E PATH="$PATH" -E HOME="$HOME" -E COMPARATOR_LANDRUN -E COMPARATOR_LEAN4EXPORT \
    --working-directory "$S" -- bash -c "lake env $CMP $2" > "$L/cmp-$1.log" 2>&1
  local rc=$?; echo "CMP[$1] rc=$rc wall=$(( $(date +%s)-t0 ))s"
  tr '\r' '\n' < "$L/cmp-$1.log" | grep -v '^\s*$' | tail -12; return $rc; }

echo "== $(ts) P1 main Comparator (first compilation of the project, inside the sandbox)"
run_cmp main comparator.json; echo "P1 rc=$?"

echo "== $(ts) P3 control: Classical.choice removed from permitted_axioms"
python3 -I -c "import json;c=json.load(open('comparator.json'));c['permitted_axioms']=[a for a in c['permitted_axioms'] if a!='Classical.choice'];json.dump(c,open('$L/cfg-noaxiom.json','w'),indent=1)"
run_cmp ctlaxiom "$L/cfg-noaxiom.json"; echo "P3 rc=$? (expect nonzero + axiom diagnostic)"
grep -iE "axiom|Classical.choice" "$L/cmp-ctlaxiom.log" | head -5

echo "== $(ts) P2 control: square_exponent 9/4 -> 8/4 in the challenge only"
C=ComparatorChallenges/MatrixExponent.lean
cp $C "$L/MatrixExponent.lean.orig"
sed -i 's/^theorem square_exponent (F : Type\*) \[Field F\] : formalOmega F 1 1 1 = (9 : ℝ) \/ 4 := by$/theorem square_exponent (F : Type*) [Field F] : formalOmega F 1 1 1 = (8 : ℝ) \/ 4 := by/' $C
grep -n "theorem square_exponent" $C
cmp -s $C "$L/MatrixExponent.lean.orig" && echo "ABORT P2: sed changed nothing" || {
  run_cmp ctlstmt comparator.json; echo "P2 rc=$? (expect nonzero + statement mismatch)"
  grep -iE "mismatch|differ|match|statement" "$L/cmp-ctlstmt.log" | head -5; }
cp "$L/MatrixExponent.lean.orig" $C
sha256sum -c --quiet "$L/sources.sha256" && echo "challenge restored, sources PASS" || echo "RESTORE FAIL"

kill $SAMPLER 2>/dev/null
echo "peak RssAnon kB: $(cut -f2 "$L/mem.tsv" | sort -n | tail -1)"
echo "== $(ts) PHASE2_DONE"
