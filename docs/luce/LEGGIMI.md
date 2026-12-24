# La luce, per le squadre delle zone

Il perché sta in `docs/visione/reparti/luce.md`. Qui solo come si usa.

## In cinque righe
1. La zona ha una `ZonaLuce` (una o più scatole) e le sue schede in `godot/scripts/luce/schede/<zona>_viva.tres`, `_morta`, `_nera`, `_festa`, `_lei`: riempimento in due colori, esposizione, contrasto, nebbia, fuoco. Le scrive `RegiaLuce`, che sfuma da sola; nessun altro tocca `Environment` ed esposizione.
2. **Una chiave sola**, con l'ombra e un motivo che si vede: `RegiaLuce.chiave(self, da, mira, ColoriLuce.TEMPESTA, 20.0, {"sagoma": &"croce_oblo"})`. Poi un controluce dietro la meta (`"ruolo": &"contro"`), poi un accento.
3. I colori solo da `ColoriLuce`. Il rosa solo da `LuceDiLei` (`colore`, `pulsa()`, `battito`), e solo dove c'è lei.
4. Ogni luce ha un ruolo: `RegiaLuce.ruolo(l, &"chiave" | &"contro" | &"accento" | &"pratica")`. La lampada che si vede è `pratica` e resta al 40%: non si alza mai. Si aggiunge da dove viene la luce.
5. Al massimo 28 luci per ogni VoxelGI (oltre 32 il rimbalzo di tutte crolla): gli accenti ne stanno già fuori. In vista: 8 con l'ombra, 2 che si muovono.

## Regia
`RegiaLuce.imposta_stato(&"sala", &"nera")`, `RegiaLuce.spegni_fila(&"gruppo", 0.4)` (mai le luci con la meta `luce_strada`), `RegiaLuce.fissa(scheda)` e `libera()`, `RegiaLuce.imposta_fattore(&"pupilla", 1.2)`, `RegiaLuce.buio`. Segnali `lampada_spenta`, `lampada_accesa` (il relè), `LuceDiLei.colpo` (il cuore). Chi muove lei: `LuceDiLei.segnala(self, vicinanza, punto)` a ogni fotogramma, oppure il gruppo `lei_nell_acqua`; `LuceDiLei.trattieni(self, true)` ferma il cuore.
Negli shader: `global uniform float lei_battito; global uniform vec4 lei_dove; global uniform vec3 lei_rosa;`.

## Misurare
```
tools/luce/scatti_luce.sh zona=tecnici cartella=/tmp/prova viste=tutte stati=viva,morta
tools/luce/scatti_luce.sh scena=res://scenes/mia.tscn cartella=/tmp/prova viste="0,1.6,5,0,-5;2,1.6,1,90,0"
/home/user/tools/blender-venv/bin/python tools/luce/misura_luce.py /tmp/prova --cartoline docs/luce/cartoline.json --foglio /tmp/foglio.jpg
```
Le cartoline (`docs/luce/cartoline.json`): almeno due per zona, entrata e uscita, con classe (C, L, B, N), `stati`, `meta` (il riquadro della porta: x, y, larghezza, altezza da 0 a 1) e `lei` (dove passa la sua luce).

| Classe | Sotto 4 | Mediana | P95 | P99 | Strada |
|---|---|---|---|---|---|
| C chiara | ≤ 35% | ≥ 8 | ≥ 35 | ≥ 55 | ≥ 10 |
| L leggibile | ≤ 53% | ≥ 3,5 | ≥ 25 | ≥ 40 | ≥ 6 |
| B buia | ≤ 65% | ≥ 2,5 | ≥ 14 | ≥ 30 | ≥ 4 |
| N nera | libera, 4 s al massimo | | | | |

Meta almeno 2 volte più chiara di quello che ha intorno. Tinta dominante non oltre il 65% dei pixel colorati (85 se è l'azzurro della tempesta: gli scatti approvati arrivano a 82), una seconda almeno all'8%. Bruciato meno dell'1,5%, lampi esclusi. **Con `stati=riempimento` e `--riempimento` la zona deve bocciare**: il riempimento dà un verso ai piani, a far vedere è la chiave.

## Tornare indietro
`RegiaLuce.attiva = false` rimette tutto com'era nella 0.6.1.
