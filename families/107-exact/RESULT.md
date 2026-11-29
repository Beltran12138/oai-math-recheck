# Family 107-exact: result of phase 1 (2026-11-29)

Pre-registration: `PLAN.md`, committed at `5a945aa` before any build result.

Commit hashes. The work was committed on a local clone, then cherry-picked onto
`origin/main` for publication. Cherry-picking keeps author dates, so the order
"pre-registration before result" is unchanged. Local to published:

- `5a945aa` to `2cc9a45` (pre-registration)
- `c030364` to `630acb5`
- `1cd5238` to `5ed0db1` (amendment b)
- `41db156` to `de9141e`

PLAN.md and the text below cite the local hashes.

In phase 2, control P2 backs up the challenge before editing it. That backup,
`MatrixExponent.lean.orig`, is not published, because this repository keeps no
copies of upstream files. It is byte-identical to the pinned challenge.

## Run

| item | value |
|---|---|
| upstream | `openai/math` @ `3344da59991ed94f9ba711217b29c1d760badfa6` |
| challenge | `lean/ComparatorChallenges/MatrixExponent.lean`, git blob `3dad3958…`, sha256 `a56cd226…0534` (identical to the 2026-11-29 snapshot taken for receipt 1129c) |
| closure | 593 modules (592 OAI plus the challenge), 257,907 lines, imports Mathlib and Lean core only |
| toolchain / Mathlib | `leanprover/lean4:v4.34.1` / `d13f23b723b8…` (both read from upstream's pins) |
| machine | WSL2 x86-64, 12 threads, systemd `--user` unit `m107x-recheck3` |
| log | `logs/recheck-20261129T102618Z.log`; build, axiom and verify logs copied next to it |

## Gates (phase 1)

- **A PASS.** 592/592 modules compiled, exit 0, wall 13m51s.
  - `build.log` has 592 `Built OAI.` lines and 592 fresh `.olean` files, so every
    module was compiled in this run.
  - Harness display bug: the "(28 built this run)" figure counts only the
    `FAMILY_DIR` prefix. That count is informational and does not affect the gate.
- **B PASS.** `square_exponent`, `dual_exponent` and `rectangular_exponent` each
  depend on `[propext, Classical.choice, Quot.sound]`, and none uses `sorry`.
  The build log contains 0 "declaration uses 'sorry'" lines.
- **C PASS.** 42 constants are identical after elaboration: types, universe
  parameters and definition bodies.
- **D SKIP.** No copied definitions are declared. This is expected for a challenge
  whose definitions live in the challenge file itself.
- **E PASS.** The negative control changes `9/4` to `8/4` in `square_exponent`,
  and gate C rejects it: "differs in OAI.LinearAlgebra.SpectralBooks.square_exponent".
- **F PASS.** All four directories show 0 hits for each of `axiom`,
  `native_decide`, `unsafe`, `implemented_by`, `@[extern`, `ofReduceBool`, `#exit`
  and macro/elab/syntax. There are 18 benign `set_option` lines and 0 others.
  Every Lake package matches its pinned revision.
- **G SKIP.** No README quotes logs yet.

Build warnings: one, a linter note (`linter.auxLemma`) in `MatrixMultiplication/Model.lean:37`.

## Statement reading (S1–S6)

This reading is not blind; see PLAN §0.

- **S1** (L24–29): add, sub and mul cost 1; constants and inputs cost 0; there is no
  division gate. This matches `docs/107.md` ("division-free programs").
- **S2** (L87–89): correctness is equality in `MvPolynomial`, so it is a formal
  identity over every field, finite fields included.
- **S3** (L97–104): Mathlib at the pin returns 0 for `sInf` of an empty set or of a
  set not bounded below (`Mathlib/Algebra/Order/Archimedean/Real/Basic.lean`
  L168, L189, L200). Neither case arises here:
  - the naive cubic algorithm is always admissible, so the set is non-empty;
  - every correct program costs at least 1, so every admissible τ is ≥ 0.

  A junk value cannot make the equalities hold.
- **S4** (L99): the formats are `⟨N^{w31}, N^{w12}, N^{w23}⟩`. The formula at
  L124–131 is symmetric in (a, b, c), so `dual_exponent = 1/2` does not depend on
  which weight is the inner dimension.
- **S5** (L125–131):
  - `y = A+B+C−x−z` is the median;
  - z = 0 gives x+y;
  - all weights ≤ 0 give 0, with Lean's 0/0 = 0;
  - these agree with direct computation from `wireDimension` (ceil gives 1) and
    `FormalAdmissibleExponent`.

  Spot checks:
  - the formula is never below the paper's lower bound 3(x+y+z)/4 at the points
    tried;
  - for x = y = 1 it is at most the block-squares bound x+y+z/4;
  - it is continuous where the correction term switches on.
- **S6** (L111–115): the set contains t = 0, because ω(1,1,0) = 2 by the formula,
  and it lies in [0,1], so the sSup is meaningful.

Reading verdict: faithful to `docs/107.md` (medium-high).

Consequence (my argument, medium confidence): a rank-r bilinear algorithm gives
division-free circuits by recursion. So if the tensor-rank exponent were below
9/4, `square_exponent` would be false. The statement as proved therefore implies
that the literature's ω is at least 9/4 over every field, which refutes ω = 2.

## What this does not establish

- It does not establish that any manuscript proves the exact rectangular formula
  or α = 1/2. None I could find does (receipt 1129c). Lean is the only proof.
- It does not cover the paper's division-model bound `⌈n^{9/4}/2⌉`, which is
  unformalized according to `docs/379.md`.
- It does not include an adversarial Comparator run in a sandbox (phase 2, pending).
- It does not use a second kernel (nanoda is not run, and upstream disables it).
- It does not establish the trustworthiness of the Mathlib cache or the toolchain.

## Phase 2 (2026-11-29 10:55–11:19Z): official Comparator in a sandbox, P1–P3 all pass

Log: `logs/phase2-20261129T105504Z/`. Tools and sandbox follow PLAN amendment b:

- comparator `d03acab` (tag v4.34.0);
- lean4export `076e8e5` (tag v4.34.0) with only `lean-toolchain` changed to
  v4.34.1. The user built it; the log records `dirty= M lean-toolchain`;
- landrun on Landlock, plus the systemd guard `RestrictAddressFamilies=~AF_UNIX`;
- a fresh project with no `.lake/build`. All 593 source files match the
  upstream pin by sha256, and `comparator.json` is upstream's `MatrixExponent.json`
  unchanged.

Results:

- **P1 PASS** (rc 0, 20 min 18 s, CPU 1 h 58 min). The first compilation ran inside
  the sandbox and completed 9515 jobs. Comparator exported the three theorems,
  then reported "Lean default kernel accepts the solution", "Your solution is okay!"
  and "Finished with result: success".
- **P3 PASS** (rc 1). With `Classical.choice` removed from `permitted_axioms`:
  "Illegal axiom detected: 'Classical.choice'".
- **P2 PASS** (rc 1). With `9/4` changed to `8/4` in the challenge only:
  "Challenge and solution theorem statement do not match:
  'OAI.LinearAlgebra.SpectralBooks.square_exponent'". The challenge was restored
  afterwards and the sources hash check passed.

Both controls were rejected with the expected diagnostic, not with a compile error.

Limits of this run:

- landrun warns that Landlock ABI v7 leaves pathname UNIX sockets and UDP
  unrestricted. UNIX sockets are covered only by the systemd guard; UDP is not
  covered.
- Only the Lean default kernel was used (nanoda was not run).
- systemd's "Memory peak: 256.0K" is the wrapper's own accounting, not the
  build's. The sampler's peak RssAnon was about 4.2 GB.
