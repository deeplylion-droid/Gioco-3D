#!/bin/bash
# Un godot finto per provare tools/ci/godot_involucro.sh senza Godot (MODO=crash|crash_free|crash_sempre|altro_crash|
# versione_diversa|errore|memoria|memoria_sempre|tabella|tabella_sempre|tabella_rossa|chiusura|chiusura_11|verde_poi_1|stderr_lungo|ok). Conta i giri nel file "conta" accanto a sé; il crollo stampa le righe vere del crash
# del renderer finto (con la riga del backtrace attaccata ad altro testo, come quando più thread scrivono insieme).
if [ "${1:-}" = --version ]; then echo "${VERSIONE:-4.7.2.stable.official.ed1daf0bf}"; exit 0; fi
n=$(cat "$(dirname "$0")/conta" 2>/dev/null || echo 0); n=$((n+1)); echo $n > "$(dirname "$0")/conta"
echo "Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org"
echo "uscita normale giro $n"
case "${MODO:-ok}" in
	crash|crash_free|crash_sempre|versione_diversa|altro_crash)
		if { [ "$MODO" != crash ] && [ "$MODO" != crash_free ]; } || [ $n -eq 1 ]; then
			v="v4.7.2.stable.official (ed1daf0bf001b61586d9930840f2f1394092c079)"
			[ "$MODO" = versione_diversa ] && v="v4.7.3.stable.official (abcdef0123456789)"
			f="[2] 3e9207b (main+3a9207b) - $0() [0x3e9207b]"   # come Godot: il percorso con cui è lanciato
			[ "$MODO" = altro_crash ] && f="[2] 1234567 (main+1234567) - $0() [0x1234567]"
			[ "$MODO" = crash_free ] && f="[2] 3e91384 (main+3a91384) - $0() [0x3e91384]"
			{ echo "handle_crash: Program crashed with signal 11"; echo "Engine version: Godot Engine $v"; echo "ERROR: Param$f"; } >&2
			exit 134
		fi
		exit 0;;
	memoria|memoria_sempre)   # il mucchio rotto a metà prova
		if [ "$MODO" = memoria_sempre ] || [ $n -eq 1 ]; then echo "malloc(): unaligned tcache chunk detected" >&2; exit 134; fi
		exit 0;;
	tabella|tabella_sempre)   # la tabella dei RID rotta, e il crollo in un altro thread
		if [ "$MODO" = tabella_sempre ] || [ $n -eq 1 ]; then
			{ echo "ERROR: Initializing already initialized RID"; echo "   at: get_or_null (./core/templates/rid_owner.h:236)"
			echo "handle_crash: Program crashed with signal 11"; echo "[2] 3e17b8a (godot+3a17b8a) - $0() [0x3e17b8a]"; } >&2
			exit 134
		fi
		exit 0;;
	tabella_rossa) echo "ERROR: Initializing already initialized RID" >&2; exit 1;;
	chiusura) { echo "PROVA FINITA: verde"; echo "double free or corruption (!prev)"; } >&2; exit 134;;
	chiusura_11) { echo "PROVA FINITA: verde"; echo "handle_crash: Program crashed with signal 11"; } >&2; exit 139;;
	verde_poi_1) echo "PROVA FINITA: verde" >&2; exit 1;;
	errore) echo "ERROR: un test fallito" >&2; exit 1;;
	stderr_lungo)   # 3000 righe d'errore lunghe e numerate, alternate a righe su stdout
		riga=$(printf 'x%.0s' $(seq 1 3000))
		for i in $(seq 1 3000); do echo "ERROR: riga $i $riga" >&2; [ $((i % 100)) -eq 0 ] && echo "stdout $i"; done
		exit 0;;
	*) exit 0;;
esac
