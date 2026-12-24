# Consegna della squadra luce (in corso)

Come si usa: `docs/luce/LEGGIMI.md`. Il perché: `docs/visione/reparti/luce.md`.

## Decisioni prese
1. **Un banco solo.** `RegiaLuce` è l'unico a scrivere esposizione, contrasto dell'AgX, luce ambiente, nebbia volumetrica e fuoco. Dove non c'è una `ZonaLuce` non tocca niente.
2. **Le lampade che si vedono restano al 40%** (scelta dell'autore). La luce che fanno, quando è la chiave della stanza, è piena: nel corridoio e nei tecnici il tubo è quello di prima, il muro no.
3. **Al massimo 28 luci in ogni rimbalzo.** Il motore ne conta 32 e la sala ne aveva una novantina: il lampo e la luna non rimbalzavano più.
4. **La luna sta a nord e respira.** Il cerchio della cupola cade sulla vasca di lei, che resta in controluce; le ombre dei costoloni le girano intorno e arrivano ai piedi di chi entra.
5. **Sala: dei 29 tubi ne vivono 4, delle 20 rosse ne restano 5, sulle uscite.** Gli altri sono appesi, spenti. Dopo il blackout 8 rosse a 30 cm da terra, dietro le cose.
6. **Il colore della nebbia viola non schiaccia più i neri**; la nebbia sullo schermo resta quella scelta dall'autore: la sua forza segue l'esposizione.
7. **Un rosa e un cuore soli** (`LuceDiLei`): 55 battiti al minuto quando è lontana, 140 quando è addosso, fermo mentre trattiene il fiato. La sua luce sott'acqua fa ombra: le sbarre dei grigliati girano intorno al giocatore.
8. **L'azzurro della tempesta può arrivare all'85% della tinta** (per gli altri il limite è 65): negli scatti approvati dall'autore arriva a 82.

## Scelte approvate cambiate, e come si torna indietro
| Cosa | Prima | Indietro |
|---|---|---|
| Tutta la luce nuova | 0.6.1 | `RegiaLuce.attiva = false` |
| Neon e rosse della sala di ottobre | 29 e 20 accese | `LuciSalaRegia.NEON_VIVI`, `ROSSE_VIVE` |
| Luce di lei sott'acqua (15 novembre) | 2,6, portata 4,5, senza ombre | `AcquaDiLei.GABBIA`, `LUCE_SOTTO`, `LUCE_SOTTO_PORTATA` |
| Lampo del risveglio | al 40% | `VarianteLuci._fattore_di` |
| Lumini da notte | non c'erano | `LuminoNotte.attivi = false` |
