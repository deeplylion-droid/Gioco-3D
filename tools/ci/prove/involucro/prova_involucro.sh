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
prova crash_free "--headless --script x" 0 2 1 "il crash noto dal lato del rilascio ([2] 3e91384): rilanciato una volta"
prova crash_sempre "--headless --script x" 134 2 1 "il crash noto due volte: un solo rilancio, poi resta rosso col suo codice (134)"
prova altro_crash "--headless --script x" 134 1 0 "un altro signal 11 (altro indirizzo): nessun rilancio"
prova versione_diversa "--headless --script x" 134 1 0 "stesso indirizzo con un'altra versione di Godot: nessun rilancio"
prova errore "--headless --script x" 1 1 0 "un test fallito (uscita 1): nessun rilancio, stesso codice"
prova ok "--headless --script x" 0 1 0 "un'esecuzione buona passa com'è"
prova crash_sempre "--path x" 134 1 0 "senza --headless (Vulkan, export): passa diritto, nessun rilancio"
prova memoria "--headless --script x" 0 2 1 "il mucchio della memoria rotto a metà: rilanciata una volta, la prova passa, un ::warning::"
prova memoria_sempre "--headless --script x" 134 2 1 "il mucchio rotto due volte: un solo rilancio, poi resta rosso (134)"
prova tabella "--headless --script x" 0 2 1 "la tabella dei RID rotta e il crollo in un altro thread: rilanciata una volta, la prova passa, un ::warning::"
prova tabella_sempre "--headless --script x" 134 2 1 "la tabella rotta due volte: un solo rilancio, poi resta rosso (134)"
prova tabella_rossa "--headless --script x" 1 1 0 "la tabella rotta senza crollo, e la prova fallisce (uscita 1): nessun rilancio, resta rossa"
prova tabella "--path x" 134 1 0 "la tabella rotta senza --headless (Vulkan): resta rosso"
prova chiusura "--headless --script x" 0 1 1 "crollato chiudendosi a prova già verde: passa senza rilancio, un ::warning::"
prova chiusura_11 "--headless --script x" 0 1 1 "lo stesso con un signal 11 (139)"
prova verde_poi_1 "--headless --script x" 1 1 0 "la prova dice di aver fallito (uscita 1) dopo la riga verde: resta rossa"
prova chiusura "--path x" 134 1 0 "crollato chiudendosi senza --headless (Vulkan): resta rosso"
export VERSIONE=4.7.3.stable.official.abcdef012
prova memoria "--headless --script x" 134 1 0 "il mucchio rotto con un'altra versione di Godot: nessun rilancio"
prova tabella "--headless --script x" 134 1 0 "la tabella rotta con un'altra versione di Godot: nessun rilancio"
prova chiusura "--headless --script x" 134 1 0 "crollato chiudendosi con un'altra versione di Godot: resta rosso"
unset VERSIONE
# stderr lungo: passa intero, nello stesso ordine, e resta stderr (stdout resta stdout)
rm -f "$T/conta"
MODO=stderr_lungo GODOT_BIN_DIR="$T" bash "$INV" --headless --script x > "$T/out" 2> "$T/err"; c=$?
MODO=stderr_lungo bash "$T/godot" > "$T/out_vero" 2> "$T/err_vero"
if [ "$c" = 0 ] && cmp -s "$T/err" "$T/err_vero" && cmp -s <(grep -v '^uscita normale' "$T/out") <(grep -v '^uscita normale' "$T/out_vero") \
		&& [ "$(grep -c '^ERROR: riga' "$T/err")" = 3000 ]; then
	echo "  ok    3000 righe d'errore lunghe (3 kB): stderr intero e nell'ordine giusto, stdout a parte"
else
	echo "  FALLITO  stderr lungo (uscita $c, righe $(grep -c '^ERROR: riga' "$T/err"))"; falliti=$((falliti + 1))
fi
[ "$falliti" -eq 0 ] && echo "RISULTATO: involucro ok" || echo "RISULTATO: $falliti prove fallite"
exit $(( falliti > 0 ))
