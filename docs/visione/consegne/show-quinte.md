# show-quinte: camerini, tana, teatro d'ombre, fossa

Il documento di partenza è `reparti/show_quinte.md`; qui c'è quello che è stato costruito davvero e che cosa è cambiato.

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
| `lastra.gd`, `spettacolo.gd` | i cartoni e i 92 secondi, poi «Due ombre» |
| `sipario.gd`, `dietro_il_telo.gd` | il sipario bagnato; la lavagna, i contorni, le orme |
| `presa_in_ombra.gd`, `corpo_ombra.gd` | la presa sul telo; il corpo-ombra del giocatore, SEGNAPOSTO di mani |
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
`scripts/risalita/risalita_gioco.gd` (squadra fiume: il vano della porta e il caricatore) · `tests/controllo_posizionamento.gd` (una riga in `ZONE`).
Strato 3D 10 (`TeloOmbre.STRATO`): il telo, perché la luce sul viso di lei non lo accenda.

## Da fare all'unione
- C3 è ancora aperta. La grata va messa quando c'è la vasca dello show, se no il gioco si blocca.
- `corpo_ombra.gd` cerca `res://scenes/player/corpo/corpo.tscn`: quando mani lo consegna, il segnaposto si toglie da solo.
