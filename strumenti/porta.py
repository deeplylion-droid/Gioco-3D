#!/usr/bin/env python3
"""Unisce il lavoro di una squadra nel branch comune lavoro/stupore, in memoria (merge-tree + commit-tree).
Uso: porta.py <squadra> <sha o branch> "<riga su cosa porta>" [--ci] [--spingi]
Senza --spingi fa solo la prova e stampa lo SHA. Senza --ci il commit ha [skip ci]. Se ci sono conflitti li elenca, scrive i file coi
segni di conflitto in <scratchpad>/conflitti/ e si ferma; dopo averli sistemati a mano: --risolti=<cartella> (stessi percorsi del repo)."""
import os, shutil, subprocess, sys, tempfile
CONF = "/tmp/claude-0/s/039842774802/scratchpad/conflitti"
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
albero = righe[0].strip()
if r.returncode:
    fine = righe.index("") if "" in righe else len(righe)
    conf = sorted(set(x for x in righe[1:fine] if x))
    ris = next((a.split("=", 1)[1] for a in opz if a.startswith("--risolti=")), "")
    mancano = [c for c in conf if not ris or not os.path.exists(os.path.join(ris, c)) or "<<<<<<<" in open(os.path.join(ris, c), encoding="utf-8", errors="replace").read()]
    if mancano:
        shutil.rmtree(CONF, ignore_errors=True)
        for c in conf:
            os.makedirs(os.path.dirname(os.path.join(CONF, c)), exist_ok=True)
            open(os.path.join(CONF, c), "w", encoding="utf-8").write(git("show", albero + ":" + c, check=False).stdout)
        print("CONFLITTI (scritti in %s):" % CONF, *mancano, sep="\n  ")
        raise SystemExit(2)
    with tempfile.TemporaryDirectory() as d:
        amb = dict(os.environ, GIT_INDEX_FILE=os.path.join(d, "i"))
        def gi(*a):
            q = subprocess.run(["git", "-C", REPO, *a], capture_output=True, text=True, env=amb)
            if q.returncode: raise SystemExit(q.stderr)
            return q.stdout.strip()
        gi("read-tree", albero)
        for c in conf:
            gi("update-index", "--add", "--cacheinfo", "100644,%s,%s" % (gi("hash-object", "-w", "--", os.path.join(ris, c)), c))
        albero = gi("write-tree")
    print("conflitti risolti a mano:", *conf)
grandi = [l for l in git("ls-tree", "-r", "-l", albero).stdout.split("\n") if l and l.split()[3].isdigit() and int(l.split()[3]) > 50 * 1024 * 1024]
if grandi:
    raise SystemExit("file sopra i 50 MB:\n" + "\n".join(grandi))
msg = "Unione di %s: %s%s\n\n%s\n" % (squadra, riga, "" if "--ci" in opz else " [skip ci]", CODA)
nuovo = git("commit-tree", albero, "-p", base, "-p", sha, "-F", "-", stdin=msg).stdout.strip()
print("commit", nuovo)
if "--spingi" in opz:
    print(git("push", "origin", nuovo + ":refs/heads/lavoro/stupore").stderr.strip().split("\n")[-1])
