#!/bin/bash
# Un godot finto per provare tools/ci/godot_involucro.sh senza Godot (MODO=crash|crash_sempre|altro_crash|
# versione_diversa|errore|ok). Conta i giri nel file "conta" accanto a sé; il crollo stampa le righe vere del crash
# del renderer finto (con la riga del backtrace attaccata ad altro testo, come quando più thread scrivono insieme).
n=$(cat "$(dirname "$0")/conta" 2>/dev/null || echo 0); n=$((n+1)); echo $n > "$(dirname "$0")/conta"
echo "Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org"
echo "uscita normale giro $n"
case "${MODO:-ok}" in
	crash|crash_sempre|versione_diversa|altro_crash)
		if [ "$MODO" != crash ] || [ $n -eq 1 ]; then
			v="v4.7.2.stable.official (ed1daf0bf001b61586d9930840f2f1394092c079)"
			[ "$MODO" = versione_diversa ] && v="v4.7.3.stable.official (abcdef0123456789)"
			f="[2] 3e9207b (main+3a9207b) - godot() [0x3e9207b]"
			[ "$MODO" = altro_crash ] && f="[2] 1234567 (main+1234567) - godot() [0x1234567]"
			{ echo "handle_crash: Program crashed with signal 11"; echo "Engine version: Godot Engine $v"; echo "ERROR: Param$f"; } >&2
			exit 134
		fi
		exit 0;;
	errore) echo "ERROR: un test fallito" >&2; exit 1;;
	*) exit 0;;
esac
