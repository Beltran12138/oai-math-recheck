# Family 382, Schanuel: not checked — one module needs more than ~135 GB to compile

Upstream: [openai/math](https://github.com/openai/math) @
`0a7d702ba75db81ba09de7600adeefcd637588c1` (merge of PR #8, 2026-12-12 17:28Z)
· statement `lean/ComparatorChallenges/Schanuel.lean`
· proof: import closure of `OAI.NumberTheory.Transcendence.Schanuel`, 5,985 modules /
  1,409,441 lines (see [`family.conf`](family.conf))
· family page `lean/docs/382.md`. The e-and-π statement of the same family is checked
  separately in [`../382-epi`](../382-epi/) (gates A–E pass).

**Result: incomplete.** On a 128 GiB machine, 5,964 of the closure's 5,984 OAI modules
compiled. One module, `OAI/NumberTheory/Transcendence/Deep/Absolute/PPOmegaAction.lean`
(105 lines), did not: compiled alone, its `lean` process reached 121 GiB resident after 30
minutes and was still growing when we stopped. The 20 uncompiled modules include the Schanuel
theorem itself; we did not check how many of them depend on `PPOmegaAction`. **No gate ran, so this page says nothing about whether the proof is
correct.** It records a reproducibility problem.

## What happened

| where | memory | result |
|---|---|---|
| GitHub-hosted runner, run 49462812086 | runner default | lost contact after 2 h, no build log (see `../382-epi`) |
| WSL2, 4 parallel `lean` | 32 GiB + 8 GiB swap | 5 `lean` processes exited 137, swap full (`local-mem.log`); `exit=1 wall=606m14s` ([`logs/local-recheck.log`](logs/local-recheck.log) lines 135–143) |
| WSL2, serial | 44 GiB + 48 GiB swap | one `lean` held 44 GiB RAM and 35 GiB swap for 5.6 h with no new module, then the host session ended it ([`logs/local-mem.log`](logs/local-mem.log), 2026-12-16 11:39–17:17Z) |
| AWS r7i.4xlarge, 8 parallel then serial | 128 GiB + 16 GiB swap | 5,964 modules compiled; one `lean` killed by the OOM killer in the parallel phase; `PPOmegaAction` alone at 121 GiB RSS, stopped by us ([`logs/aws-console.log`](logs/aws-console.log), [`logs/aws-ssh.txt`](logs/aws-ssh.txt)) |

The local `build.log` of the serial runs is empty, so on WSL we could not name the module.
On AWS `ps` named it (`aws-ssh.txt`):

```text
174499    1795 127130484 …/bin/lean …/OAI/NumberTheory/Transcendence/Deep/Absolute/PPOmegaAction.lean -o …
```

That is pid, seconds elapsed (1,795), and resident set in KiB (127,130,484 KiB ≈ 121 GiB). The
memory lines in `aws-console.log` show the same process taking the machine from 15 GiB used
(06:04Z) to 126 GiB used plus 8.6 GiB swap (06:34Z), with no new `.olean` in that time.

We stopped at our pre-set limit (more than 120 GB and still rising) and terminated the instance.
How much memory the module needs, and whether it finishes at all, we do not know.
The lower bound from these runs is about 135 GB (128 GiB RAM plus the swap in use).

## The module

`PPOmegaAction.lean` is short. Two lemmas carry `set_option maxHeartbeats 4000000 in`
(20 times the default), `trunc_preserves` and `snTruncate_zero`. Both are category-level
rewriting with `congrArg … |>.trans`. We have not isolated which declaration uses the memory.
`PPProjective.lean` in the same directory also raises the limit (`maxHeartbeats 1200000`).
Which module the OOM killer hit in the parallel phase on AWS, the logs do not say.

The upstream repository states no hardware requirement for building, as far as we found
(`lean/docs/*.md`, `README.md`; its only workflow is `lock-prs.yml`).

## What would settle it

A machine with more memory, 256 GiB or more, or a narrower reproduction that elaborates only
`PPOmegaAction` with memory profiling. We have not done either.
