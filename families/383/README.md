# Family 383 — the abc conjecture (classical statement)

Upstream: [openai/math](https://github.com/openai/math) @
`0a7d702ba75db81ba09de7600adeefcd637588c1` (merge of PR #8, 2026-12-12 17:28Z)
· statement `lean/ComparatorChallenges/ClassicalABC.lean` (git blob `d8cb73a2…`)
· proof: import closure of `OAI.NumberTheory.ABC.Main`, 507 modules in seven
  directories (239 of them in `ABC`, 220 in `Transcendence`, 45 in `ExtendedRiemannHypothesis`)
· family page `lean/docs/383.md`
· preprint *The abc conjecture*, dated 2026-12-11

CI run: [49309815052](https://github.com/Beltran12138/oai-math-recheck/actions/runs/49309815052)
(`ubuntu-latest`, x86_64). Logs from that run are in [`logs/`](logs/).

## The claim

The challenge file's header says it comes from the Formal Conjectures project
and was modified. It defines `radical n` as the product of the distinct prime
factors of `n`, and states three forms:

```lean
theorem abc (ε : ℝ) (hε : 0 < ε) :
    {(a, b, c) : ℕ × ℕ × ℕ | 0 < a ∧ 0 < b ∧ 0 < c ∧ ({a, b, c} : Set ℕ).Pairwise Nat.Coprime ∧
    a + b = c ∧ (radical <| a * b * c : ℝ)^(1 + ε) < c}.Finite
```

The other two forms are `abc.variants.lt_constant_mul` (there is a `K` with
`c < K · rad(abc)^(1+ε)` for every coprime triple) and `abc.variants.quality`
(finitely many triples have quality `> 1 + ε`).

**Statement reading.** This was a reading by me, not a blind one.
- These are the textbook forms.
- `Pairwise` on the *set* `{a, b, c}` ignores repeated entries. The only repeat compatible with `a + b = c` is `a = b`, and then `c = 2a` shares the factor `a` with `a`, so the triple is excluded unless `a = b = 1`, where `{1, 2}` is coprime. That edge case is harmless.
- I found no mismatch.

### What is *not* checked here

`docs/383.md` lists 14 comparator statements over seven files. This page checks
the 3 in `ClassicalABC.lean`. The following are not covered:
- the effective abc bound `c ≤ max(tow₆(10¹⁵N), rad(abc)^{1+ε})`;
- the computability statements;
- the Vojta, strong Bombieri–Lang and Zilber–Pink results.

Priority, per the preprint's own §1.5: Alpöge announced proofs of abc over number
fields with Claude. OpenAI "makes no claims of priority". The preprint also
notes that its proof is independent of Mochizuki's inter-universal Teichmüller
theory, whose Corollary 3.12 remains disputed.

## Gates

| gate | result |
|---|---|
| A build | **PASS.** 507/507 closure modules compiled in this run, exit 0, 7m28s |
| B axioms | **PASS.** All three theorems use `[propext, Classical.choice, Quot.sound]`; 0 `sorry` warnings |
| C statement | **PASS.** 6 constants identical after elaboration; the solution and challenge dumps are byte-identical |
| D copied defs | SKIP. Not applicable: the comparison goes through the dump |
| E negative control | **PASS.** Weakening `< c` to `≤ c` in `abc` is rejected. The proof would satisfy this change in spirit, so only an exact statement comparison can catch it |
| F kernel bypass | **Flagged for a human; reviewed below.** No kernel bypass. All Lake packages match their pins |

```text
PASS  507/507 modules compiled (239 built this run), exit 0, wall 7m28s
PASS  3/3 theorems: [propext, Classical.choice, Quot.sound], no sorry
PASS  6 constants identical after elaboration (types, universe params, definition bodies)
PASS  rejected: differs in OAI.NumberTheory.ABC.abc
FAIL  present, needs a human look: set_option(1) macro/elab/syntax(2)
'OAI.NumberTheory.ABC.abc' depends on axioms: [propext, Classical.choice, Quot.sound]
'OAI.NumberTheory.ABC.abc.variants.quality' depends on axioms: [propext, Classical.choice, Quot.sound]
```

### Gate F, by hand

- The single `set_option` hit is prose. It is a tip in the module comment of
  `Transcendence/Shared/MvPolynomial/Norm.lean:18`, which mentions
  `set_option maxSynthPendingDepth`.
- The 2 macro hits are the `diag_bound` tactic, at
  `Transcendence/Tensor/Diagonal/Bound.lean:394,396`.
- The closure has 0 `axiom`, 0 `sorry`, 0 `native_decide`, 0 `implemented_by` or
  `@[extern]`, and 0 `unsafe def`. That was a separate grep, run before the build.
- There are two `opaque` declarations, `ABC/Witt/Vec.lean:45` and
  `Transcendence/Tensor/Diagonal/BoundCore.lean:37`. Both carry a witness proof,
  so they seal definitions and do not assume anything.

## Limits

These are the same as for [384](../384/README.md#what-this-does-not-show):
- no second kernel (`enable_nanoda: false` upstream);
- not sandboxed;
- the Lean proof certifies the theorem, not the preprint's argument.

The harness bug found on the way, unparsed `public import`, is described there as well.
