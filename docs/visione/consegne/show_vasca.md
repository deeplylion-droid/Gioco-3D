# Consegna: la vasca dello show (squadra show-vasca)

Documento di partenza: `docs/visione/reparti/show_vasca.md`. Zona intera, costruita da codice.

## Stato: sospesa il 24 dicembre, va nella 0.8.0
Fermata dal coordinatore a lavoro non finito. **Non è una consegna: non è collaudata e non va unita com'è.** Si riprende quando lo dice lui (dal 30
dicembre). Il branch è `lavoro/show-vasca`, con dentro `lavoro/stupore` fino a f8864f49; dopo l'unione l'importazione non dà errori di script.

### Finito (scritto e giocabile da solo)
- La zona intera a scatola vera: tribuna, bordo, isola, palco, galleria, con vasca a specchio, seguipersona, sipario d'acqua e fondale.
- L'enigma del documento nuovo, le quattro tappe coi checkpoint, lo spettacolo, l'argano, la spina, l'ultima nota, l'applauso, la galleria, la
  morte «il bis», gli aiuti; undici animazioni di lei e la sigla in tre voci.
- Fogli di fotogrammi guardati: spettacolo, argano, ultima nota. Le scene si leggono; la lancia copriva lei e il suo viso.

### Scritto dopo, mai visto né provato
- La lancia che pende quando lei è in scena e torna su appena la usi (`RegiaShow._tieni_la_lancia`).
- La prima fila di cartone che si alza alle spalle, e le ciabatte sotto i sedili della prima fila. C'è la prova `pubblico`, mai lanciata.

