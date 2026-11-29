# Family 107-exact (ω = 9/4 over every field): pre-registration

Status: written 2026-11-29 after the user said 「开工」. This file is committed
before any build result is read; later changes go in dated sections below,
never as edits.

## 0. What I already know (disclosed before freezing)

- I have read the whole challenge file `lean/ComparatorChallenges/MatrixExponent.lean`
  (137 lines). My first reading, told to the user on 2026-11-29: no trap found in
  `formalOmega` (the sInf set is non-empty and bounded below by 0), the 0/0
  degenerate case evaluates to the right value, and negative weights are clamped
  consistently by `wireDimension`'s ceiling and the `max · 0` in the formula.
  That opinion is contamination; section 4 records it as a reading, not a result.
- I have **not** read the proof (`OAI/LinearAlgebra/SpectralBooks/`, 840 files,
  3.7 MB).
- Already established from the manuscripts (receipt 1129c):
  - the 9/4 paper's Corollary (`intro.tex` L79–85) gives only the lower bound
    `max{ab, bc, ca, (abc)^{3/4}}` and `1/2 ≤ α_F ≤ 2/3`;
  - neither the 9/4 paper nor *Euclidean geometry in the asymptotic spectrum of
    tensors* states the exact rectangular formula or `α_F = 1/2`;
  - so `rectangular_exponent` and `dual_exponent` are claims that, as far as I
    have found, exist only in Lean. This is the reason for the check.

## 1. Pinned inputs

| item | pin |
|---|---|
| upstream | `openai/math` @ `3344da59991ed94f9ba711217b29c1d760badfa6` (merge of the 2026-11-24 update, 2026-11-25 00:18:47Z) |
| challenge | `lean/ComparatorChallenges/MatrixExponent.lean` (git blob and sha256 recorded by the run) |
| config | `MatrixExponent.json`: solution module `OAI.LinearAlgebra.SpectralBooks.ExactExponent`; theorems `square_exponent`, `dual_exponent`, `rectangular_exponent`; `definition_names` empty; standard three axioms; `enable_nanoda: false` |
| family page | `lean/docs/107.md` (also `379.md`) |
| Mathlib / toolchain | whatever upstream's `lake-manifest.json` and `lean-toolchain` pin at that SHA (recheck.sh reads them; it never guesses) |

## 2. The questions

Q1. Does OpenAI's proof of the three theorems compile from the pinned sources,
    and do the theorems rest on the standard three axioms only?
Q2. Is what is proved exactly the statement in the challenge file, in the official
    Comparator run inside a real sandbox (landrun/Landlock plus the systemd
    `RestrictAddressFamilies=~AF_UNIX` guard, as in `external/ym-3456e5e`)?
Q3. Does the statement say what `docs/107.md` says? Only a mismatch counts here,
    and it produces a FLAG, not a gate failure.

Not asked, and a pass says nothing about them:
- whether the 9/4 lower bound in the paper's model (circuits with division,
  `⌈n^{9/4}/2⌉` gates) is true; `docs/379.md` says that bound is unformalized;
- whether `ω_F` in this model equals the ω of the literature;
- independence from the Lean kernel (no nanoda; upstream disables it);
- whether any manuscript proves the exact rectangular formula.

## 3. Gates

