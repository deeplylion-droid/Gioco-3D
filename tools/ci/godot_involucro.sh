#!/usr/bin/env bash
# Involucro del comando `godot` nella CI (Build del gioco). Fa una cosa sola: se un'esecuzione --headless di Godot
# 4.7.2 crolla col bug noto del renderer finto (signal 11 in RID_Alloc::get_or_null, [2] 0x3e9207b), la rilancia
# UNA volta e lo scrive con un ::warning::. Ogni altra esecuzione, ogni altro crollo e ogni altro errore restano come
# sono, compreso il codice d'uscita. Perché e come si aggiorna: docs/tecnico/crash_renderer_finto.md
# (decisione del coordinatore, 22 dicembre: firma legata alla versione, solo headless, un solo rilancio).
set -u
VERO="${GODOT_BIN_DIR:-$HOME/godot-bin}/godot"
if [ ! -x "$VERO" ]; then
	echo "godot_involucro: manca $VERO" >&2
	exit 127
fi

headless=0
for a in "$@"; do
	[ "$a" = "--headless" ] && headless=1
done
if [ "$headless" -eq 0 ]; then
	exec "$VERO" "$@"
fi

# La firma: la versione esatta (l'indirizzo vale solo per questo eseguibile) e il punto del crollo. Senza ^: col
# crollo più thread scrivono insieme su stderr, e la riga del backtrace può arrivare attaccata ad altro testo.
FIRMA_VERSIONE='Engine version: Godot Engine v4\.7\.2\.stable\.official \(ed1daf0bf'
FIRMA_PUNTO='\[2\] 3e9207b \(main\+3a9207b\) - godot\(\) \[0x3e9207b\]'

DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT

# Esegue godot lasciando stdout e stderr separati come senza involucro, e ne tiene una copia in $DIR/uscita.
esegui() {
	: > "$DIR/uscita"
	rm -f "$DIR/o" "$DIR/e"
	mkfifo "$DIR/o" "$DIR/e"
	tee -a "$DIR/uscita" < "$DIR/o" &
	local p_o=$!
	tee -a "$DIR/uscita" < "$DIR/e" >&2 &
	local p_e=$!
	"$VERO" "$@" > "$DIR/o" 2> "$DIR/e"
	local codice=$?
	wait "$p_o" "$p_e"
	return "$codice"
}

esegui "$@"
codice=$?
if [ "$codice" -ne 0 ] && grep -Eq "$FIRMA_VERSIONE" "$DIR/uscita" && grep -Eq "$FIRMA_PUNTO" "$DIR/uscita"; then
	riga="$(grep -Em1 "$FIRMA_PUNTO" "$DIR/uscita")"
	echo "::warning title=Crash noto del renderer finto, rilancio una volta::passo ${GITHUB_ACTION:-?} (godot $*): $riga — vedi docs/tecnico/crash_renderer_finto.md"
	esegui "$@"
	codice=$?
fi
exit "$codice"
