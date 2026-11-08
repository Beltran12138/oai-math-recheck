# PSI Aaronson–Ambainis proof: statement check of `PrintedConjecture`

Date: 2026-11-08. Scope: one question only. Does `AaronsonAmbainis.PrintedConjecture` say
what Conjecture 6 of Aaronson–Ambainis says? This is not a build, an axiom audit, or a check
of the proof.

**Result: faithful (high confidence). This is one reader's single pass; there was no blind
control.**

## Why only this

The repository already does the machine side. It replays the proof on two kernels
(leanchecker and lean4lean), runs comparator (nanoda and the Lean kernel), and its
`#print axioms` report lists only the three standard axioms. It also ships a negative control:
a false statement with the kernel check switched off passes `lake build` and the axiom report,
and is rejected by the replayers. The repository leaves one question open: whether
`PrintedConjecture` says what the conjecture says, which it calls "for a reader to confirm".
This file is that reader's check.

## Pinned inputs

| item | pin |
|---|---|
| repo | `physical-superintelligence/aaronson-ambainis` @ `2a6ceaef872ae993708950f951989134084b851a` (the only commit, 2026-11-06T02:47:20Z) |
| `AaronsonAmbainis/Conjecture.lean` | sha256 `dd63776b831d110f41278692400653fac3001b166548e5c2a8971dd0dabd3a52`; `PrintedConjecture` at L57–72 |
| `AaronsonAmbainis/Comparator/Challenge.lean` | sha256 `edd52b53250ec4081f43321354d4c44fb905e1dd38dae1d30a670a9a4c407abd` |
| `comparator/config.json` | sha256 `8f7ba435bd831e8d9f998c58a72dbae301989aba63d42c855e9936dffc6c9756`. It lists four theorems and permits only `propext`, `Quot.sound` and `Classical.choice` |
| reference | arXiv e-print `0911.0996v3` (source tarball, sha256 `5cff7db19b58fc9f802e0513be1421c54350bd61f7824ca6ffb84aecc2c0582b`), `struc.tex` |

The source was fetched from arXiv directly. I did not check the statement against the
quotation in the repo's docstring, because a check that uses the checked party's own material
is not independent.

## Reference text

- **Numbering.** `struc.tex` L504–515 is `\begin{conjecture}` labelled `infconj`. The
  `conjecture` environment shares the `theorem` counter (L35), and so does `problem` (L43).
  Counting the shared-counter environments before it (problem L153, theorem L196,
  conjecture L275, conjecture L302, theorem L424), this one is number 6.
- **Agreement with the repo.** The text agrees word for word with the quotation in the
  docstring of `Conjecture.lean`.
- **Influence.** The definition is at L496–497: Inf_i[p] := E_{X∈{0,1}^N}[(p(X) − p(X^i))²].
  It carries no 1/2 or 1/4 factor.

## Item-by-item

| conjecture | Lean (`Conjecture.lean`) | match |
|---|---|---|
| p : ℝ^N → ℝ a polynomial of degree d | L58 `p : MvPolynomial (Fin N) ℝ`, `p.totalDegree ≤ d` | yes. The docstring argues that "≤ d" and "= d" are equivalent, because (ε/d)^7 decreases in d. Arbitrary rather than multilinear polynomials only widen the hypothesis class |
| 0 ≤ p(X) ≤ 1 on {0,1}^N | L59–61, with `true ↦ 1` and `false ↦ 0` | yes |
| E[(p − E p)²] ≥ ε | L63–66: both expectations are uniform averages `(∑ X …) / 2 ^ N`; `0 < ε` is stated at L62 | yes |
| ∃ i, Inf_i[p] ≥ (ε/d)^{O(1)} | L67–72: `X^i` is `Function.update X i (!X i)`; average of squared difference, no factor; bound `(ε / d) ^ 7` | yes, and stronger: a fixed exponent 7 and no hidden multiplicative constant is one instance of O(1) |

## Degenerate cases

- **d = 0.** In Lean `ε / 0 = 0`, so the bound becomes 0. But totalDegree ≤ 0 means p is
  constant. Its variance is then 0 < ε, so the hypothesis fails and the statement is vacuous.
- **N = 0.** `∃ i : Fin 0` is unsatisfiable. But the cube has one point, so the variance is
  0 < ε, and again the hypothesis fails.
- **ε large.** If ε > 1/4, no [0,1]-valued p meets the variance hypothesis, so the statement
  is vacuous there, as it is in the original.

## Comparator target

- `Main.lean:33` is `theorem aaronson_ambainis : PrintedConjecture`.
- `Comparator/Challenge.lean` restates it with `sorry`, and that file imports only
  `Conjecture.lean`.
- `Conjecture.lean` in turn imports only `Mathlib`.

## Not checked

- **Journal version.** The wording of Conjecture 1.7 in Theory of Computing 10 (2014) 133–166
  was not compared.
- **Other statements.** `ExplicitBound`, `ExplicitBoundImproved`, `FbsDegreeBound` and
  `ExplicitBoundPM` were not checked against their sources. `ExplicitBoundPM` uses the
  {−1,1} normalisation, with a /2 inside the influence, and corresponds to the PSI paper's
  Theorem 1.1, not to the conjecture.
- **Downstream consequences.** Nothing downstream was checked, such as Theorem 7 of AA
  (simulating quantum query algorithms), which is a human proof outside this repo.

## Limits

- **One reader, two passes.** The first pass compared the statement with the repo's own
  quotation. The second compared it with the arXiv source. Both readings are by Claude
  (Opus 5.5).
- **No blind control.** No independent referee and no mutant controls were used. With a
  single short definition, I judged them low value: the main risk was a misquoted
  conjecture, and the independent source rules that out.
- **What a pass does not mean.** Faithful means the proved statement is the conjecture. It
  says nothing about whether the proof is correct; that is what the kernel replays are for.
