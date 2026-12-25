#!/usr/bin/env python3
"""Fa un commit che aggiunge o cambia file sopra un ref, senza checkout e senza worktree.

Uso: aggiungi.py <ref di partenza> <file col messaggio> <destinazione nel repo>=<file locale> [altre coppie...]
Stampa lo SHA nuovo sull'ultima riga. Non spinge niente. Le righe di attribuzione le aggiunge da solo.
"""
import os, subprocess, sys, tempfile
REPO = "/home/user/Gioco-3D"
CODA = ("Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n"
        "Claude-Session: https://claude.ai/code/session_01Ub9Z8mJaiFbdfRfYi8QhGz\n")

def git(*args, stdin=None, env=None):
    r = subprocess.run(["git", "-C", REPO, *args], input=stdin, capture_output=True, text=True, env=env)
    if r.returncode != 0:
        raise SystemExit("git %s: %s%s" % (" ".join(args), r.stdout, r.stderr))
    return r.stdout.strip()

base = git("rev-parse", sys.argv[1] + "^{commit}")
msg = open(sys.argv[2], encoding="utf-8").read().rstrip("\n") + "\n\n" + CODA
with tempfile.TemporaryDirectory() as d:
    env = dict(os.environ, GIT_INDEX_FILE=os.path.join(d, "indice"))
    git("read-tree", base, env=env)
    for coppia in sys.argv[3:]:
        if coppia.startswith("--togli="):   # toglie dal commit nuovo tutto quello che sta sotto un percorso (resta nella storia)
            sotto = git("ls-files", "--", coppia[8:], env=dict(env, GIT_WORK_TREE=REPO)).split("\n")
            for f in [x for x in sotto if x]:
                git("update-index", "--force-remove", "--", f, env=env)
            continue
        dest, locale = coppia.split("=", 1)
        if os.path.getsize(locale) > 50 * 1024 * 1024:
            raise SystemExit("sopra i 50 MB: " + locale)
        blob = git("hash-object", "-w", "--", os.path.abspath(locale))
        prima = git("ls-tree", base, "--", dest)   # un file che c'era resta eseguibile se lo era
        modo = prima.split()[0] if prima else "100644"
        git("update-index", "--add", "--cacheinfo", "%s,%s,%s" % (modo, blob, dest), env=env)
    albero = git("write-tree", env=env)
sha = git("commit-tree", albero, "-p", base, "-F", "-", stdin=msg)
print(git("diff", "--stat", base, sha))
print(sha)
