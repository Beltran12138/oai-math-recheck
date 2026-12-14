# Family 384 — the Riemann hypothesis, GRH and ERH for Dedekind zeta functions

Upstream: [openai/math](https://github.com/openai/math) @
`0a7d702ba75db81ba09de7600adeefcd637588c1` (merge of PR #8, 2026-12-12 17:28Z)
· statement `lean/ComparatorChallenges/ExtendedRiemannHypothesis.lean` (git blob `0b5f25ae…`)
· proof: import closure of `OAI.NumberTheory.ExtendedRiemannHypothesis.FormalConjectures`,
  1,081 modules / 199,900 lines in five directories (below)
· family page `lean/docs/384.md`
· preprint *The extended Riemann hypothesis for Dedekind zeta functions*, dated 2026-12-11

CI run: [49309795228](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49309795228)
(`ubuntu-latest`, x86_64). Logs from that run are in [`logs/`](logs/).

## The claim

Three theorems from the comparator challenge file. That file's header says it
comes from the Formal Conjectures project and was modified.

- `riemannHypothesis : RiemannHypothesis`. This uses **Mathlib's own** definition of RH, not one written for this file.
- `generalized_riemann_hypothesis`: for every primitive Dirichlet character χ, every
  zero of `χ.LFunction` outside the listed trivial zeros has real part 1/2.
- `extended_riemann_hypothesis K : ExtendedRiemannHypothesis K` for every number field `K`, where

```lean
def IsDedekindZeta (K : Type*) [Field K] [NumberField K] (Z : ℂ → ℂ) : Prop :=
  DifferentiableOn ℂ Z {1}ᶜ ∧ ∀ s : ℂ, 1 < s.re → Z s = NumberField.dedekindZeta K s

def ExtendedRiemannHypothesis (K : Type*) [Field K] [NumberField K] : Prop :=
  ∀ Z : ℂ → ℂ, IsDedekindZeta K Z → ∀ s : ℂ, 0 < s.re → s.re < 1 → Z s = 0 → s.re = 1 / 2
```

**Statement reading.** This was a reading by me, not a blind one.
- Mathlib's `NumberField.dedekindZeta` is only the Dirichlet series, with junk value 0 off `Re s > 1`. The challenge therefore quantifies over every holomorphic continuation to `ℂ \ {1}`.
- By the identity theorem that continuation is unique, and it exists (Hecke), so the statement is not vacuous.
- I found no mismatch with the classical statement.

### Priority: this is not the first claim

The preprint itself says so (§1.1):
- Levent Alpöge announced a proof of GRH obtained with **Claude** ([remark](https://alpo.ge/remark.pdf), November 2026), and later announced ERH, with Lean statements published on 2026-12-07.
- AI-assisted proofs of ERH over totally real and CM fields were announced by Axiom Math and by B. Liu ([arXiv:2612.00545](https://arxiv.org/abs/2612.00545), submitted 2026-11-30).
- OpenAI writes that it "makes no claims of priority" and that its argument is "very different".
- Its model is Stepanov's method as simplified by Bombieri. The method uses a Vandermonde determinant made divisible by many primes, with the product formula standing in for degree.

This page checks **only that OpenAI's Lean proof compiles and proves this statement.**

## Gates

| gate | result |
|---|---|
| A build | **PASS.** 1081/1081 closure modules compiled in this run, exit 0, 17m14s |
| B axioms | **PASS.** All three theorems use `[propext, Classical.choice, Quot.sound]`; 0 `sorry` warnings in `build.log` |
| C statement | **PASS.** 7 constants identical after elaboration; `dump-solution.txt` and `dump-challenge.txt` are byte-identical |
| D copied defs | SKIP. Not applicable: the comparison goes through the dump, not through a re-declared copy |
| E negative control | **PASS.** Moving the critical line from `1 / 2` to `1 / 3` in `ExtendedRiemannHypothesis` is rejected by gate C |
| F kernel bypass | **Flagged for a human; reviewed below.** No kernel bypass. All Lake packages match their pins |
| G quotes | See the bottom of this page |

```text
PASS  1081/1081 modules compiled (631 built this run), exit 0, wall 17m14s
PASS  3/3 theorems: [propext, Classical.choice, Quot.sound], no sorry
PASS  7 constants identical after elaboration (types, universe params, definition bodies)
PASS  rejected: differs in OAI.NumberTheory.ERH.ExtendedRiemannHypothesis OAI.NumberTheory.ERH.ExtendedRiemannHypothesis._proof_1
FAIL  present, needs a human look: set_option(8) macro/elab/syntax(9)
PASS  all Lake packages match their pinned revisions
'OAI.NumberTheory.GRH.generalized_riemann_hypothesis' depends on axioms: [propext, Classical.choice, Quot.sound]
'OAI.NumberTheory.ERH.extended_riemann_hypothesis' depends on axioms: [propext, Classical.choice, Quot.sound]
```

Gate A has a known display quirk. "(631 built this run)" counts only `FAMILY_DIR`. `build.log`
has 1,081 `Built OAI.` lines, one per closure module, and 0 warnings.

### Gate F, by hand

The 8 `set_option` hits, from a plain grep over the closure:

- 6 are `backward.isDefEq.respectTransparency[.types] false in`. They sit in
  `Transcendence/Arith/Artin/BrauerClifford.lean:94`, `…/Place/Unramified.lean:44,56,66,91`
  and `…/Arith/SUnitDirichlet.lean:294`. These are elaborator unification
  settings. The terms they help produce are still checked by the kernel.
- 2 are prose: the `set_option` example in a docstring at `Transcendence/Arith/Scl.lean:203`,
  and a tip in a comment at `Transcendence/Shared/MvPolynomial/Norm.lean:18`.
- `debug.skipKernelTC` occurs 0 times.

The 9 macro/elab/syntax hits are user tactics and term elaborators:
- `compare_logs`
- `pulse_bound`, with its `macro_rules`
- `scl`
- `generic_point`
- `event_here`
- `it_suffices_eventually`
- `diag_bound`, with its `elab_rules`

They only produce terms, and the kernel checks those terms.

The closure also has 0 `axiom` declarations, 0 `sorry`, 0 `native_decide` or
`ofReduceBool`, 0 `implemented_by` or `@[extern]`, and 0 `unsafe def`. That was a
separate grep, run before the build.

## What this does not show

- **No second kernel.** The upstream comparator config has `"enable_nanoda": false`,
  and this run did not use nanoda or lean4checker either.
- **Not run inside the comparator sandbox.** Gate C reproduces comparator's
  statement comparison, but not its sandboxing.
- **Coverage is 3 of the 5 comparator statements** in `docs/384.md`. The Hecke and
  Artin L-function statements in `HeckeArtin.lean` are not checked here.
- **The paper is not checked.** A Lean proof certifies the theorem, not the
  preprint's argument. If the two diverge, only the Lean route has been checked.
- Everything rests on the consistency of Lean's type theory, as every formal
  proof does.

## Harness bug found on the way

The first CI attempt, run 49308485657, failed in under a minute. The cause was in this
harness, not in OpenAI's files:
- `tools/closure.py` and the admissibility scan in `recheck.sh` matched only bare `import`.
- They therefore missed the module-system forms `public import`, `public meta import` and `import all`, which this release uses over 31,000 times in the directories involved (31,756 `public [meta] import` lines in ExtendedRiemannHypothesis, ABC and Transcendence).
- The closure came out as 502 of 1,082 modules, and `import all X` was read as an unknown module called `all`.

Fixed in `80106db`. The negative control is that a `public import Evil.Lib` line is now reported, and the old pattern saw 0 such lines.

Correction to the `80106db` commit message. It says earlier families "pass unchanged".
That was checked only for the directories behind 107-exact, which use plain
`import`, and no earlier family was re-run.
