#!/usr/bin/env bash
# Involucro del comando `godot` nella CI (Build del gioco). Fa una cosa sola: se un'esecuzione --headless di Godot
# 4.7.2 crolla col bug noto del renderer finto (signal 11 in RID_Alloc::get_or_null o ::free, [2] 0x3e9207b o
# 0x3e91384), la rilancia
# UNA volta e lo scrive con un ::warning::. Ogni altra esecuzione, ogni altro crollo e ogni altro errore restano come
# sono, compreso il codice d'uscita. Perché e come si aggiorna: docs/tecnico/crash_renderer_finto.md
# (decisione del coordinatore, 22 dicembre: firma legata alla versione, solo headless, un solo rilancio).
# Dal 25 dicembre (coordinatore), sempre solo --headless e solo con questa versione di Godot, altri due casi dello stesso bug, che
# rompe il mucchio della memoria e fa crollare dove capita:
# - Godot crolla CHIUDENDOSI (134 o 139) quando la prova ha già scritto un risultato verde (la riga «PROVA FINITA: verde» di
#   tests/run.gd): vale il risultato, con un ::warning::;
# - la libreria C si accorge del mucchio rotto e ferma tutto («double free or corruption», «malloc(): ...»): un rilancio solo;
# - prima di crollare Godot ha scritto che la tabella dei RID è rotta (rid_owner.h): un rilancio solo, dovunque sia crollato.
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
# 3e9207b: RID_Alloc::get_or_null (la ricerca, visto in CI); 3e91384: RID_Alloc::free (il rilascio, visto con la sonda).
# Dopo il trattino Godot scrive il percorso con cui è stato lanciato («godot()» dal PATH, «/home/runner/godot-bin/godot()»
# dall'involucro): la firma non lo guarda.
# 3e18780-3e18a3f: RendererDummy::Utilities::free, che cerca il RID in ogni magazzino (RID_Owner::owns, senza lucchetto): la stessa corsa,
# vista in CI il 25 dicembre a 3e1888d, liberando un nodo mentre il thread caricava una zona.
FIRMA_PUNTO='\[2\] 3e9207b \(main\+3a9207b\) - .*\[0x3e9207b\]|\[2\] 3e91384 \(main\+3a91384\) - .*\[0x3e91384\]|\[2\] 3e18(7[89a-f]|[89][0-9a-f]|a[0-3])[0-9a-f] \(main\+3a18[0-9a-f]{3}\) - .*\[0x3e18[0-9a-f]{3}\]'

FIRMA_MEMORIA='double free or corruption|corrupted (size vs\. prev_size|double-linked list)|(malloc|free|realloc|munmap_chunk|malloc_consolidate)\(\): (invalid|corrupted|unaligned|unsorted|largebin|smallbin|mismatching|memory corruption)'

# Gli errori della tabella dei RID (core/templates/rid_owner.h) che la corsa lascia prima del crollo, che poi arriva dove capita, anche in un
# altro thread: visto in CI il 25 dicembre a 3e17b8a, in un thread del caricamento (CI 51857592445, gruppo 5).
FIRMA_TABELLA='Initializing already initialized RID|Attempting to initialize the wrong RID'

DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT

# Esegue godot con stdout diretto, come senza involucro (le righe dei test non passano da nessuna pipe: la Build
# 51039577674 con tutta l'uscita in una fifo aveva un load() di 9 ms nel controllo dei 5 ms), e una copia del solo
# stderr in $DIR/uscita: il crollo scrive lì «signal 11», «Engine version» e il backtrace.
esegui() {
	: > "$DIR/uscita"
	rm -f "$DIR/e"
	mkfifo "$DIR/e"
	tee -a "$DIR/uscita" < "$DIR/e" >&2 &
	local p_e=$!
	"$VERO" "$@" 2> "$DIR/e"
	local codice=$?
	wait "$p_e"
	return "$codice"
}

crollato() { [ "$codice" -eq 134 ] || [ "$codice" -eq 139 ]; }
questa_versione() { grep -Eq "$FIRMA_VERSIONE" "$DIR/uscita" || "$VERO" --version 2> /dev/null | grep -q '^4\.7\.2\.stable\.official\.ed1daf0bf'; }
# La prova era già finita, verde: il crollo è nella chiusura.
a_prova_finita() {
	crollato && grep -q '^PROVA FINITA: verde' "$DIR/uscita" && questa_versione || return 1
	echo "::warning title=Godot è crollato chiudendosi, a prova già verde::passo ${GITHUB_ACTION:-?} (godot $*): uscita $codice — vedi docs/tecnico/crash_renderer_finto.md"
}

esegui "$@"
codice=$?
a_prova_finita "$@" && exit 0
riga=""
if [ "$codice" -ne 0 ] && grep -Eq "$FIRMA_VERSIONE" "$DIR/uscita" && grep -Eq "$FIRMA_PUNTO" "$DIR/uscita"; then
	riga="$(grep -Em1 "$FIRMA_PUNTO" "$DIR/uscita")"
elif crollato && grep -Eq "$FIRMA_MEMORIA" "$DIR/uscita" && questa_versione; then
	riga="$(grep -Em1 "$FIRMA_MEMORIA" "$DIR/uscita")"
elif crollato && grep -q 'crashed with signal 11' "$DIR/uscita" && grep -Eq "$FIRMA_TABELLA" "$DIR/uscita" && questa_versione; then
	riga="$(grep -Em1 "$FIRMA_TABELLA" "$DIR/uscita")"
fi
if [ -n "$riga" ]; then
	echo "::warning title=Crash noto del renderer finto, rilancio una volta::passo ${GITHUB_ACTION:-?} (godot $*): $riga — vedi docs/tecnico/crash_renderer_finto.md"
	esegui "$@"
	codice=$?
	a_prova_finita "$@" && exit 0
fi
exit "$codice"