Phase 1, `./recheck.sh 107-exact` (harness at `8b46153` plus this family's config):
- **A** the whole `OAI/LinearAlgebra/SpectralBooks` library builds, exit 0;
- **B** each of the three theorems depends on `propext`, `Quot.sound`,
  `Classical.choice` only;
- **C** challenge and solution constant dumps agree for the three theorems;
- **D** definitions compared against the challenge are verbatim;
- **E** negative control: changing `9/4` to `8/4` in `square_exponent` must make
  gate C report a mismatch;
- **F** no kernel bypass, custom axioms or edited dependencies;
- **G** every log line a write-up quotes is in the archived logs.

Phase 2, official Comparator (only if A passes), reusing the YM tool builds:
- **P1** Comparator accepts `MatrixExponent.json` inside landrun plus the systemd guard;
- **P2** with the challenge changed to `8/4`, Comparator rejects it with a
  statement-mismatch diagnostic (not a compile error);
- **P3** with `Classical.choice` removed from `permitted_axioms`, Comparator
  rejects it with an illegal-axiom diagnostic.

A phase-2 control that fails for a different reason (compile error, timeout)
counts as "control did not run", not as a pass.

### Harness change made for this family (before any build result)

A first `recheck.sh` attempt (2026-11-29 10:17Z) stopped at the import gate, as
designed. The whole `SpectralBooks` directory (840 files) imports other results'
developments: hyperbolic groups, quantum factoring, VP/VNP and others. The
transitive import closure of `ExactExponent` plus the challenge is 593 modules in
four directories, and it imports Mathlib and Lean core only. `tools/closure.py`
computed it at 10:3xZ.

This commit adds `CLOSURE_ROOTS` to `recheck.sh`. With it set:
- the sparse checkout is widened to the closure;
- the import gate scans only the closure files;
- only the closure files are copied into the project.

In `audit.sh`, gate A now counts sources and `.olean` files over `FAMILY_DIR` plus
`EXTRA_DIRS`, where before it counted the first directory only. Families without
`CLOSURE_ROOTS` behave as before, except that this gate A count is wider for
families that set `EXTRA_DIRS`.

My own wrapper also had a bug: `$(date)` ran before `$?` was read, so the log said
`RECHECK_EXIT=0` for a run that exited 2. It is fixed. The first attempt's log is
kept, with that wrong line in it.

## 4. Statement checklist (reading, done after phase 1, line numbers required)

- **S1 Cost model.** Every add, sub and mul costs 1; constants and inputs are free.
  Scalar multiplication goes through `mul` and costs 1. No division gate. Is this
  the "arithmetic operation count" of the literature, up to constants?
- **S2 Correctness.** `FormalCorrect` is equality of `MvPolynomial`s, so it holds
  as a formal identity even over finite fields.
- **S3 sInf.** Can the admissible set be empty, or unbounded below, for any real
  weights? If it can, `formalOmega` returns a junk value and the equalities could
  hold for the wrong reason.
- **S4 Format mapping.** `MatrixAlgorithm F (N^w31) (N^w12) (N^w23)`: check which
  weight is the inner dimension. Check that `formalOmega F 1 1 t` is the format whose
  supremum is the literature's α, or one equivalent to it under the symmetry of the
  tensor.
- **S5 Formula.** Recompute the sorted `x ≥ y ≥ z`. Check that `y = A+B+C−x−z` is the
  median. Check the division-by-zero cases (z = 0; all weights 0) against the true
  exponent.
- **S6 sSup.** For `dualExponent`, check that the set is non-empty (t = 0) and
  bounded (it lies in [0,1]).

## 5. What I will do with each outcome

- All gates pass and S1–S6 raise nothing: report "compiles, standard axioms,
  Comparator accepts in a sandbox; statement faithful to docs/107.md (confidence
  stated)". Add the explicit note that the exact rectangular and dual results have
  no manuscript proof that I could find.
- Any gate fails: record the exact diagnostic. Before calling it OpenAI's problem,
  separate a harness fault from an upstream fault; earlier families found six
  faults of our own.
- Everything stays local (WSL clone, local commits, no push). Any external report
  is the user's decision.

## Amendment 2026-11-29 b (written after phase 1 result, before any phase 2 run)

Phase 1 result is in `RESULT.md` (commit `c030364`).

For phase 2:
- **Comparator.** The binary is the YM run's `d03acab`, which is exactly tag
  v4.34.0. It reads lean4export's text output, not `.olean` files.
- **lean4export.** It has no v4.34.1 tag. The plan is the official tag v4.34.0
  (`076e8e5`) with `lean-toolchain` changed to `leanprover/lean4:v4.34.1`, the
  toolchain openai/math pins, so it can read the project's `.olean` files. No
  source line changes.
- **Who builds it.** The auto-mode classifier blocked me from making this change.
  The user chose to run the build themselves (script `build-lean4export.sh`, which
  prints the diff).
- **Sandbox.** Comparator runs on a fresh copy of the project with no
  `.lake/build`, so the first compilation of OpenAI's files happens inside the
  sandbox, as in YM. Mathlib packages are hard-linked, not rebuilt.
- **Gates P1–P3** are unchanged from §3.
