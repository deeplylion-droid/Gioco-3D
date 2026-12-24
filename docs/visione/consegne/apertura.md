# Consegna: apertura (24 dicembre 2026)

## Che cosa c'è di nuovo per chi gioca
1. **La prima immagine del gioco**: nel nero, la tua mano sinistra nuda con una Polaroid nera, 4,1 s (`scripts/apertura/prologo_foto.gd`,
   sull'inquadratura di racconto `PrimaInquadratura`, la stessa con cui il gioco finisce).
2. **Il risveglio montato**: il nastro che ti lascia il polso (mani), l'occhio nell'acqua (post-camera, `ripresa_risveglio.gd`), il bagnino che
   preme tre volte e soffia (bambini-squalo). Le curve della ripresa partono da quando lui smette di premere (`annusa_da`).
3. **Dov'eri steso** resta il contorno a pastello arancione, e da lì orme bagnate piccole nella direzione in cui andrai.
4. **La traversata** (`scripts/apertura/traversata.gd`): la prima volta nella sala, dopo il lampo da nord e il silenzio. Il muro d'acqua, il vetro
   coperto, le otto colonne, la sua campana e i nove nastri, sei note, mezzo secondo di niente, il nastro che volta la bambola verso di te.
   Mai un comando tolto. Una volta per partita (salvata). Suono: un file solo, di sintesi (`tools/apertura/suono_traversata.py`).

## Tempi
Tutti in `scripts/apertura/copione_apertura.gd`. La traversata è una funzione del tempo, `vai_a(t)`: uguale ogni volta.

## Come si torna indietro
`PrologoFoto.acceso = false` · `RipresaRisveglio.accesa = false` · `Traversata.traversata = 1` (solo il mare) o `0` (niente).

## File di altri toccati
- `scripts/game/sala_principale.gd`: una riga, `SogliaApertura.monta(self)`.
- `scripts/player/mani_risveglio.gd`: aspetta la fine del prologo (due righe).
- `scripts/player/interactor.gd` e `scripts/risalita/risalita_gioco.gd`: solo per risolvere le unioni. Nel corridoio del fiume la lampada
  rossa in fondo resta ferma, perché la scena del bambino la deve spegnere; le altre due girano come prima.
- `ripresa_risveglio.gd` è copiato tale e quale da `lavoro/post-camera`; il resto di quel ramo non è unito qui (si scontra con le schermate di
  morte del regista: lo decide il coordinatore).

## Prove
`tests/apertura/test_copione.gd`, `test_traversata.gd`; scatti: `scatti_prologo.gd`, `scatti_mano_foto.gd`, `scatti_traversata.gd`.
