# Come si lavora alla «build di stupore»

Vale per tutte le squadre dal 24 dicembre 2026. Prima leggi questo, poi `DECISIONI.md`, poi il documento del tuo reparto in
`docs/visione/reparti/`, poi le parti del GDD che ti riguardano (cercale con grep: è lungo).

## Chi decide

- L'autore del gioco ha dato piena delega creativa il 24 dicembre. Il direttore creativo è il coordinatore, la sessione che ti
  ha creato. Per questo lavoro la regola di CLAUDE.md «ogni scelta di design si discute prima con l'utente» è superata dal
  suo mandato; tutte le altre valgono.
- Non si scrive all'autore. I dubbi vanno al coordinatore insieme alla tua raccomandazione, e intanto si va avanti con quella.
- La visione è una direzione, non una gabbia: se dal vivo una cosa è brutta, o ne trovi una migliore, cambiala e dillo.
- **Giudica con gli occhi, non coi parametri.** Un effetto non è fatto quando il codice gira: è fatto quando lo scatto fa dire «wow»
  o fa paura. Guarda i tuoi scatti come un giocatore severo; se sembrano di un gioco economico, non consegnare.

## Proprietà dei file

- Ogni squadra ha i suoi file (tabella in `reparti/tecnica.md`, sezione 6). Nei file di un'altra squadra non si entra: si chiede a lei, o si passa da
  un modulo comune.
- File comuni (`project.godot`, `game_state.gd`, `game.gd`, `catalogo.gd`, `build.yml`, `lingua.gd`): modifiche minime, in
  righe separate, elencate nella consegna.
- Nella scena di un'altra zona si entra solo con `Innesti` (`DECISIONI.md`, regole tecniche): un file in `res://innesti/<zona>/`, mai una modifica.
- Preferisci file nuovi (scene, script, shader, risorse) a modifiche larghe di file grandi: le unioni restano semplici.
- Il GDD non si tocca: ogni squadra scrive le sue decisioni in `docs/visione/consegne/<squadra>.md`; nel GDD le porta il
  coordinatore. CLAUDE.md non si tocca.

## Git e CI

- Si parte dal branch comune `lavoro/stupore`; il tuo branch è `lavoro/<squadra>`. Riprendi `lavoro/stupore` ogni volta che il
  coordinatore lo dice e prima di consegnare (con un merge, mai riscrivendo la storia).
- Commit di lavoro: `[skip ci]` in fondo al titolo, per non riempire i runner (le squadre sono più di venti). **Il commit di consegna
  no**: deve far girare la CI.
- Messaggi in italiano, con le righe di attribuzione che ti dà la tua sessione. Mai nomi di modelli, chiavi, email. Mai file sopra
  50 MB. Mai push su `main` o su `lavoro/stupore`. Mai force-push.
- 429 al push: aspetta 10-30 secondi e riprova.
- Niente si cancella: quello che sostituisci va in una cartella `scartati/` esclusa dall'esportazione, oppure resta
  raggiungibile con un interruttore documentato.

## La macchina

- Prima cosa: `bash tools/setup_ambiente.sh` (Vulkan software, Xvfb, Godot 4.7.2, Blender) in sottofondo. Fa anche l'importazione.
- 4 core, 15 GB, nessuna scheda video. **Un solo processo pesante alla volta**: ogni Godot, Blender, import e test passa da
  `flock -o /home/user/tools/render.lock`. Due insieme fanno riavviare la macchina. La `-o` serve: senza, un Xvfb rimasto orfano si tiene il lock e
  blocca tutta la coda (è successo il 24 dicembre). Se la coda è ferma e non gira nessun Godot, `cat /proc/locks` e `fuser` dicono chi lo tiene.
- La sala principale intera non entra in memoria con le luci e la logica: si scatta per parti (`CLAUDE.md`, sezione Memoria).
- Prove brevi: uno script di misura deve finire in circa un minuto; un ciclo «cambio, scatto, guardo» deve durare pochi minuti. Se
  dura di più, riduci la scena (scena di prova col solo pezzo che ti serve), la risoluzione o i fotogrammi di attesa.
- Il disco e la macchina sono provvisori: spingi il lavoro sul tuo branch a ogni risultato.

## Economia (il lavoro è tanto e il credito è uno solo)

- Output corti: `| tail -5`, `grep` mirati, mai log interi. Più comandi indipendenti nella stessa chiamata.
- Niente attese attive: i comandi lunghi si lanciano in sottofondo e si riparte quando finiscono.
- Le immagini si guardano in fogli da 4-6 riquadri, larghi al massimo 1600 px.
- Non rileggere file già letti, non rifare prove già fatte, non chiedere conferme.

## Prove che servono per consegnare

1. **Prima e dopo**, dagli occhi del giocatore, stessa inquadratura e stesse luci, col preset alto; almeno uno anche col preset basso.
   Scatti veri del motore, mai immagini generate.
2. **La cartolina**: l'inquadratura più bella della tua parte, 1920×1080.
3. **Buio leggibile**: lo strumento delle metriche (`tools/luce/misura_luce.py`, `tools/luce/scatti_luce.sh`) dentro le soglie, lungo la strada.
4. Test vecchi della tua zona ancora verdi, più un test nuovo per ogni comportamento nuovo.
5. Controllo di posizionamento senza casi «da correggere», niente isole staccate, strade libere fino a 2 m.
6. Costo: draw call, luci con ombra, memoria delle texture prima e dopo; stima del costo sulla scheda del giocatore. Ogni effetto nuovo
   segue i preset (basso, medio, alto) e si spegne pulito.
7. Nessuna scritta nel mondo, niente di riconoscibile di altri giochi, nessuna violenza sui bambini.

## Consegna

Un solo messaggio al coordinatore (`send_message` a `@parent`), corto:
SHA, cosa vede o sente il giocatore di nuovo (3-6 righe), percorso del foglio degli scatti nel branch
(`docs/visione/scatti/<squadra>/`, jpg leggeri), file comuni toccati, scelte approvate cambiate e come si torna indietro, cosa manca.
Prima della consegna finale manda **una sola** anteprima, appena c'è il primo risultato che fa colpo: il coordinatore la guarda e corregge la
rotta quando costa ancora poco.
