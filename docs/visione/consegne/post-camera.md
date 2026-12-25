# post-camera: finitura, lente, camera

## Le firme (definitive dal 24 dicembre)
Tutte statiche: si chiamano da ovunque, senza cercare nodi; senza schermo non fanno niente. La spiegazione completa sta in
testa a ogni file. Nessuno mette più un `CanvasLayer` a schermo intero, né scrive su `player.camera`.

| Serve | Si chiama | File |
|---|---|---|
| Il colore della zona | `LutViva.grado(&"tunnel", 2.5)`, o la meta `&"grado"` sull'Environment, o una `ZonaRegista` con lo stesso id | `addons/grafica/lente/lut_viva.gd`, `gradi.json` |
| Il corridoio che si torce | `Lente.torsione(gradi, metri: Vector2, fuga := Vector2(0.5, 0.5))` | `addons/grafica/lente/lente.gd` |
| Vetro appannato | `Lente.condensa(quanto, da := Vector2.DOWN, secondi := 0.5, luce := Color.BLACK)` | |
| Palpebre | `Lente.palpebre(chiuse, secondi := 0.3)` | |
| Garza, pollice | `Lente.copri(maschera, quanto := 1.0, secondi := 0.4, dove := Rect2(0, 0, 1, 1))` | |
| L'occhio a metà nell'acqua | `Lente.pelo(quota, asciutto := Vector2.UP, secondi := 0.0, tinta)`, `Lente.pelo_via(secondi)` | |
| Resta negli occhi | `Lente.retina(forza := 1.0)` (prima `Regista.chiedi(&"retina")`) | |
| Lo schermo libero? Via tutto | `Lente.quanto(&"condensa")`, `Lente.azzera(secondi)` | |
| Il faro negli occhi | `Pupilla.abbaglia(dove: Vector3, forza)`, ogni fotogramma; forza 0 la toglie | `scripts/player/pupilla.gd` |
| Dopo un lampo | `Pupilla.ferisci(ev)`. RegiaLuce moltiplica l'esposizione per `Pupilla.fattore()` | |
| Acqua in faccia | `GocceOcchi.bagna(quante, grandi := 1.0)` | `addons/grafica/lente/gocce_occhi.gd` |
| Un colpo alla testa | `RegiaCamera.colpo(verso: Vector3, gradi, cm)`, verso nello spazio della camera | `scripts/player/regia_camera.gd` |
| Campo visivo in più | `RegiaCamera.campo(&"nome", gradi, secondi := 0.8)`; 0 gradi lo toglie | |
| Una scena prende la camera | `RegiaCamera.scena(&"nome", posa: Transform3D, campo := 0.0, secondi := 0.0)`, poi `lascia(&"nome", secondi)` | |
| Il fuoco, solo nelle scene | `RegiaCamera.fuoco(distanza, forza := 1.0, secondi := 0.3)`, `fuoco_via(secondi)` | |
| L'onda grande, la fotografia | `RegiaCamera.onda(gradi, secondi)`, `RegiaCamera.ferma(secondi)` | |
| Il fiato (meccaniche) | `Percezione.fiato(0..1)`, `Percezione.espira()` | `scripts/player/percezione.gd` |
| Le gocce in un copione | `Percezione.trattieni(1.0)`, `chiama(punto, tiro)`, `libera()`. Solo se lì c'è davvero lei | |

| La scia nei tubi | `RegiaCamera.scia(quanto, secondi := 0.4)`: tubi, presa, caduta | `addons/grafica/lente/scia_camera.gd` |
| Un'inquadratura a chiavi | `Ripresa.da([...]).applica(&"nome", t, rif)`, poi `RegiaCamera.lascia` | `scripts/player/ripresa.gd` |
| L'alone, solo sulla sua luce | `AloneDiLei.su(luce_o_nodo, raggio := 1.1, quanto := 0.8)` | `addons/grafica/lente/alone_di_lei.gd` |
| «Vengono verso di te» | `await RipreseFinale.vengono_verso_di_te()` (4,6 s), poi si spegne la lanterna | `scripts/game/riprese_finale.gd` |

