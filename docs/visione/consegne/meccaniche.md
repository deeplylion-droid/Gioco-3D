# Meccaniche: che cosa c'è, come si usa, come si torna indietro

Squadra meccaniche, 24 dicembre 2026, branch `lavoro/meccaniche`. L'uso di ogni modulo è scritto in testa al suo file.

## Che cosa vive il giocatore

- **La lancia risponde.** Premi e l'acqua esce entro due tick. Col manometro in alto (1,6 s di riposo, poi un tic) parte il colpo: 2,7 litri in 0,18 s.
  Tenendo premuto esce il filo. Vicino a una vasca si versa piano, così le dosi si fanno a mano.
- **Colpisci dove guardi**, anche camminando di lato: un disco di 10 cm da 3 a 17,5 m. I litri arrivano dove arriva l'acqua che vedi.
- **Ogni materia risponde a modo suo:** lamiera, grata, vetro, piastrella, gomma, stoffa, la pelle di lei. Suono e ventaglio.
- **La sua acqua è la tua luce.** Si beve dove lei è passata negli ultimi 40 s, dalla bava, dalle medusine. Le caustiche corrono sui muri. Batte, accelera con lei,
  si spegne 1,5 s prima che esca. F (LB) la copre. Sparata, resta 15 s dove cade e la chiama.
- **Tre risposte.** Tre litri di chiara la respingono (calma 20 s). Tre litri dei suoi: chiude l'occhio e beve tre secondi, poi calma 40 s; se resti lì ti prende.
  Fermo e al buio: ti cerca al più quattro secondi e se ne va.
- **Il fiato** si trattiene da solo, accovacciato e fermo con lei entro 6 m: 7 s, 4 se hai corso.
- **Q o R3:** un tocco è mezzo giro; tenuto, corri avanti e guardi (e spari) dietro.
- **Mirino:** punto, anello, goccia, corona che si chiude col progresso.
- **La tanica bussa** (finale): `LanternaViva.attuale.bussa(n, ogni)`, `comanda(forza, battiti)`, `lascia()`, `LanternaViva.almeno(3.0)`; posata sul gancio,
  `WaterPack.copia_appesa()` con `batti`, `bussa`, `muori`. Non l'ho ancora vista appesa in scena.
- **Per la 0.8.0, spenta:** all'oblò del personale lei rifà i tuoi primi otto secondi con lo zaino.

## Numeri che valgono per tutti

| Cosa | Valore | Dove |
|---|---|---|
| Colpo / sputo / filo | 15 l/s per 0,18 s a 34 m/s · 6 l/s per 0,10 s a 20 · 3→6 l/s in 0,35 s a 27 | `water_pack.gd` |
| Bersagli: tocco, tenuta, sforzo | 0,5 · 3 · 8 litri, perdita 1 l/s | `water_hitbox.gd` |
| Luce viva | energia 2,8·√(l/20), portata 2,2 + 4·√(l/20) m, muore 0,10 l/s | `lanterna_viva.gd` |
| Richiamo | tabella dei segni, soglie 0,2 e 0,5 | `senso_di_lei.gd` |
| Risposte | 3 litri, beve 3 s, calma 20 e 40 s | `tre_risposte.gd` |
| Tregua fra due prese | 45 s | `AcquaDiLei.TREGUA` |

## Scelte approvate cambiate, e come si torna indietro

| Prima | Adesso | Interruttore |
|---|---|---|
| Carica di 0,35 s prima del getto (16 e 18 ottobre) | la pressione si accumula a riposo | `WaterPack.carica_vecchia = true` |
| Niente torcia (23 ottobre) | la tanica viva: niente fascio, non è gratis, ti tradisce | `LanternaViva.acqua_viva = false` |
| Mezzo secondo di getto la respinge; a portata ti prende (15 novembre) | contano i litri, che acqua è, e se ti sente o ti vede | `AcquaDiLei.senso_acceso = false` |
| «Serbatoio vuoto / pieno» a parole (17 dicembre) | la lancia tossisce, l'ago fa tic | `Hud.messaggi_zaino = true` |
| Oblò del personale: sbircia | come prima; «lei ti rifà» è pronta ma **spenta** fino alla 0.8.0 | si accende con `LeiTiRifa.acceso = true` |

## File di altri toccati

`player.gd` (sguardo, passo, tre nodi figli), `hud.gd` (mirino, frasi sul serbatoio), `acqua_di_lei.gd` (fase `BEVE` in fondo, `_ti_cerca`, `_su_getto` a litri,
tregua), `mente_lei.gd` (una parola: `BEVE` fra le fasi «fuori»), `liquid_fill.gdshader` (unito a quello di interfaccia), `medusine.gd` (una riga), `project.godot`
(azioni `copri` e `guarda_dietro`), `catalogo.gd` (rigenerato), `leva_grande.gd` e `sala_inseguimento.gd` (RispostaBersaglio su leva e paratie).

## Per chi costruisce le zone

- Una fonte di luce viva: `SciaViva.lascia(punto_a_pelo_d_acqua, litri, durata)`. Dopo il blackout serve ogni 90 s di cammino.
- Un'uscita di lei fuori da `AcquaDiLei` (fossa, tunnel): `LanternaViva.annuncia(1.5)` un secondo e mezzo prima.
- Un rumore: `SensoDiLei.rumore(punto, forza, &"causa", durata)`.
- Un bersaglio: `WaterHitbox` con una `classe` e un `RispostaBersaglio` sotto. Chi ha già il suo conto chiama `dichiara(k)`.
- Le materie si riconoscono dal nome del materiale (`Materie`): basta che il nome dica che cos'è. Per forzarla: meta `superficie` sul corpo.

## Che cosa manca

- **`test_enigma_giocattoli`: 91 controlli ok, 3 falliti**, tutti su un ostacolo solo, il cerchio in (0; 2,02) sul fondo della piscina: spinto 4 s contro quello, il pallone
  ci passa sopra (124 cm dentro, 58 sopra il fondo). L'enigma si risolve comunque. Succede uguale con `carica_vecchia`: la causa non è trovata.
- `test_mai_uno_scatto`: manca il campione di `pulci.gdshader` (atmosfera); i miei ci sono.
- Boccioli ed esche (lamiere, campane, boe): servono modelli e posti nelle zone.
- Interventi 7, 8, 9, 12 e il resto di 11: sono per la build delle zone nuove.
- Nessuno ha ascoltato i suoni nuovi: sono sintesi controllata solo nei livelli.
- Costo su una scheda video vera non misurato. La lanterna è una luce mobile con ombra e conta nel tetto delle due.
- L'opzione per chi soffre il mal di movimento (dissolvenza al posto del giro) non c'è ancora.
