# show-quinte: camerini, tana, teatro d'ombre, fossa

Il documento di partenza è `reparti/show_quinte.md`; qui c'è quello che è stato costruito davvero e che cosa è cambiato.

## A che punto è (25 dicembre 2026): tappe 1 e 2 consegnate sul ramo, per la 0.8.0
Base: `lavoro/ottanta` (9ddfb51e, con la vasca). Prove verdi: costruzione e strada a piedi, fossa (30), paure (19), zona nella sala, ripartenza, 200 traversate,
«Mai uno scatto», partenze F9, texture, strati, attese. Strati e posizionamento (0 casi, nessuna eccezione) rifatti dopo l'unione.

**Il giro a piedi** (`test_giro_show.gd`, nella sala vera, un giocatore che sa la strada, mai preso): corridoio 0:06 · specchio 0:24 · costumi e tana 0:37 ·
spettacolo 2:37 · segni A e B con l'ombra rubata 3:20 · sfilata 3:38 · sipario 3:51 · scala e tribuna 4:06 · [lo spettacolo delle quattro, saltato] · galleria,
corridoio e magazzino altri 27 s.

**La porta verso la vasca** (`quinta_che_sale.gd`): una quinta di legno con un'onda, che sale con le corde quando la vasca è pronta. Prima, a vasca non caricata, si cadeva
nel vuoto. Messa anche la barriera fra il palco e il canale: a sipario aperto chi andava dritto finiva in acqua, sotto il palco.

**Dopo il collaudo di post-camera** (superato): la boa ha i suoi spicchi bianchi (mancavano proprio: la mesh univa pezzi con e senza indici; stesso difetto
corretto nelle stelle delle porte), si vede la cima a cui è appesa e i capi cadono lungo la stoffa. Entrando in platea chiama solo lei, in uno spillo di luce
(`SiparioBagnato.chiama`), che si spegne quando comincia lo spettacolo; la stoffa rimanda quel tanto che fa vedere le file. Dietro il telo bagnato la luce arriva al
viso e non alla pancia. La strada della platea misura 1,3 col medio e 2,3 col basso: sotto la soglia di 4, per scelta (una cosa sola che chiama).

La sedia da grandi è solida (spenta da seduti) e in mezzo alle tre file c'è un passaggio: ci si alza andando dritti. La rete della cabina è una lastra
sola (`rete_fili.gdshader`), i nastri hanno ognuno le sue pieghe, sulla parete dei ricambi ci sono le forme di due mani che mancano.

**Le due paure nuove** (prova: `test_show_paure.gd`)
- **L'ombra rubata** (`ruba_ombra.gd`, segno B, una volta per partita, 13 s, non ti prende). Silenzio; una mano da un metro e mezzo gonfia il telo;
  si accende il rosa e la mano, enorme, afferra la tua ombra e la porta via. La luce la segue e resta sul telo vuoto; lei si alza dalla fossa lì davanti. Nel suo palmo più alto si vede ancora la tua ombra che si dibatte
  (`ombra_palmo.gdshader`). Poi l'ombra ricade al suo posto. Si toglie con `OmbraEsca.ruba = false`.
- **Il riflesso che disobbedisce** (`gemella_giacca.gd`). Prima nello specchio non ci sei; ti volti e ci sei; resti fermo e il riflesso alza una mano, si gira e
  passa dai costumi: le grucce suonano dietro di te, ed è lì la porta. Se ci torni, è già lì, di spalle. Si toglie con `SpecchioGemello.disobbedisce = false`.

**Il resto:** sul tavolo della tana il cartamodello con gli spilli, ritagliato dalla sagoma arancione del corridoio del risveglio (il foglio dei ritagli è passato al muro); F9 «Camerini» e «Passerella»; corpo-ombra vero di mani
(`CorpoOmbra`; `corpo.tscn` non esiste); texture in VRAM; orme rosa sulla scala; il lumino (nono) nella tana; un invito a guardare la teglia dietro il telo (nessuno per treccia e fiocco: lo chiede racconto); il pavimento pulito e le due corde a 2,7 m, come la barca del finale; legno più chiaro dove si cammina.

**Costo:** specchio 0,97 milioni di triangoli col preset alto (era 1,6-1,8); foresta dei costumi 1,27; telo 1,1; lei fuori dalla fossa 1,7 (è il momento più caro). La zona aggiunge circa 27 MB di file importati
(12 MB di sorgenti nel progetto). **Luce della strada:** costumi 15, foresta 11, tana 8,6, macchina 7,9 (soglia 6), scala 4,9 (soglia 4). Restano fuori solo per la
tinta dominante (giallo o rosso oltre il 65%): sono le lampadine.

**Non provato o che manca**
- Le due paure nella sala vera e col suono: provate solo nella zona da sola, senza audio. Mai provate su una scheda vera.
- **Quanto si vede lei** (`misura_in_vista.gd`, chi gioca senza perdere tempo, sipario escluso): 43 s come ombra sul telo, 4 s col corpo vero. L'ombra è la regola del
  gioco: se si taglia, il giocatore non sa più quando è al sicuro.
