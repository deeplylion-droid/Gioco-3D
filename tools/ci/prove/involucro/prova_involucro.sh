#!/bin/bash
# Prova di tools/ci/godot_involucro.sh con un godot finto: rilancia una sola volta e solo il crash noto del renderer
# finto con la versione giusta; tutto il resto passa com'è (codice d'uscita, stdout e stderr separati).
# Uso: bash tools/ci/prove/involucro/prova_involucro.sh   (esce con 1 se una prova non va)
set -u
QUI="$(cd "$(dirname "$0")" && pwd)"
INV="$QUI/../../godot_involucro.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp "$QUI/godot_finto.sh" "$T/godot"; chmod +x "$T/godot"
falliti=0
prova() {   # prova <modo> <argomenti> <codice atteso> <giri attesi> <warning attesi> <descrizione>
	rm -f "$T/conta"
	local out err c giri w
	out="$(MODO=$1 GODOT_BIN_DIR="$T" bash "$INV" $2 2>"$T/err")"; c=$?
	giri="$(cat "$T/conta")"; w="$(printf '%s\n' "$out" | grep -c '::warning')"
	if [ "$c" = "$3" ] && [ "$giri" = "$4" ] && [ "$w" = "$5" ] && ! grep -q '::warning' "$T/err" \
			&& printf '%s\n' "$out" | grep -q 'uscita normale' && ! grep -q 'uscita normale' "$T/err"; then
		echo "  ok    $6"
	else
		echo "  FALLITO  $6 (uscita $c, giri $giri, warning $w)"; falliti=$((falliti + 1))
	fi
}
prova crash "--headless --script x" 0 2 1 "il crash noto rilanciato una volta: il secondo giro va, la prova passa, un ::warning::"
prova crash_sempre "--headless --script x" 134 2 1 "il crash noto due volte: un solo rilancio, poi resta rosso col suo codice (134)"
prova altro_crash "--headless --script x" 134 1 0 "un altro signal 11 (altro indirizzo): nessun rilancio"
prova versione_diversa "--headless --script x" 134 1 0 "stesso indirizzo con un'altra versione di Godot: nessun rilancio"
prova errore "--headless --script x" 1 1 0 "un test fallito (uscita 1): nessun rilancio, stesso codice"
prova ok "--headless --script x" 0 1 0 "un'esecuzione buona passa com'è"
prova crash_sempre "--path x" 134 1 0 "senza --headless (Vulkan, export): passa diritto, nessun rilancio"
[ "$falliti" -eq 0 ] && echo "RISULTATO: involucro ok" || echo "RISULTATO: $falliti prove fallite"
exit $(( falliti > 0 ))
