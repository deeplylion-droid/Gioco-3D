# Regista: decisioni e consegna

Documento del reparto: `docs/visione/reparti/regista.md`. Qui le scelte fatte costruendo, dove sono diverse da lì, e come si torna indietro.

## Come funziona, in breve
- `scripts/regia/regista.gd` (autoload `Regista`): legge il giocatore dieci volte al secondo e dà i permessi. L'uso per le altre squadre è in testa al file.
- `scripts/regia/mente_regista.gd`: decide. Si prova senza scena: 200 partite finte da 110 minuti in 28 secondi.
- `assets/regia/curva.json` (tensione voluta per zona, tempi) ed `eventi.json` (il catalogo: `attivo: false` spegne un evento).
- `scripts/regia/regia_atto_uno.gd`: zone, eventi e colpi delle zone che esistono. Non tocca le scene degli altri: cerca gli oggetti per nome, e se uno non c'è più il suo evento non c'è.
- `scripts/game/vista.gd`: l'unico «lo sta vedendo?».

## Scelte diverse dal documento
| Cosa | Documento | Adesso | Perché |
|---|---|---|---|
| Eventi a partita | 22-31 | 17 in media (14-21), più i 10 colpi | L'attesa di 8-40 s si somma all'intervallo. Il vuoto più lungo resta 3 minuti e mezzo: non serve di più |
| Colpo 1 | finisce al tornello | ti segue fino alla saracinesca | Fra la vasca e il tornello c'è un metro: due o tre impronte sole |
| Risveglio da terra | 1,2 s | 3,7 s la prima volta della partita, 2,6 alla prima presa di ogni altro checkpoint, 0,6 s negli altri casi | Il cerotto e la mano hanno bisogno di mezzo secondo da soli |
| La luce di lei nel risveglio | non prevista | si allontana lungo la scia e torna nell'acqua | Dice chi ti ha riportato senza mostrarla |

## Come si torna indietro
`Regista.attivo = false` (gioco della 0.6.1), `Audio.nave_al_rollio = false`, `GameState.morte_varia = false`, `Cerotti.spenti = true`, `acceso = false` su ogni colpo, `attivo: false` su ogni evento.

## Prove
`test_regista_api`, `test_regista_mente`, `test_silenzio`, `test_cerotti`, `test_ordini`, `test_colpi`. Scatti: `scatti_risveglio.gd`, `scatti_risveglio_banco.gd`, `scatti_regia.gd`.

## Stato alla 0.7.0
Accesi nella partita: ordini e salvataggi, mente e permessi, silenzio vero, nave col rollio, «Ti rimette a posto», colpi 1 (orme), 2 (si è girata), 6 (un passo in più), tredici eventi dell'atto I.