- Per gli scatti, il renderer software non regge più la zona intera: `SENZA_TEATRO=1` o `SENZA_CAMERINI=1` (`scatti_show_quinte.gd`).
- I nastri dei costumi (`MultiMesh`) sono fuori dal controllo di posizionamento: lo shader li deforma. Guardati da vicino e corretti: i larghi si attraversavano.
- La posa nuova di lei fuori dalla fossa è quella di jilly-corpo (`incombe`): una mano alta con la tua ombra, l'altra aperta. Vista in uno scatto fermo, mai in movimento.

## Dove
Origine nel mondo (-53,5; 0; 30). Volume controllato con `tests/collaudo/sonda_spazi.gd`: x -62,3…-17,1, z 21,5…49,5, zero urti con la Risalita, le
pozze, il capannone, il deposito dei premi e la vasca dello show. Lo sbocco verso la vasca è un vano 1,3 x 2,2 m a (-48; +2,6; 21,8), verso -Z.
Davanti c'è un pannello nero provvisorio, `Teatro/BuioVasca`: lo toglie chi attacca la parte 2.

## I file
| File (`scripts/show_quinte/`) | Che cosa fa |
|---|---|
| `zona_quinte.gd` | il caricatore: thread, costruzione a pezzi, porta degli artisti (`AttesaZone &"show_quinte"`) |
| `quinte_show.gd` | monta la zona, i checkpoint, la sedia da grandi, da dove si riprende |
| `teatro.gd`, `telo_ombre.gd` e `.gdshader` | la sala nera; il telo che si bagna, si gonfia, diventa vetro, si apre |
| `seguipersona.gd` | il faro a manovella: è lo stesso nodo per la vasca dello show |
| `ombra_esca.gd`, `acqua_fossa.gd`, `lei_ombra.gd` | la regola; lei nella fossa in controluce; lei dietro il telo, solo ombra |
| `eventi_quinte.gd` | sei punti del Regista: gruccia, tosse, lampadina, nota, lamiera, fossa |
| `lastra.gd`, `spettacolo.gd` | i cartoni e i 92 secondi, poi «Due ombre» |
| `sipario.gd`, `dietro_il_telo.gd` | il sipario bagnato; la lavagna, i contorni, le orme |
| `presa_in_ombra.gd`, `corpo_ombra.gd` | la presa sul telo; il corpo-ombra del giocatore (quello di mani, più la lancia e il braccio che si tende) |
| `camerini.gd`, `specchio_gemello.gd`, `costumi_appesi.gd`, `occhi_ricambio.gd`, `campana_ricambio.gd`, `bocche_plastica.gd`, `nastro_vero.gd` | tutto quello che viene prima della platea |

I sorgenti stanno in `assets_src/show_quinte/`: `lei_ombra.py` (sei animazioni), `suoni.py`, `disegni.py`, `meshy_quinte.py` e `riduci.py`.

## La regola, in numeri
Finché la tua ombra è sul telo, lei è dietro il telo a tenerle la mano. Telo vuoto: 0,7 s, l'avviso di 3,5 s, 1,6 esce, 1,6 prende.
Luce 9 s e 1,5 che calano, buio almeno 3,2 s, segni a 0,75 · 4,83 · 8,23 m lungo la passerella. Sul primo tratto esce ma non prende.
Checkpoint 151 porta, 152 tana, 153 segno A, 154 segno C, 155 palco. Lo spettacolo non si rivede dopo una presa.

## Che cosa è cambiato rispetto al documento
- **Il getto sposta la boa** e l'occhio è esattamente dove stavi mirando. Ferma, la boa lo copriva.
- Il faro sta a x 0,9 e non a 0: al segno B l'ombra finiva sul bordo del telo.
- La stanza gemella è profonda 5,6 m: più in là c'è la scala di servizio.
- **Niente settimo letto** (`DECISIONI.md`): due corde tagliate e un rettangolo di pavimento pulito.
- Sotto le stelle delle porte ci sono i **contrassegni** del racconto; per il cubo il cartoncino col sorriso.
- L'omino arancione è alto come i piccoli; al muro la treccia e il fiocco non hanno il chiodo.
- La presa non mostra la fauce: la vedi in ombra sul telo, poi è la presa dolce di tutti (niente urlo, ninna nanna, cerotto).

## Come si torna indietro
`ZonaQuinte.attivo = false` (porta chiusa) · `QuinteShow.spettacolo` · `OmbraEsca.letale`, `.esca`, `.sfilata` · `SiparioBagnato.bagnato_trasparente`,
`.sorriso`, `.stringe` · `SpecchioGemello.gemello` · `NastroVero.nastro_vero` · `AcquaFossa.scena = null` (la presa di prima, con la fauce).

## File comuni toccati
`scripts/risalita/risalita_gioco.gd` (squadra fiume: il vano della porta e il caricatore) · `tests/controllo_posizionamento.gd` (una riga in `ZONE`) ·
`tools/ci/attese_ammesse.txt` (una riga per `zona_quinte.gd`).
Strato 3D 7 (`TeloOmbre.STRATO`, `1 << 6`): il telo, perché la luce sul viso di lei non lo accenda.