**I livelli a schermo:** 45 Lente · 46 gocce · 60 HUD · 80-95 scene che coprono tutto · 100 e oltre menu.
**Al massimo due effetti insieme:** il terzo si spegne da solo e torna quando c'è posto (`Lente.ORDINE`).
**Provati:** `tests/test_lut_neutra.gd` e `tests/test_finitura.gd` (in CI).

## Che cosa succede agli occhi
- **Colori.** Dodici gradi, uno per zona, più il viola della nebbia e il vino di lei. Il grado si
  trova da sé: la scheda di RegiaLuce, la `ZonaRegista`, le zone della nebbia viola (tunnel, infermeria, sala), l'ultimo
  checkpoint (tecnici, fiume, pozze, torre, interni). Una zona nuova può dirlo con la meta `grado` o `LutViva.grado`.
  Il nero puro resta nero (il primo texel della LUT è lo zero vero) e i rossi forti si piegano invece di bruciarsi.
- **Le gocce** (`Percezione`): 18 riemergendo, 6 col getto contro un muro a meno di un metro, 3 al secondo negli scivoli,
  8 quando esce, 10 dopo una presa. Vanno da lei quando è vicina, si fermano nel silenzio, ricadono se la respingi.
- **La paura toglie:** il nero va al vino in 6 s, i lati perdono il fuoco, nel mezzo secondo di silenzio la camera si ferma.
- **La pupilla:** dopo un lampo nella sala, fino a -1,1 EV; mai sopra l'esposizione della zona. La retina due volte in tutta
  la partita, a 120 s l'una dall'altra; dopo la bugia dei tecnici (`Regista.fatto(&"retina_bugia")`) mai più.
