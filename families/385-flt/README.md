# Family 385, second statement: Fermat's Last Theorem

Upstream: [openai/math](https://github.com/openai/math) @
`d8a83e95f2784780115951f4e26343f0de305676` (merge of PR #9, 2026-12-15 07:46Z)
· statement `lean/ComparatorChallenges/FermatLastTheorem.lean` (git blob `1e59cb76…`)
· proof: import closure of `OAI.NumberTheory.Beal.FermatLastTheorem`, 926 modules /
  176,243 lines. It is the Beal closure ([`../385`](../385/)) plus one file.

CI run: [49603945533](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49603945533)
(`ubuntu-latest`, x86_64). Logs from that run are in [`logs/`](logs/).
The earlier CI run [49598449379](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49598449379)
and a local run in WSL2 Ubuntu 24.04 (x86_64) gave the same gate results. Both
used the dump tool from before `3084929`, which makes no difference here: the
statement contains no definition of its own.

## The claim

```lean
namespace OAI.NumberTheory.Beal

theorem fermatLastTheorem : FermatLastTheorem := by
```

**The statement is Mathlib's own `FermatLastTheorem`**, at the pinned Mathlib
`d13f23b7` (`Mathlib/NumberTheory/FLT/Basic.lean`):
- `FermatLastTheorem := ∀ n ≥ 3, FermatLastTheoremFor n`;
- `FermatLastTheoremFor n := FermatLastTheoremWith ℕ n`;
- `FermatLastTheoremWith R n := ∀ a b c : R, a ≠ 0 → b ≠ 0 → c ≠ 0 → a ^ n + b ^ n ≠ c ^ n`.

The challenge does not re-declare it. The dump shows the theorem's type as
the root-level `FermatLastTheorem` and not a shadow inside `OAI.NumberTheory.Beal`.

**The proof is short and goes through Beal.**
1. Mathlib's `fermatLastTheoremWith_of_fermatLastTheoremWith_coprime` reduces
   to coprime a, b, c.
2. For coprime a, b, c, `BealConjecture.beal_conjecture` with x = y = z = n
   gives gcd > 1. That contradicts gcd = 1.

So everything rests on the Beal proof checked in [`../385`](../385/). This is
not a formalization of Wiles's proof: FLT is derived from the Beal proof,
and the closure contains no Frey curve or modularity argument.

**FLT is not derived from scratch, though.** The Beal proof splits by
exponent signature (`Beal/Signatures.lean:56-81`). Two signatures are
discharged by Mathlib's existing proofs:
- (3,3,3) by `fermatLastTheoremThree` (`Beal/SmallSignatures.lean:24-26`;
  Mathlib `NumberTheory/FLT/Three.lean:751`);
- (4,4,4) by `fermatLastTheoremFour` (`Beal/Pair.lean:94-103`;
  Mathlib `NumberTheory/FLT/Four.lean:267`).

So those two cases of this FLT proof are Mathlib's classical proofs. The
other signatures use the new argument.

## Gates

| gate | result |
|---|---|
| A build | **PASS.** 925/925 closure modules compiled, exit 0, 21m8s |
| B axioms | **PASS.** `[propext, Classical.choice, Quot.sound]`; 0 `sorry` and 0 warnings in `build.log` |
| C statement | **PASS.** 1 constant identical after elaboration; `dump-solution.txt` and `dump-challenge.txt` are byte-identical |
| D copied defs | SKIP. Not applicable |
| E negative control | **PASS.** Replacing `FermatLastTheorem` by `FermatLastTheoremFor 2` (false: 3² + 4² = 5²) is rejected by gate C |
| F kernel bypass | Same closure as [`../385`](../385/) plus one file. The flags are the same 5 + 16, reviewed there. No kernel bypass. All Lake packages match their pins |
| G quotes | Skipped in the CI run, which had no README yet |

```text
PASS  925/925 modules compiled (655 built this run), exit 0, wall 21m8s
PASS  1/1 theorems: [propext, Classical.choice, Quot.sound], no sorry
PASS  1 constants identical after elaboration (types, universe params, definition bodies)
PASS  rejected: differs in OAI.NumberTheory.Beal.fermatLastTheorem
FAIL  present, needs a human look: set_option(5) macro/elab/syntax(16)
PASS  all Lake packages match their pinned revisions
```

## What this does not show

See [`../385`](../385/#what-this-does-not-show). Everything said there applies
here too.
