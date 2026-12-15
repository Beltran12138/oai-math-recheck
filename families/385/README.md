# Family 385: Beal's conjecture

Upstream: [openai/math](https://github.com/openai/math) @
`d8a83e95f2784780115951f4e26343f0de305676` (merge of PR #9, 2026-12-15 07:46Z)
· statement `lean/ComparatorChallenges/Beal.lean` (git blob `11bb73aa…`)
· proof: import closure of `OAI.NumberTheory.Beal.GCD`, 925 modules / 176,207 lines
  (Beal 654, Transcendence 214, ExtendedRiemannHypothesis 47, ABC 7, Combinatorics 1,
  SetTheory 1, and the challenge)
· family page `lean/docs/385.md` ("Beal's conjecture and powerful progressions", four preprints dated 2026-12-14)

CI run: [49603928850](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49603928850)
(`ubuntu-latest`, x86_64). Logs from that run are in [`logs/`](logs/).
A local run in WSL2 Ubuntu 24.04 (x86_64, AMD Ryzen) gave the same gate results;
its logs are not archived.

Fermat's Last Theorem, the second comparator statement of this family, is
checked separately in [`../385-flt`](../385-flt/).

## The claim

One theorem, from the comparator challenge file. That file's header names the
Formal Conjectures authors and says "This file was modified". The solution's
`GCD.lean` links the Formal Conjectures source it adapts
(`FormalConjectures/Wikipedia/BealConjecture.lean` at `9ffa7bd5`). I have not
compared either with that original.

```lean
namespace BealConjecture

def bealConjecture : Prop := ∀ {A B C x y z : ℕ},
    A ≠ 0 → B ≠ 0 → C ≠ 0 → 2 < x → 2 < y → 2 < z →
    A^x + B^y = C^z → 1 < Finset.gcd {A, B, C} id

theorem beal_conjecture : bealConjecture := by
```

**Statement reading.** This was a reading by me, not a blind one.
- If A, B and C are nonzero naturals, the exponents x, y and z are all at
  least 3, and A^x + B^y = C^z, then gcd(A, B, C) > 1.
- That is Beal's conjecture as usually stated, and it was open.
- I found no mismatch.

The proof first shows that some prime divides all three bases
(`OAI.NumberTheory.Beal.conjecture`, `Main.lean`), then derives the gcd form.

`docs/385.md` says the Lean proof **differs from the proof in the first
paper**. It also says the formalization does not cover the main results of the
other three papers, and that includes the Erdős–Mollin–Walsh conjecture. This
page checks **only that OpenAI's Lean proof compiles and proves the statement above.**

## Gates

| gate | result |
|---|---|
| A build | **PASS.** 924/924 closure modules compiled, exit 0, 18m56s |
| B axioms | **PASS.** `[propext, Classical.choice, Quot.sound]`; 0 `sorry` and 0 warnings in `build.log` |
| C statement | **PASS.** 2 constants identical after elaboration: the theorem, and the definition `bealConjecture` with its body. `dump-solution.txt` and `dump-challenge.txt` are byte-identical |
| D copied defs | SKIP. Not used: the dump compares the re-declared definition directly |
| E negative control | **PASS.** Lowering the three exponent bounds from `2 <` to `1 <` makes the statement false (2³ + 1² = 3², gcd 1). Gate C rejects it, and the difference it reports is in `BealConjecture.bealConjecture` |
| F kernel bypass | **Flagged for a human; reviewed below.** No kernel bypass. All Lake packages match their pins |
| G quotes | Skipped in the CI run, which had no README yet |

```text
PASS  924/924 modules compiled (654 built this run), exit 0, wall 18m56s
PASS  1/1 theorems: [propext, Classical.choice, Quot.sound], no sorry
PASS  2 constants identical after elaboration (types, universe params, definition bodies)
PASS  rejected: differs in BealConjecture.bealConjecture
FAIL  present, needs a human look: set_option(5) macro/elab/syntax(16)
PASS  all Lake packages match their pinned revisions
```

### Gate E caught a hole in our gate C

The first CI run of this configuration
([49598470157](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49598470157))
failed gate E: "the perturbed statement dumps identically -- gate C is vacuous".

- **The statement is a definition.** The theorem's type is just the name
  `bealConjecture`, and the solution's `GCD.lean` declares its own
  `bealConjecture`.
- **The dump only followed `OAI.*`.** `tools/StatementDump.lean` followed only
  constants under `OAI`, on the assumption that everything else is Mathlib or
  core. `BealConjecture.bealConjecture` is neither, so its body was never
  compared. Gate C was comparing the bare name.
- **The fix** (`3084929`): the dump now follows every constant whose defining
  module is not a pinned dependency (Lean core, Mathlib and its packages). The
  run above uses the fixed tool.

**Earlier families.** The archived challenge dumps of families 102–384 reference
no constant outside `OAI` other than core and Mathlib ones, so their gate C
results are unaffected. This was checked statically on the archived dumps, not by
re-running them.

### Gate F, by hand

**The 5 `set_option` hits** not on the harness's benign list are all
`Elab.async false`, in `Edwards/Verify.lean`, `Klein/SieveVerifyBoxes.lean`,
`Klein/SieveVerifySyzygy.lean`, `Klein/Verify.lean` and `Pair/Verify.lean`.
- This option turns off asynchronous elaboration.
- It changes scheduling, not what the kernel checks.
- `debug.skipKernelTC` occurs 0 times.

**The 16 macro/elab/syntax hits** are user tactics and term elaborators.
- `diag_bound` and its `elab_rules` were already reviewed for 382-epi and 384.
- The other 14 are new, all under `OAI/NumberTheory/Beal`:
  - `klein_ident` and `form_ident`, which are macros;
  - `candidate_table` and `cert_table`, which parse a string of numbers into a data tree;
  - `quartic_pack`, `beal_num`, `rates` with its `rate_hints` syntax,
    `inline_nat`, `inline_nat_rfl`, `packed_ring`, `reduce_test_cost`,
    `pf_affine` and `transfer_price`.
- These build proof terms or data. Several say in their docstrings that they
  leave the check to the kernel, as `beal_num` and `inline_nat_rfl` do. So a
  substantial part of this proof is computation done by kernel reduction.
- None of them uses an API that writes to the environment without the kernel.
  A grep of the closure for `addDeclWithoutChecking`, `addDeclCore`, `Kernel.`,
  `modifyEnv`, `setEnv`, `ofReduceBool`, `evalExpr`, `evalConst`,
  `implemented_by`, `extern` and `unsafe` finds nothing.
- `native_decide` occurs 0 times. Gate B would have shown `Lean.ofReduceBool`
  if it had been used.

**The closure has two `opaque` constants**: `ABC/Witt/Vec.lean:45` and
`Transcendence/Tensor/Diagonal/BoundCore.lean:37`. Each is a subtype carrying a
proof. Their values are type-checked like any other, so this does not weaken
the result.

## What this does not show

- **No second kernel.** The upstream comparator config has `"enable_nanoda": false`,
  and this run did not use nanoda or lean4checker either.
- **Not run inside the comparator sandbox.** Gate C reproduces comparator's
  statement comparison, but not its sandboxing.
- **The papers are not checked.** By upstream's own description the Lean proof
  is not the first paper's proof. The other results of the family (Erdős–Mollin–Walsh,
  Nagell–Ljunggren, the signed Catalan equation) have no comparator statement.
- **The kernel did a large share of the work by computation.** That is
  within its trust boundary, but it means the check rests on the kernel's
  arithmetic (GMP-accelerated `Nat`) as well as its type checker.
- **Upstream also edited existing files in this commit.** The same commit
  changed five existing challenge files (`EffectiveVojta`, `EffectiveZilberPink`,
  `MinimalFourTermException`, `TruncatedVojta`, `UnboundedVojta`) and
  `OAI/NumberTheory/ABC/Witt/Shape.lean`. The diffs read as instance-priority and
  refactoring changes. Our earlier checks are pinned to older commits and are
  unaffected, and none of those challenges is checked here.
- Everything rests on the consistency of Lean's type theory, as every formal
  proof does.