### Prove: a che punto sono
| Prova | Ultimo esito |
|---|---|
| `test_rete_show.gd` (24 dicembre, dopo l'unione) | **38 bene, 1 no**: vedi il primo passo qui sotto |
| `test_show_vasca.gd` | era verde a pezzi (42/42, poi 19/19 e 7/7) **prima** delle ultime modifiche e dell'unione: da rifare tutta |
| F9 (`test_partenze_prova.gd vasca_show`) | 19/19 prima dell'ultima unione; in `menu_prova.gd` c'è stato un conflitto: da rifare |
| Posizionamento | 1 caso in `show_bordo`, 0 negli altri due, ma misurato **prima** di culle, scalette e tentacoli: da rifare |
| Buio leggibile (classe B) | sugli scatti vecchi: palco bene, cartolina 1 e isola **no**. Poi ho alzato la luce, non rimisurata |

### Manca
- Mai fatti: preset basso e medio, `test_mai_uno_scatto` coi campioni in `riscaldamento/show-vasca/`, `test_conti` e il bilancio, `controllo_varchi`, la CI,
  i suoni ascoltati, il foglio della morte.
- **Costo:** 1,2-1,6 milioni di triangoli col riflesso negli scatti vecchi, contro un tetto di 0,9. Luci in vista e MB di texture non contati.
- Gli scatti in `docs/visione/scatti/show-vasca/` sono della pianta vecchia: da rifare.
- Del documento non ci sono: il giubbotto da bambino nel gommone 1, l'ombra del giocatore sul soffitto, le quattro teste di mascotte, la figura
  vera del bambino col cubo, le ciabatte nelle altre file, la sigla che si sente sott'acqua, `MorbidezzaLei`.
- Il raccordo con `show_quinte`, che aspetta un varco a (−50; 2,6; 19,8) mentre il mio ingresso è a (−48; 2,6; 21,4), e il montaggio nella sala.

### Chiesto dal direttore creativo il 24 dicembre, letto a zona già chiusa: non fatto
- **L'ultima nota era la tua.** Leggere «Il tema» e i motivi 32-36 in `DECISIONI.md`, e `reparti/racconto.md` (2.2, 2.4, riga show_vasca della sezione 6).
  Dopo la nota giusta, un istante in cui lei ti guarda come si guarda un figlio, poi l'applauso.
- Sulla campana del Do un cappellino da festa impolverato con la balena: `Contrassegni.segno(&"balena", 0.05)`, sul branch `lavoro/racconto` (3663d936).
- La foto dal palco: è la diciassettesima, l'album dirà «17 su 16».
- Muri laterali non neri.
- Raccordi, da confermare alla ripresa: i camerini arrivano a (−48; 2,6; 21,8), e al giunto si toglie il pannello «BuioVasca» di show-quinte; dalla mia
  uscita un corridoio di servizio corto riporta sulla strada di oggi oltre la grata di C3, con checkpoint, il tutto dietro `RisalitaGioco.show_attivo`.

### I primi tre passi per riprendere
1. **Lei attraversa l'isola.** `test_rete_show.gd` conta 958 passi fuori dall'acqua: nella fase 11 di `ReteShow` torna a «casa» in linea retta, per esempio
   da (1,03; −1,22) a (−0,08; 0,19). Correggere la strada in `rete_show.gd`, non la prova.
2. Unire `lavoro/stupore`, importare, rilanciare tutto `test_show_vasca.gd` (anche `pubblico`), la F9 e il posizionamento nei tre stati.
3. Rifare i fogli con `film_show.gd` (spettacolo, argano, note, morte), poi gli scatti in tre preset, le misure di luce e il costo.

### Come si accende
Non è montata nel gioco: la strada normale non ci passa. Si apre solo da F9, «Vasca dello show», oppure con la scena
`godot/scenes/show/livello_show.tscn`. Se si unisce prima della 0.8.0 quella voce F9 compare: per toglierla basta la sua riga in `PARTENZE`
(`menu_prova.gd`). File comuni toccati: `scripts/ui/menu/menu_prova.gd` e `tests/controllo_posizionamento.gd`.

## Dove sta e come si apre
- `godot/scenes/show/vasca_show.tscn` (`VascaShow`), nel mondo a (−48; 0; −5), senza girarla. Confermato con `sonda_spazi.gd`.
- Da sola: `godot/scenes/show/livello_show.tscn`, partenza F9 «Vasca dello show».
- Ingresso: varco di 1,2 m in cima alla tribuna, mondo (−48; 2,6; 21,4). Uscita: fondo sud della galleria, mondo circa (−36; −3,2; 4).
- Interruttori su `VascaShow`: `attiva`, `spettacolo`, `con_spina`. `finito` quando la botola si apre.

## I pezzi
| File (`godot/scripts/show/`) | Che cosa fa |
|---|---|
| `rete_show.gd` | la regola senza nodi: rete dell'acqua, sigla, dove sta lei |
| `vasca_show.gd` | mette insieme la zona, tappe e checkpoint, la luce di `AcquaDiLei` |
| `regia_show.gd` | le scene: spettacolo, argano, spina, ultima nota, applauso, galleria, aiuti |
| `lei_show.gd` | il corpo di lei che segue la luce |
| `luci_show.gd` | seguipersona, fari, ribalta, sipario d'acqua |
| `morte_show.gd` | la morte in scena |
| `galleggio_show.gd` | stare a galla e risalire, senza toccare `player.gd` |
| `struttura_show.gd`, `arredo_show.gd`, `pubblico_cartone.gd`, `gommone_show.gd`, `cassa_show.gd`, `grata_show.gd`, `argano_show.gd`, `campane_show.gd`, `suoni_vasca.gd` | il resto |

## Come sono andate le regole
La zona segue la versione di `show_vasca.md` arrivata su `lavoro/stupore` il 24 dicembre (due culle, C sull'isola, l'acqua di lei). Prima di leggerla la
prova di tutti gli stati aveva già trovato gli stessi buchi della versione vecchia: chi correva passava senza il disco e senza B.

Aggiunte mie, che il documento non dice:
1. Chi dall'ultimo gommone torna sull'isola ritrova la luce e le casse. Senza, dopo la spina l'isola era un vicolo cieco.
2. Se il giocatore lascia l'isola durante la scena dell'argano, lei molla tutto e viene; i due gommoni si perdono lo stesso e il sipario si apre quattro
   secondi dopo, quando ha ripreso il 3 e il 4.
3. Gli aiuti: a 75 s fermi il faro lascia lei e indugia su quello che serve (A, poi il disco, poi B); a 240 s la grata si alza da sola. Le cinque ditate
   turchesi a 150 s non ci sono: gli aiuti li decide il regista.
4. Il corrimano del castello sta sotto la lente del seguipersona: davanti le tagliava la testa a metà con la sua ombra.

## Che cosa serve dagli altri
- **acqua:** la tabella con le 12 masse più vicine in `water_manager.gd`: la zona ne aggiunge 5.
- **meccaniche / mani:** quando ci sarà il nuoto comune, `galleggio_show.gd` si toglie (muove il giocatore da fuori, un passo prima di `player.gd`).
- **jilly-mente:** `morte_show.gd` tiene fermo l'orologio di `DeathSequence` finché la scena dura (3,4 s, poi 1,1), poi la lascia andare: nero,
  palpebre, canto e ripartenza restano i suoi. Se arriva `morte_lei.gd` ci entra da lì.
- **bambini-squalo:** la sagoma del cubo in cabina oggi è un cilindro nero con una sfera; le quattro teste di mascotte in platea non ci sono.

## Prove
`tests/squadre/show-vasca/test_rete_show.gd` (tutti gli stati, più un acrobata che salta 10,3 m e nuota) e `test_show_vasca.gd` (giocatore vero: `salti
acqua acrobata soluzione note spettacolo argano attacco tappe`). Scatti: `tests/show/scatti_show.gd`. Fogli di fotogrammi delle scene giocate:
`tests/show/film_show.gd`.