Spenti, da vedere dal vivo prima di accenderli:
- colpi 3 (CAM 3), 8 (sei paia di piedi) e 9 (l'occhio nella lente): `Regista.colpi_in_prova`, vero solo dal banco F9 «Spaventi». Il 9 è bello negli scatti ma non è provato aspirando davvero; l'8 guida la serranda, che sta sulla strada, e i suoi scatti sono sovraesposti; il 3 non è mai partito col corpo della squadra mani;
- eventi `stanzino_fischietto`, `sala_orsacchiotto`, `sala_secchio`, `onde_pala`: `attivo: false` in `eventi.json`. Il codice gira nel test, la posa non l'ha vista nessuno.

Da sapere:
- colpo 1: negli scatti le orme davanti al tornello si leggono poco (pavimento scuro, lancia davanti);
- l'audio nuovo è controllato solo nei numeri, nessuno l'ha ascoltato;
- il banco F9 «Spaventi» non è mai stato aperto dal menu: sono provati `Regista.prova()` e la compilazione;
- il controllo di posizionamento sulle pose alternative non è stato lanciato.

## Per la 0.8.0
Fatto:
- **«Ti sei addormentato»** (`colpo_sonno.gd`, il colpo di cui si parla). Dopo 65 s senza toccare niente, in un posto sicuro (tensione voluta sotto 4,5, Regista in quiete, lei a più di 18 m, un metro e mezzo di pavimento piano, dopo i primi 4 minuti), gli occhi si chiudono in 6 s. A occhi chiusi canta quattro volte, da -24 a -4 dB, poi passi piccoli in cerchio e uno strappo. Il primo tasto li riapre: sei giocattoli in cerchio, il settimo sei tu, impronte dentro, un cerotto in più sul guanto. I comandi tornano in 1,5 s; il primo tasto non fa altro. Una volta per partita. Pausa e cambio di finestra azzerano il conto.
- **Il cerotto in più** si salva (`Regista.cerotti_regalati`) e si conta nel riepilogo: con zero prese c'è comunque un cerotto in fila, e il testo resta «mai».
- **Il foglio dei cerotti** (`foglio_cerotti.gd`): sulla scrivania dell'infermeria, accanto alla scatola. Ne mancano quanti ne hai.
- **Eventi delle altre zone** (`regia_zone.gd`): fiume (teste, festa, scatolone), infermeria (sala d'attesa, giostrina, cavallo, la tenda che respira: una delle tre finte grandi), rapide (sei paia di ciabattine), pozze (cerchi), torre (pallone), tunnel (bussa). Altoparlante e pappagallo sono spenti: nel fiume quegli oggetti non ci sono.
- **La caccia che cambia ritmo** (3.8, `battito_caccia.gd`): carica, doppia, veglia; mai due uguali di fila; avvicinamento 9-20 s. La prima è sempre quella di prima. Fuori dalla partita vera (`Regista.attivo = false`) è la caccia della 0.4.0. Manca la quarta mossa, «sotto» (si immerge e ti affianca): serve un'animazione di LeiTunnel.
- **Chi si perde** (3.9, `aiuti_strada.gd`): 75 s la lampada vicino al prossimo checkpoint esita e gocciola di là; 150 s piedini e impronte turchesi; 240 s una risatina; 360 s il cartello. **Per le squadre:** se la meta di un enigma non è il prossimo checkpoint, `AiutiStrada.meta = nodo` (e `null` quando è fatto); a ogni passo capito `Regista.progresso(&"id")`, che oggi non chiama nessuno.

Regola scritta: nessun colpo e nessun evento nell'abisso (tunnel, s 393-440) né dal tonfo del portello al titolo.

Da sapere: coi preset senza VoxelGI il pavimento degli spogliatoi è quasi nero, anche senza le cose del Regista; lì le impronte non si vedono.

Accesi e guardati: colpi 3 (CAM 3), 8 (sei paia di piedi), 9 (l'occhio nella lente). Acceso e provato senza schermo: 10 (bussa col tuo ritmo, `colpo_bussa.gd`).
Il 4 lo fanno le rapide (il traghetto), il 7 lo show (due ombre).
Spenti: `stanzino_fischietto` (visto: non si nota), `sala_secchio` (mai visto), `onde_pala` (vista: nel buio non si legge).

Mancano: colpo 5; tre modi di giocare; eventi delle zone nuove; mossa «sotto»; ripartire sul posto senza ricaricare il livello.

### I primi tre passi per riprendere
1. Dal banco F9 provare uno per uno colpi ed eventi spenti, e accendere solo quelli che funzionano; per l'8 rifare gli scatti con le luci vere (`scatti_regia.gd piedi`).
2. Ascoltare ninna nanna, cerotto e passo sul grigliato; rivedere le orme nel corridoio dopo il tornello (`scatti_regia.gd orme`).
3. Lanciare `controllo_posizionamento.gd` con le pose alternative, poi 3.8 e 3.9.

### La scaletta
Il ritmo di tutta la partita sta in `docs/visione/scaletta_080.md`. Le meraviglie passano da `Regista.chiedi_meraviglia`.
