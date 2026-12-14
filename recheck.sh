#!/usr/bin/env bash
# Re-check one result family from openai/math from scratch.
#
#   ./recheck.sh <family-number>        # e.g. ./recheck.sh 325
#
# Reads families/<n>/family.conf, then:
#   1. sparse-checkouts just that family from openai/math at UPSTREAM_SHA
#   2. refuses to continue if the family imports anything outside Mathlib
#   3. generates a minimal lakefile  (upstream's requires ~30 external repos)
#   4. builds OpenAI's proof, then hands off to ./audit.sh
#
# This repository keeps no copy of OpenAI's files.  They are fetched from
# upstream at a pinned commit, so "are these really their files" is answered
# by a commit SHA rather than by trusting a vendored snapshot.

set -euo pipefail

UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/openai/math.git}"
# Precedence: UPSTREAM_SHA from the environment, else the family's own
# FAMILY_UPSTREAM_SHA (for families that only exist in a later upstream
# commit), else the commit every other family was checked at.
ENV_UPSTREAM_SHA="${UPSTREAM_SHA:-}"

REPO_ROOT="$PWD"
FAMILY_NUMBER="${1:-}"
if [ -z "$FAMILY_NUMBER" ]; then sed -n '2,15p' "$0" >&2; exit 64; fi

CONF="$REPO_ROOT/families/$FAMILY_NUMBER/family.conf"
[ -f "$CONF" ] || { echo "no config: $CONF" >&2; exit 64; }
# shellcheck source=/dev/null
. "$CONF"
UPSTREAM_SHA="${ENV_UPSTREAM_SHA:-${FAMILY_UPSTREAM_SHA:-adc7f1241b42e322a6451854ab7e4b4c146bf78a}}"
: "${FAMILY_DIR:?family.conf must set FAMILY_DIR}"

WORK="${WORK:-$REPO_ROOT/.work/$FAMILY_NUMBER}"
say() { printf '\n==> %s\n' "$*"; }

# ---------------------------------------------------------------- 1. fetch
say "fetching $FAMILY_DIR from openai/math @ ${UPSTREAM_SHA:0:12}"
UP="$WORK/upstream"
if [ ! -d "$UP/.git" ]; then
  mkdir -p "$UP"
  git -C "$UP" init -q
  git -C "$UP" remote add origin "$UPSTREAM_REPO"
  # Windows checkouts otherwise rewrite every line ending and every later
  # hash comparison becomes meaningless.
  git -C "$UP" config core.autocrlf false
  git -C "$UP" config core.eol lf
  git -C "$UP" config core.sparseCheckout true
  # Partial clone. Without this, sparse-checkout still downloads every blob in
  # the commit -- 780 MB to look at 392 KB of Lean. `blob:none` defers blobs
  # until checkout asks for them, and sparse-checkout means it asks for few.
  git -C "$UP" config remote.origin.promisor true
  git -C "$UP" config remote.origin.partialclonefilter blob:none
fi

# lean/docs/<n>.md is fetched on purpose: a family can carry several comparator
# files, and that page is the only place saying which holds the headline
# theorem.  Picking the first file you open is how you misread a family.
cat > "$UP/.git/info/sparse-checkout" <<EOF
/lean/$FAMILY_DIR/
$(for d in ${EXTRA_DIRS:-}; do echo "/lean/$d/"; done)
/lean/ComparatorChallenges/
/lean/lean-toolchain
/lean/lake-manifest.json
/lean/docs/
/lean/patches/
EOF

git -C "$UP" fetch -q --filter=blob:none --no-tags origin "$UPSTREAM_SHA"
git -C "$UP" checkout -q --detach FETCH_HEAD
GOT=$(git -C "$UP" rev-parse HEAD)
[ "$GOT" = "$UPSTREAM_SHA" ] || { echo "SHA mismatch: got $GOT" >&2; exit 1; }

SRC="$UP/lean"
[ -d "$SRC/$FAMILY_DIR" ] || { echo "no such family dir: $FAMILY_DIR" >&2; exit 1; }
NF=$(find "$SRC/$FAMILY_DIR" -name '*.lean' | wc -l | tr -d ' ')
NL=$(find "$SRC/$FAMILY_DIR" -name '*.lean' -exec cat {} + | wc -l | tr -d ' ')
echo "    $NF files, $NL lines"

# CLOSURE_ROOTS: build only the transitive import closure of these modules.
# For a directory shared by many results (SpectralBooks holds 840 files), the
# rest of the directory imports developments this family never uses.  Widens
# the sparse checkout until every OAI import resolves; fails if one does not.
if [ -n "${CLOSURE_ROOTS:-}" ]; then
  say "import closure of: $CLOSURE_ROOTS"
  python3 -I "$REPO_ROOT/tools/closure.py" "$UP" $CLOSURE_ROOTS | sed 's/^/    /'
  [ "${PIPESTATUS[0]}" = "0" ] || { echo "closure incomplete" >&2; exit 2; }
fi