- **Il risveglio** (`scripts/interni/ripresa_risveglio.gd`; l'aggancio in `risveglio_squalo.gd` lo mette **apertura**: finché
  non c'è, il risveglio resta quello di prima): occhio a 6 cm, 78°, l'acqua che copre prima di ogni lampo, il
  fuoco sui denti, le gocce che vanno verso la porta quando lei chiama.
- **La presa** (la fauce): 0,9 s in cui ti gira il viso verso la sua iride, poi il morso a tempo col suono, tre raffiche
  invece di dieci, l'acqua rosa. **La caduta:** 1,7 s, orizzonte a 78°, l'acqua sull'occhio.
- **Il finale** (`RipreseFinale`): segue da sé `fase_finale_cambiata`; gli occhi prima del corpo, il fuoco che arriva sui
  bambini, in ginocchio, il fuoco che scivola oltre il foglio.

## Scelte approvate cambiate
| Prima | Adesso | Si torna con |
|---|---|---|
| «Notte fredda» (15 ottobre), colore viola sullo schermo (29 ottobre) | un grado per zona, il viola è un peso della LUT | Color grading: Notte fredda |
| Sfocatura lontana sempre (15 ottobre) | solo nelle scene | Profondità di campo: Sempre |
| Glitch forte, dieci raffiche e tremito (17 ottobre) | tre raffiche nel morso, colpi con un verso; urlo, tempi e fauce uguali | `DeathSequence.presa_061 = true` |
| Risveglio a 25 cm e 25° | 6 cm e 78°, con l'acqua; lampi, annusata, goccia e niente tremore uguali | `RipresaRisveglio.accesa = false` |
| Camera del foglio a 55° | 34°, e ti inginocchi | `RipreseFinale.accese = false` |
| L'invito a saltare sempre in vista nella morte | compare se si preme | `DeathSequence.presa_061 = true` |

## Come si torna indietro
- Colori: Opzioni, «Color grading», voce «Notte fredda».
- Lente: `Lente.accesa = false` rimette `post_processing.gdshader` a livello 50.
- Percezione: `Percezione.accesa = false`. Gocce: opzione «Gocce sugli occhi».
- Sfocatura lontana: Opzioni, «Profondità di campo», voce «Sempre».

## File comuni toccati
`project.godot` (soglia dell'SMAA a 0,02) · `lingue/testi.csv` (sei righe) · `scenes/ui/hud.tscn` (livello 60) ·
`addons/grafica/menu_opzioni.gd` (due voci) · `addons/grafica/nebbia_viola/nebbia_viola.gd` (il colore viola passa nella LUT) ·
`.github/workflows/build.yml` (un passo).
File di altre squadre: `scripts/ui/death_sequence.gd` (unito al «Ti rimette a posto» del regista),
`tests/test_interni.gd` (rollio e distanza dal pavimento, spiegati lì).

## Prove
- `docs/visione/scatti/post-camera/`: 1 prima e dopo di tre zone, 2 il risveglio, 3 la presa, 4 gli interni coi
  neri veri (alto), 5 le pompe al preset basso.
- `tests/scatti_finitura.gd <cartella> <interni|tecnici|tunnel>`: prima e dopo nello stesso processo, col gioco fermo.
  `tests/scatti_percezione.gd <cartella> <risveglio,gocce,alone,vicina,caduta|presa>`: gli effetti.
- `tools/finitura/scheda_immagine.py --boccia [--buio] scatti...`: boccia uno scatto fuori soglia.
- `tests/squadre/post-camera/test_regia_camera.gd` vieta agli altri file di scrivere sulla camera del giocatore; l'elenco di chi deve ancora
  passare sta in testa al test e può solo accorciarsi.


# 0.8.0

## I gradi nuovi (tarati sulla formula, da rivedere nelle zone vere)
`rapide_tramonto`, `rapide_notte`, `camerini`, `show`, `deposito`, `stazione`, `torre_scarichi`. Li sceglie la scheda di RegiaLuce.

## L'invito a guardare
`InvitoSguardo.crea(&"id", AABB, bersaglio)` (`scripts/player/invito_sguardo.gd`): gira piano (16°/s al massimo) solo chi non sta
muovendo lo sguardo, smette per sempre appena tocca il mouse o la levetta, non parte oltre i 75°, una volta per partita.

## I fotogrammi
- **Il filo bianco sui capelli di lei** era il riflesso radente sull'ultimo pixel della sagoma: nessun antialiasing lo toglie.
  Si spegne lì, nei due shader (`medusa_capelli`, `medusa_pelle`, `bordo_morbido`; 0 rimette com'era). Pixel del filo nella
  stessa scena in controluce: preset alto 571 → 393, basso 2504 → 390.
- **Grana e aloni al preset basso:** la nitidezza si applicava due volte, FSR e Lente. Con l'FSR la Lente non la mette più, e
  l'FSR è più morbido (basso 0,9, medio 0,7; prima 0,3 e 0,25). Chi ha salvato i vecchi valori li tiene finché non riapplica il preset.
- **Le scie girandosi in fretta:** nei preset non ne ho trovate (300°/s contro fermo, preset alto: differenza media 0,2 livelli su
  255; uguale senza la storia della nebbia, senza SSIL e senza SSR). Restano con TAA e FSR 2, che sono scelte a mano.
  `misura_scie.gd` è una scena di prova: se in una zona si vedono, serve sapere quale.

## Quanto costa a 1080p
Misurato qui solo il rapporto col passaggio finale della 0.6.1 (renderer software, due giri, ±25%). I millisecondi sono una **stima**
per la scheda dell'autore (4 GB), contando 0,10 ms per quel passaggio: vanno confermati lì.

| Passaggio | Rapporto | Stima ms | Quando | Basso | Medio | Alto |
|---|---|---|---|---|---|---|
| Lente asciutta | 1,8-2,1 | 0,20 | sempre | sì, senza nitidezza | sì, senza nitidezza | sì |
| Lente bagnata, un effetto | 2,4-3,4 | 0,30 | risveglio, prese, lei vicina | sì, tranne lati e retina | sì | sì |
| Retina | 5,4 | 0,50 | 2,5 s, tre volte in tutto | no | sì | sì |
| Gocce, 12 o 24 | 0,3-0,5 | 0,04 | da bagnati | 12 | 24 | 24 |
| LUT mentre sfuma | 0,2 | 0,02 | 2,5 s a ogni zona | sì | sì | sì |
| Alone di lei | non misurato | 0,05 | lei in vista | sì | sì | sì |
| Scia nei tubi | non misurato | 0,35 | tubi, morso | no | 4 letture | 8 |

Somma nel gioco normale 0,20-0,35 ms; nel momento peggiore (lei vicina, bagnati) circa 0,45: dentro gli 0,9 di DECISIONI.
La strumentazione è `tests/squadre/post-camera/misura_costo.gd`.
