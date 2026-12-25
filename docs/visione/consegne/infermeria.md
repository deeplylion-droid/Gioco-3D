# Infermeria e pozze: consegna (24 dicembre)

## Nella 0.7.0
- **La vetrata**: tolto un colore, la stanza perde la sua luce; i neon muoiono con qualunque colore, così non dicono la soluzione. Ritorno: `VetrataPozze.attiva`.
- **La sala d'attesa** con la riga di marea, lo schermo lungo con le lastre e la porta in due tempi. Ritorno: `SalaAttesa.attiva`, `infermeria_gioco.marea`, `due_tempi`.
- **La morte «La visita»** (causa `medusa_sotto`).
- Le soluzioni non cambiano: 4-1-7; turchese, viola, arancione. Niente settima sedia (DECISIONI).

Correzioni del 24 sera (controllo di posizionamento): cestino contro il muro e con la sua collisione; l'agnellino è seduto sopra la seggiolina,
davanti allo schienale, con le gambe stese; il tubo dello schermo scende sul bordo di sopra della cassetta del pulsante.

File di altre squadre toccati: `death_sequence.gd` (`_visita`), `game_state.gd` (`presa_dolce`), `audio.gd` (niente stinger per `medusa_sotto`),
`catalogo.gd`, `acqua_di_lei.gd` (`causa_mano`), `negatoscopio.gd`.

## Per la 0.8.0: scritto, sul branch `lavoro/infermeria`, NON in questa build
| Cosa | Dove | A che punto |
|---|---|---|
| Specchio, pianola, mosca cieca, applauso, mano tesa | `scripts/game/gesti_pozze.gd` | `test_mosca_cieca` passa; visti gli scatti di sandaletti, mosca cieca e applauso; la mano tesa no |
| Passa sotto la grata, la cassaforte risponde | `scripts/risalita/pozzetto_infermeria.gd` | le nocche hanno il test; l'occhio ingrandito non è stato rivisto |
| «Ti ricovera» | `scripts/risalita/ricovero_infermeria.gd` | le tre volte funzionano; la tenda che si chiude davvero è appena cambiata e non è stata guardata |
| Il fonendoscopio | `scripts/risalita/orecchio_infermeria.gd` | funziona; da quando ti chini ad ascoltare, `test_ricovero` ha 2 controlli rossi sul coniglio |

I primi tre passi:
1. Unire `lavoro/stupore` in `lavoro/infermeria` (qui l'agnellino è seduto in un altro modo: tenere questa versione), poi `test_ricovero`: il coniglio
   non si riesce ad ascoltare subito dopo che l'agnello è scappato.
2. Scatti con `scatti_ricovero.gd` (volta 0, 1, 2, 3) e `scatti_gesti_pozze.gd` (`offre`): la tenda chiusa con l'ombra dell'agnello, la mano tesa, l'occhio nella grata.
3. Campioni in `riscaldamento/infermeria/`, bilancio della zona, controllo di posizionamento e dei varchi, `test_strada`, poi la consegna.

Mai cominciati: il rosa aspirabile a enigma risolto (acqua viva) e il cartello «vietato correre».
