#!/usr/bin/env python3
"""Transitive import closure of one or more OAI modules inside a sparse,
partial clone of openai/math.  Widens the sparse checkout round by round until
every OAI.* import is present.  Prints the closure and every non-OAI import root.

usage: closure.py <upstream-checkout> <Module> [<Module> ...]
"""
import re, subprocess, sys
from pathlib import Path

up = Path(sys.argv[1]); roots = sys.argv[2:]
lean = up / "lean"
# Lean module-system forms too: `public import X`, `public meta import X`,
# `import all X`.  A bare-`import` pattern silently drops them, under-counting
# the closure (502 of 1,082 modules for family 384 on 0a7d702).
IMP = re.compile(r"^\s*(?:(?:public|private)\s+)?(?:meta\s+)?import\s+(?:all\s+)?(\S+)", re.M)

def path_of(m):  # OAI.A.B -> lean/OAI/A/B.lean ; ComparatorChallenges.X likewise
    return lean / (m.replace(".", "/") + ".lean")

def sparse_add(paths):
    sc = up / ".git/info/sparse-checkout"
    cur = set(sc.read_text().split())
    new = {"/" + str(p.relative_to(up)).replace("\\", "/") for p in paths} - cur
    if not new:
        return 0
    sc.write_text("\n".join(sorted(cur | new)) + "\n")
    subprocess.run(["git", "-C", str(up), "read-tree", "-mu", "HEAD"], check=True)
    return len(new)

seen, ext, missing = set(), set(), set()
todo = list(roots)
for rnd in range(200):
    want = [m for m in todo if m not in seen]
    if not want:
        break
    absent = [path_of(m) for m in want if not path_of(m).exists()]
    if absent:
        sparse_add(absent)
    nxt = []
    for m in want:
        seen.add(m)
        p = path_of(m)
        if not p.exists():
            missing.add(m); continue
        for i in IMP.findall(p.read_text(encoding="utf-8")):
            r = i.split(".")[0]
            if r in ("OAI", "ComparatorChallenges"):
                nxt.append(i)
            else:
                ext.add(r)
    todo = nxt

oai = sorted(m for m in seen if m not in missing)
print(f"closure modules: {len(oai)}")
dirs = {}
for m in oai:
    d = "/".join(m.split(".")[:3])
    dirs[d] = dirs.get(d, 0) + 1
for d, n in sorted(dirs.items()):
    print(f"  {n:5d}  {d}")
print("external import roots:", " ".join(sorted(ext)))
print("missing (imported but no file):", " ".join(sorted(missing)) or "none")
size = sum(path_of(m).stat().st_size for m in oai)
lines = sum(path_of(m).read_text(encoding="utf-8").count("\n") for m in oai)
print(f"closure size: {size} bytes, {lines} lines")
Path(up / "closure.txt").write_text("\n".join(oai) + "\n")
if missing:
    sys.exit(1)
