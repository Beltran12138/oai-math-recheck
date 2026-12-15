/-
Dump the statement of one or more theorems, plus every `OAI.*` constant that
statement depends on, as one line per constant.

  lake env lean --run StatementDump.lean <module> <theorem>...

Run it once against the comparator challenge module and once against OpenAI's
solution module, then diff the two outputs.  That is gate C for families whose
statement contains a `structure`: re-declaring a structure in our own file
makes a new type, so the copy-and-defeq check used for family 325 cannot work.

What is compared, per constant: kind, universe parameters, type, and for
definitions the body.  Theorem bodies are never followed -- the challenge's is
`sorry` and the solution's is the proof, and neither is the statement.
Constants defined in a pinned dependency (Lean core, Mathlib and its packages)
are not dumped: both modules are built against the same pinned Mathlib, so
those are the same by construction.  Every other constant is followed.  Until
2026-12-15 the rule was "follow only names under `OAI`"; family 385 broke it,
because its statement lives in `BealConjecture.bealConjecture`, which the
solution re-declares outside `OAI`, so its body was never compared (gate E
caught this: a perturbed statement dumped identically).
-/
import Lean
open Lean

def kindOf : ConstantInfo → String
  | .axiomInfo _ => "axiom"
  | .defnInfo _ => "def"
  | .thmInfo _ => "theorem"
  | .opaqueInfo _ => "opaque"
  | .quotInfo _ => "quot"
  | .inductInfo _ => "inductive"
  | .ctorInfo _ => "ctor"
  | .recInfo _ => "rec"

/-- Constants this one points at that belong to the statement: the type always,
the body only for definitions, the constructors for inductive types. -/
def refsOf (ci : ConstantInfo) : Array Name :=
  let fromType := ci.type.getUsedConstants
  match ci with
  | .defnInfo d => fromType ++ d.value.getUsedConstants
  | .opaqueInfo d => fromType ++ d.value.getUsedConstants
  | .inductInfo d => fromType ++ d.ctors.toArray
  | _ => fromType

/-- Compare up to alpha-equivalence, as Lean's own `Expr` equality does.  Binder
names are not part of what a term means, and the auto-generated name of an
anonymous instance binder embeds the module it was elaborated in
(`inst._@.ComparatorChallenges.CrouzeixHilbert.…` vs `inst._@.OAI.Analysis.…`),
so leaving them in made identical statements dump differently. -/
partial def eraseBinderNames : Expr → Expr
  | .forallE _ t b bi => .forallE `_ (eraseBinderNames t) (eraseBinderNames b) bi
  | .lam _ t b bi => .lam `_ (eraseBinderNames t) (eraseBinderNames b) bi
  | .letE _ t v b nd => .letE `_ (eraseBinderNames t) (eraseBinderNames v) (eraseBinderNames b) nd
  | .app f a => .app (eraseBinderNames f) (eraseBinderNames a)
  | .mdata m e => .mdata m (eraseBinderNames e)
  | .proj s i e => .proj s i (eraseBinderNames e)
  | e => e

def render (e : Expr) : String := (eraseBinderNames e).dbgToString

def line (ci : ConstantInfo) : String :=
  let base := s!"{ci.name}\t{kindOf ci}\t{ci.levelParams}\ttype={render ci.type}"
  match ci with
  | .defnInfo d => base ++ s!"\tvalue={render d.value}"
  | .opaqueInfo d => base ++ s!"\tvalue={render d.value}"
  | .inductInfo d =>
    base ++ s!"\tparams={d.numParams}\tindices={d.numIndices}\tctors={d.ctors}\trec={d.isRec}"
  | _ => base

/-- Roots of the modules of pinned dependencies.  A constant whose defining
module starts with one of these is shared by construction and not followed. -/
def depRoots : List Name :=
  [`Init, `Std, `Lean, `Lake, `Mathlib, `Batteries, `Aesop, `Qq, `ProofWidgets,
   `Plausible, `ImportGraph, `LeanSearchClient]

def isDep (env : Environment) (n : Name) : Bool :=
  match env.getModuleIdxFor? n with
  | some i => depRoots.contains (env.header.moduleNames[i]!).getRoot
  | none => false

unsafe def main (args : List String) : IO UInt32 := do
  let some modStr := args.head?
    | IO.eprintln "usage: StatementDump <module> <theorem>..."; return 64
  let roots := args.tail.map String.toName
  if roots.isEmpty then
    IO.eprintln "no theorem names given"; return 64
  initSearchPath (← findSysroot)
  enableInitializersExecution
  let env ← importModules #[{ module := modStr.toName }] {}
  let mut seen : NameSet := {}
  let mut todo : Array Name := roots.toArray
  let mut out : Array String := #[]
  let mut missing := 0
  while todo.size > 0 do
    let n := todo.back!
    todo := todo.pop
    if seen.contains n then continue
    seen := seen.insert n
    match env.find? n with
    | none =>
      out := out.push s!"{n}\tMISSING"
      missing := missing + 1
    | some ci =>
      out := out.push (line ci)
      for r in refsOf ci do
        if !isDep env r && !seen.contains r then
          todo := todo.push r
  for l in out.qsort (· < ·) do
    IO.println l
  IO.eprintln s!"{out.size} constants dumped from {modStr}, {missing} missing"
  return (if missing == 0 then 0 else 1)