# --------------------------------------------- 2. dependency admissibility
say "checking the family imports nothing beyond Mathlib"
# EXTRA_DIRS: other proof directories this family imports.  Their own imports
# are held to the same rule.  Declaring one is a visible statement that this
# family's proof is built partly from another family's development.
SELF_PREFIXES="${FAMILY_DIR//\//.}"
# EXTRA_REQUIRES: "<upstream manifest package>:<import root>" pairs for a
# non-Mathlib library the proof imports.  Each is pinned to the rev upstream's
# own manifest pins (step 3) and its import root is admitted here.  Gate B
# still follows every axiom through it, so the kernel remains the only judge;
# what a declaration changes is that the dependency is named, not hidden.
for r in ${EXTRA_REQUIRES:-}; do SELF_PREFIXES="$SELF_PREFIXES ${r#*:}"; done
DIRS="$SRC/$FAMILY_DIR"
for d in ${EXTRA_DIRS:-}; do
  [ -d "$SRC/$d" ] || { echo "no such extra dir: $d" >&2; exit 1; }
  SELF_PREFIXES="$SELF_PREFIXES ${d//\//.}"
  DIRS="$DIRS $SRC/$d"
done
# Lean's module system adds `public import`, `public meta import`, `import all`.
# Matching only '^import ' let those lines through unchecked (families 383/384).
IMPORT_RE='^\s*((public|private)\s+)?(meta\s+)?import\s'
if [ -n "${CLOSURE_ROOTS:-}" ]; then
  SCAN() { sed 's|\.|/|g; s|^|'"$SRC"'/|; s|$|.lean|' "$UP/closure.txt" | xargs grep -hE "$IMPORT_RE"; }
else
  SCAN() { find $DIRS -name '*.lean' -exec grep -hE "$IMPORT_RE" {} +; }
fi
# Strip the module-system keywords so `import all X` yields X, not "all".
BAD=$(SCAN \
      | sed -E 's/^\s*((public|private)\s+)?(meta\s+)?import\s+(all\s+)?//' \
      | awk '{print $1}' | sort -u \
      | grep -vE '^(Init|Lean|Std|Mathlib|Batteries|Aesop|Qq|Plausible|ImportGraph|LeanSearchClient|ProofWidgets)(\.|$)' \
      | awk -v P="$SELF_PREFIXES" 'BEGIN { n = split(P, p, " ") }
             { for (i = 1; i <= n; i++) if ($0 == p[i] || index($0, p[i] ".") == 1) next; print }' \
      || true)
if [ -n "$BAD" ]; then
  echo "    needs imports this harness does not provide:" >&2
  echo "$BAD" | sed 's/^/      /' >&2
  echo "    That is itself a finding -- report it, do not work around it." >&2
  exit 2
fi
if [ -n "${EXTRA_REQUIRES:-}" ]; then
  echo "    ok: Mathlib, plus declared: $EXTRA_REQUIRES"
else
  echo "    ok: Mathlib only"
fi

# ------------------------------------------------------- 3. project layout
say "assembling a minimal Lake project"
PROJ="$WORK/proj"
TOP="${FAMILY_DIR%%/*}"
rm -rf "$PROJ/$TOP" "$PROJ/ComparatorChallenges"
mkdir -p "$PROJ/$(dirname "$FAMILY_DIR")"
if [ -n "${CLOSURE_ROOTS:-}" ]; then
  for d in $FAMILY_DIR ${EXTRA_DIRS:-}; do
    [ "${d%%/*}" = "$TOP" ] || { echo "extra dir $d is outside $TOP/" >&2; exit 1; }
  done
  grep -v '^ComparatorChallenges\.' "$UP/closure.txt" | while read -r m; do
    f="${m//.//}.lean"
    case " $FAMILY_DIR ${EXTRA_DIRS:-} " in
      *" ${f%/*} "*|*" $(echo "$f" | cut -d/ -f1-3) "*) ;;
      *) echo "closure module $m is outside FAMILY_DIR/EXTRA_DIRS" >&2; exit 1 ;;
    esac
    mkdir -p "$PROJ/$(dirname "$f")"; cp "$SRC/$f" "$PROJ/$f"
  done || exit 1
  echo "    copied $(grep -vc '^ComparatorChallenges\.' "$UP/closure.txt") closure modules (not whole directories)"
else
cp -R "$SRC/$FAMILY_DIR" "$PROJ/$(dirname "$FAMILY_DIR")/"
for d in ${EXTRA_DIRS:-}; do
  [ "${d%%/*}" = "$TOP" ] || { echo "extra dir $d is outside $TOP/" >&2; exit 1; }
  mkdir -p "$PROJ/$(dirname "$d")"
  cp -R "$SRC/$d" "$PROJ/$(dirname "$d")/"
done
fi
# COPIED_FROM: a second challenge file whose definitions an audit file copies,
# e.g. to check that one proof development closes another one's statement.
for c in ${CHALLENGE:-} ${COPIED_FROM:-}; do
  mkdir -p "$PROJ/$(dirname "$c")"
  cp "$SRC/$c" "$PROJ/$c"
