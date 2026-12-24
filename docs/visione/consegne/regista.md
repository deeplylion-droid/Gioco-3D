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
