# Family 382, e and π: algebraic independence of e and π

Upstream: [openai/math](https://github.com/openai/math) @
`0a7d702ba75db81ba09de7600adeefcd637588c1` (merge of PR #8, 2026-12-12 17:28Z)
· statement `lean/ComparatorChallenges/AlgebraicIndependenceEPi.lean` (git blob `420f3790…`)
· proof: import closure of `OAI.NumberTheory.Transcendence.Exponential.EulerPi`,
  805 modules / 224,397 lines, all of them in `OAI/NumberTheory/Transcendence` except the challenge
· family page `lean/docs/382.md` ("Arithmetic tensor geometry, periods and transcendence", eight preprints dated 2026-12-11)

CI run: [49528937426](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49528937426)
(`ubuntu-latest`, x86_64). Logs from that run are in [`logs/`](logs/).

## The claim

One theorem, from the comparator challenge file. That file's header names the
Formal Conjectures authors and says "This file was modified". I have not
compared it with the Formal Conjectures original.

```lean
local notation "e" => exp 1

theorem algebraicIndependent_e_pi :
    AlgebraicIndependent ℚ ![e, π] := by
```

**Statement reading.** This was a reading by me, not a blind one.
- `exp 1` and `π` are Mathlib's `Real.exp 1` and `Real.pi`.
- `AlgebraicIndependent ℚ ![e, π]` says no nonzero polynomial in two variables
  with rational coefficients vanishes at `(e, π)`. That is the classical
  statement, which was open.
- I found no mismatch.

`docs/382.md` derives it from the complex Schanuel conjecture, which the same
family claims in full (`ComparatorChallenges/Schanuel.lean`).

This page checks **only that OpenAI's Lean proof compiles and proves this
one statement.** It covers 1 of the 24 comparator links in `docs/382.md`.
Schanuel itself is the separate configuration [`../382`](../382/), which is not
yet checked (see the end of this page).

## Gates

| gate | result |
|---|---|
| A build | **PASS.** 804/804 closure modules compiled in this run, exit 0, 16m5s |
| B axioms | **PASS.** `[propext, Classical.choice, Quot.sound]`; 0 `sorry` and 0 warnings in `build.log` |
| C statement | **PASS.** 1 constant identical after elaboration; `dump-solution.txt` and `dump-challenge.txt` are byte-identical |
| D copied defs | SKIP. Not applicable: the comparison goes through the dump, not through a re-declared copy |
| E negative control | **PASS.** Replacing `![e, π]` by `![e, π, e * π]` (false: `e * π` is a polynomial in the other two) is rejected by gate C |
| F kernel bypass | **Flagged for a human; reviewed below.** No kernel bypass. All Lake packages match their pins |
| G quotes | Skipped in the CI run, which had no README yet |

```text
PASS  804/804 modules compiled (804 built this run), exit 0, wall 16m5s
PASS  1/1 theorems: [propext, Classical.choice, Quot.sound], no sorry
PASS  1 constants identical after elaboration (types, universe params, definition bodies)
PASS  rejected: differs in OAI.NumberTheory.Transcendence.Exponential.algebraicIndependent_e_pi
FAIL  present, needs a human look: set_option(26) macro/elab/syntax(6)
PASS  all Lake packages match their pinned revisions
```

### Gate F, by hand

The 26 `set_option` hits not on the harness's benign list, from a plain grep
over the 805-module closure:

- 19 are `backward.isDefEq.respectTransparency false` (8) or
  `backward.isDefEq.respectTransparency.types false` (11). These are elaborator
  unification settings. The terms they help produce are still checked by the kernel.
- 5 are `maxSynthPendingDepth` (values 4, 6, 8). This is a resource limit for
  instance synthesis, of the same kind as the benign `maxHeartbeats`.
- 1 is prose: the `set_option` example in a docstring at `Transcendence/Arith/Scl.lean:203`.
- `debug.skipKernelTC` occurs 0 times.

The 6 macro/elab/syntax hits are user tactics and term elaborators. They are a
subset of the ones reviewed for family 384:
- `diag_bound`, with its `elab_rules` (`Tensor/Diagonal/Bound.lean:394,396`)
- `scl` (`Arith/Scl.lean:975`)
- `generic_point` (`Shared/GenericPoint.lean:301`)
- `event_here` (`Shared/GenericPoint.lean:318`)
- `it_suffices_eventually` (`Shared/GenericPoint.lean:328`)

They only produce terms, and the kernel checks those terms.

## What this does not show

- **No second kernel.** The upstream comparator config has `"enable_nanoda": false`,
  and this run did not use nanoda or lean4checker either.
- **Not run inside the comparator sandbox.** Gate C reproduces comparator's
  statement comparison, but not its sandboxing.
- **The papers are not checked.** A Lean proof certifies the theorem, not the
  preprints' arguments.
- Everything rests on the consistency of Lean's type theory, as every formal
  proof does.

## Runs that failed, and why

- **Run 49462820355 (our configuration error).** It failed after 1 s, with
  Lake's `no such file or directory` for `OAI/Analysis`. That configuration
  listed the extra directories of the Schanuel closure. This closure never
  touches `OAI/Analysis`, so the directory was never copied, and Lake rejects a
  glob over a missing directory. Fixed in `62c77dd`.
- **Schanuel (`../382`), run 49462812086.** That run is not this check. Its
  closure is 5,985 modules and 1,409,441 lines. After 2 h the hosted runner
  "lost communication with the server", with no build log. We believe it ran
  out of memory, but we cannot show that. Later local and AWS builds show one
  module needing more than about 135 GB; see [`../382`](../382/).
