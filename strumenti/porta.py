#!/usr/bin/env python3
"""Unisce il lavoro di una squadra nel branch comune lavoro/stupore, in memoria (merge-tree + commit-tree).
Uso: porta.py <squadra> <sha o branch> "<riga su cosa porta>" [--ci] [--spingi]
Senza --spingi fa solo la prova e stampa lo SHA. Senza --ci il commit ha [skip ci]. Se ci sono conflitti li elenca e si ferma."""
import os, subprocess, sys
REPO = "/home/user/Gioco-3D"
CODA = ("Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n"
        "Claude-Session: https://claude.ai/code/session_01Ub9Z8mJaiFbdfRfYi8QhGz\n")
BASE = "refs/remotes/origin/lavoro/stupore"

def git(*a, stdin=None, check=True):
    r = subprocess.run(["git", "-C", REPO, *a], input=stdin, capture_output=True, text=True)
    if check and r.returncode:
        raise SystemExit("git %s\n%s%s" % (" ".join(a)[:200], r.stdout[-2000:], r.stderr[-2000:]))
    return r

opz = [a for a in sys.argv[1:] if a.startswith("--")]
squadra, rif, riga = [a for a in sys.argv[1:] if not a.startswith("--")][:3]
git("fetch", "-q", "--filter=blob:none", "--shallow-since=2026-11-05", "origin", "+refs/heads/lavoro/stupore:" + BASE,
    "+refs/heads/lavoro/%s:refs/remotes/origin/lavoro/%s" % (rif, rif) if not all(c in "0123456789abcdef" for c in rif.lower()) else "+refs/heads/lavoro/stupore:" + BASE)
sha = git("rev-parse", ("origin/lavoro/" + rif) if git("rev-parse", "-q", "--verify", rif + "^{commit}", check=False).returncode else rif + "^{commit}").stdout.strip()
base = git("rev-parse", BASE).stdout.strip()
print("base", base[:8], "| porta", sha[:8], git("log", "-1", "--format=%s", sha).stdout.strip()[:100])
print(git("diff", "--stat=110", "%s...%s" % (base, sha)).stdout[-3500:])
r = git("merge-tree", "--write-tree", "--name-only", base, sha, check=False)
righe = r.stdout.split("\n")
if r.returncode:
    fine = righe.index("") if "" in righe else len(righe)
    print("CONFLITTI:", *sorted(set(x for x in righe[1:fine] if x)), sep="\n  ")
    raise SystemExit(2)
albero = righe[0].strip()
grandi = [l for l in git("ls-tree", "-r", "-l", albero).stdout.split("\n") if l and l.split()[3].isdigit() and int(l.split()[3]) > 50 * 1024 * 1024]
if grandi:
    raise SystemExit("file sopra i 50 MB:\n" + "\n".join(grandi))
msg = "Unione di %s: %s%s\n\n%s\n" % (squadra, riga, "" if "--ci" in opz else " [skip ci]", CODA)
nuovo = git("commit-tree", albero, "-p", base, "-p", sha, "-F", "-", stdin=msg).stdout.strip()
print("commit", nuovo)
if "--spingi" in opz:
    print(git("push", "origin", nuovo + ":refs/heads/lavoro/stupore").stderr.strip().split("\n")[-1])