done
cp "$SRC/lean-toolchain" "$PROJ/lean-toolchain"
DOCS="${DOCS_NUMBER:-$FAMILY_NUMBER}"   # 325-hilbert reads docs/325.md
[ -f "$SRC/docs/$DOCS.md" ] && cp "$SRC/docs/$DOCS.md" "$PROJ/family-docs.md"

# Pin Mathlib to what upstream's own manifest pins, never to a guess of ours.
MATHLIB_REV=$(python3 -c "
import json,sys
for p in json.load(open('$SRC/lake-manifest.json'))['packages']:
    if p.get('name')=='mathlib':
        print(p['rev']); break
else: sys.exit('mathlib missing from upstream lake-manifest.json')")
echo "    mathlib -> ${MATHLIB_REV:0:12}  (read from upstream manifest)"

# Declared extra libraries, same rule: url and rev come from upstream's manifest.
EXTRA_REQUIRE_TOML=""
for r in ${EXTRA_REQUIRES:-}; do
  PKG="${r%%:*}"
  LINE=$(python3 -c "
import json,sys
for p in json.load(open('$SRC/lake-manifest.json'))['packages']:
    if p.get('name','').strip('«»')=='$PKG':
        print(p['url'], p['rev']); break
else: sys.exit('$PKG missing from upstream lake-manifest.json')")
  echo "    $PKG -> ${LINE#* }  ${LINE% *}  (read from upstream manifest)"
  EXTRA_REQUIRE_TOML="$EXTRA_REQUIRE_TOML
[[require]]
name = \"$PKG\"
git = \"${LINE% *}\"
rev = \"${LINE#* }\"
"
done

GLOBS="\"${FAMILY_DIR//\//.}.+\""
for d in ${EXTRA_DIRS:-}; do GLOBS="$GLOBS, \"${d//\//.}.+\""; done

cat > "$PROJ/lakefile.toml" <<EOF
name = "recheck"
$EXTRA_REQUIRE_TOML
# Mathlib last: Lake lets the last require win shared transitive packages
# (batteries, aesop, ...), and the Mathlib cache refuses any revs but its own.
[[require]]
name = "mathlib"
git = "https://github.com/leanprover-community/mathlib4.git"
rev = "$MATHLIB_REV"

[leanOptions]
autoImplicit = false

[[lean_lib]]
name = "$TOP"
globs = [$GLOBS]

[[lean_lib]]
name = "ComparatorChallenges"
globs = ["ComparatorChallenges.+"]
EOF

# Our own audit files for this family, if we wrote any.
AUDIT_DIR="$REPO_ROOT/families/$FAMILY_NUMBER"
if compgen -G "$AUDIT_DIR/*.lean" > /dev/null; then
  cp "$AUDIT_DIR"/*.lean "$PROJ/"
  for f in "$AUDIT_DIR"/*.lean; do
    printf '\n[[lean_lib]]\nname = "%s"\n' "$(basename "$f" .lean)" >> "$PROJ/lakefile.toml"
  done
  echo "    copied $(ls "$AUDIT_DIR"/*.lean | wc -l | tr -d ' ') audit file(s)"
else
  echo "    no audit files for this family -- build-only re-check"
fi

# ------------------------------------------------------------- 4. build
cd "$PROJ"
say "lake exe cache get"
lake exe cache get > cache.log 2>&1 || { tail -20 cache.log; exit 1; }

# Upstream does not build its third-party libraries as their authors left them:
# its lakefile applies lean/patches/<package>-lean4341.patch to each one.  Do
# the same, from the same pinned commit, and say so.  This changes provenance,
# not soundness -- the patched library is still kernel-checked and gate B still
# follows its axioms -- and gate F verifies the patch is the only change.
for r in ${EXTRA_REQUIRES:-}; do
  PKG="${r%%:*}"
  PATCH="$SRC/patches/$PKG-lean4341.patch"
  [ -f "$PATCH" ] || continue
  mkdir -p patches
  cp "$PATCH" "patches/$PKG.patch"
  git -C ".lake/packages/$PKG" apply "$PROJ/patches/$PKG.patch" \
    || { echo "    $PKG: upstream's patch does not apply" >&2; exit 1; }
  echo "    $PKG: applied upstream's lean/patches/$PKG-lean4341.patch" \
       "($(git -C ".lake/packages/$PKG" diff --shortstat | sed 's/^ //'))"
done

say "lake build $TOP   (this is OpenAI's proof; none of our code is in it)"
START=$(date +%s)
set +e
lake build "$TOP" > build.log 2>&1
BUILD_EXIT=$?
set -e
ELAPSED=$(( $(date +%s) - START ))
{ echo "BUILD_EXIT=$BUILD_EXIT"; echo "ELAPSED_SECONDS=$ELAPSED"; } >> build.log
printf '    exit=%s  wall=%dm%02ds\n' "$BUILD_EXIT" $((ELAPSED/60)) $((ELAPSED%60))
if [ "$BUILD_EXIT" -ne 0 ]; then
  say "BUILD FAILED"; grep -E '^error' build.log | head -5; exit 1
fi

say "handing off to audit.sh"
exec "$REPO_ROOT/audit.sh" "$FAMILY_NUMBER" "$PROJ"
