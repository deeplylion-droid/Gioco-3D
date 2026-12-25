# Luce: la regia di tutto il capitolo

Reparto `luce`, 24 dicembre, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi in Godot 4.7.2 con scene mie; **(M)** misurato sugli scatti o letto nel codice; **(S)** stima, scheda di riferimento RTX 3060 a 1080p, preset alto.
Prove e script in `/tmp/claude-0/s/039842774802/scratchpad/luce/`, da copiare in `tools/luce/` il primo giorno: `prova/foglio1.jpg` e `foglio2.jpg` (corridoio di oggi e con la regia, fosfene), `prova_grata/foglio.jpg`, `prova_gi/`, `misura.py`, `soglie.py`.
Luminanza = segnale sullo schermo da 0 a 100 (4 vale 10/255). «P95» = il valore sopra cui sta il 5% più chiaro dell'immagine.

## 1. Diagnosi

| | Interni | Sala | Tecnici | Risalita | Torre | Condotte | Tunnel | Corridoio approvato (15 ott) |
|---|---|---|---|---|---|---|---|---|
| Pixel sotto 4 | 44% | 45% | **79%** | **68%** | 41% | 44% | **89%** | 46% |
| P95 | 25 | 22 | **8** | **12** | 24 | 35 | **6** | **41** |

1. **Non è troppo buio: non c'è più luce.** (M, 244 riquadri) Il corridoio di cui l'autore disse «Belle le luci» aveva tanto nero quanto oggi. Aveva però il 5% più chiaro a 41; oggi è a 25, 8, 6. Abbiamo spento le luci, non acceso il buio. (`fasce/tecnici_00-06`, `sottomarino_00-06`, `risalita_00-02`)
2. **La catena schiaccia i neri due volte.** (M) Dopo un AgX già contrastato (1,15-1,25), in sala, infermeria e tunnel passa `colore_viola.gdshader` (righe 9, 11, 23): 10 diventa 4,6 e 5 diventa 1,9. Gli scatti della sala non ce l'hanno: applicandolo, la mediana scende da 5,6 a 2,5 e il nero sale dal 45 al 68%. Il gioco vero è più buio delle fasce.
3. **In sala il lampo quasi certamente non rimbalza.** (P, scena di prova) Un VoxelGI conta al massimo **32 luci**: con 40 in più nel volume, anche a energia zero, il rimbalzo della direzionale crolla da 20,1 a 0,03. In quello della sala ce ne sono circa 90 (`docs/tecnico/luci_bianche/elenco.md`). Rimedio provato: `light_bake_mode = BAKE_DISABLED` sulle minori, e torna 20,1. Oggi lo usa solo `atmosfera_squalo.gd`.
4. **Doppi tagli.** (M) Le lampade tonde stanno all'**8%**: 0,2 (`sala_sottomarino.gd:1987`, `fiume_gioco.gd:64`) per 0,4 (`gioco/luci_bianche`). E `luci_bianche.gd:192` riduce anche il VoxelGI intero: le bianche rimbalzano al 16%, il rosa e il rosso al 40%.
5. **Quattro zone senza luce indiretta né sonde.** (M) Risalita, torre, condotte e tunnel usano l'`Environment` della sala, con ambiente 0,04-0,08 (`ambiente_sala.tres`): dove la lampada non arriva c'è zero.
6. **La sala è una collana.** (M) 29 neon, uno ogni 4 m, e 20 rosse, tutti sui muri; al centro solo la luna a 0,3. Da qui il pavimento nero con la fila di puntini (`sala_accesa_00`, `_02`), e oltre 14 m è tutto sfocato (`impostazioni_grafiche.gd:506`).
7. **La luce più bella dura il 5% del tempo, in una stanza sola.** `Tempesta` nasce solo in `look_sala.gd:339` e nel menu: mezzo secondo ogni 7-18. Il vecchio `docs/report/render_grafica/sala_reale/dopo_lampo_ingresso.jpg` è ancora l'immagine migliore del gioco.
8. **Sette rosa diversi, nessuna ombra.** `ROSA` cambia in `acqua_di_lei`, `lei_oblo`/`lei_tunnel`, `sala_torre`/`sala_inseguimento`, `bava_rosa`, `agnello_fluorescente`, `luce_medusa`, `water_mix`. Sott'acqua la sua luce ha `shadow_enabled = false` in sei punti di `acqua_di_lei.gd`.
9. **Rosso e basta.** (M) È rosso il 68% di quello che si vede nella risalita, il 48% negli interni.
10. **Gli scatti «sala dopo il blackout» non mostrano il blackout.** (M) `parti_sala.gd` non carica `Gioco/LuciRisveglio`: si spengono i tubi, non le luci (0,3-1,5 punti di differenza dalla sala accesa). Quel buio nessuno l'ha ancora guardato: è il primo scatto da rifare.

## 2. La visione

> Ogni luce ha un padrone. Rossa è la nave che muore. Azzurra è la tempesta che guarda dentro. Turchese sono i bambini. Verde è la via di casa. Gialla è un riparo. Rosa è lei. Tua, nessuna.
>
> All'inizio hai paura del buio e cerchi la luce. Una alla volta le luci della nave muoiono, e al loro posto si accendono le sue: sotto le grate, nelle pozze, nella tanica che porti in mano. A metà strada il buio e la luce si scambiano di posto, e nessuno te lo dice. Alla fine corri più forte che puoi verso l'unico punto nero rimasto.

**Sui pilastri.** Stringo il 5: il nero sta nei buchi, mai sulle superfici. Aggiungo all'1: **il rosa non mente mai**. Dov'è rosa c'è lei; se è piccolo, basso e veloce, è l'agnellino.

## 3. La regia

### 3.1 I colori, uno per padrone (`scripts/luce/colori_luce.gd`, l'unico posto dove si scrivono)

| Padrone | Colore | Regola |
|---|---|---|
| Nave | rosso 1,0 · 0,09 · 0,04; neon morente 0,76 · 0,98 · 0,90 | mai da solo: sempre con una seconda tinta fredda; solo su uscite e cose da vedere in controluce |
| Tempesta | 0,55 · 0,72 · 1,0; lampo 0,74 · 0,82 · 1,0 | sopra il mare netta, sotto il pelo verde e tremolante |
| Lei | calma 1,0 · 0,45 · 0,75; caccia 1,0 · 0,18 · 0,58; ferita, richiamo 0,62 · 0,36 · 1,0 | solo dall'acqua, sempre a tempo col suo cuore |
| Bambini | turchese 0,20 · 0,85 · 0,78 | fermo, non pulsa mai |
| Via | verde fosforo 0,35 · 1,0 · 0,50 | solo dove la strada è giusta |
| Riparo | giallo caldo 1,0 · 0,70 · 0,38 | dove si respira; tradisce una volta sola (la Festa, nel fiume) |

### 3.2 Il buio leggibile, in numeri

| Classe | Pixel sotto 4 | Mediana | P95 | P99 | Strada |
|---|---|---|---|---|---|
| **C** chiara | ≤ 35% | ≥ 8 | ≥ 35 | ≥ 55 | ≥ 10 |
| **L** leggibile | ≤ 53% | ≥ 3,5 | ≥ 25 | ≥ 40 | ≥ 6 |
| **B** buia | ≤ 65% | ≥ 2,5 | ≥ 14 | ≥ 30 | ≥ 4 |
| **N** nera | libera | | | | al massimo 4 s, solo per scelta di regia |

- L è tarata sul campione approvato dall'autore e sulla sala di ottobre: passano tutti e sei gli scatti, e il concept A. **Oggi, su 244 viste, 26 passano in L e 55 in B; nei tecnici e nel tunnel 0 in L e 3 in B su 80.** «Strada» = mediana del trapezio in basso al centro.
- **Meta**: porta o uscita almeno 2 volte più chiara di quello che ha intorno. **Tinta**: la dominante non oltre il 65% dei pixel colorati, una seconda almeno all'8%. **Bruciato**: sopra 92 meno dell'1,5%, lampi esclusi. **Miniatura**: a 160×90 in grigio si deve capire la stanza.
- **Il riempimento da solo deve bocciare** (mediana ≤ 3): dà un verso ai piani, non serve a vedere. A far vedere è la chiave.
- **Provato (P):** lo stesso corridoio con la stessa lampada all'8% passa da 95% di nero e P95 4 a **31% e 51**, senza toccare la lampada (`prova/foglio2.jpg`, primo riquadro).
- **Quali luci.** Direzionale: una, la tempesta. Spot con ombra e sagoma (`light_projector`, vuole l'ombra accesa): chiavi, finestre, ribalta. `AreaLight3D`: schermi, vasche colorate. Omni con ombra: solo lei e la lanterna. Omni senza ombra: accenti sotto i 3 m, sempre `BAKE_DISABLED`. In vista al massimo 28 luci nel VoxelGI, 8 con ombra, **2 sole con ombra che si muovono**: le ferme si ridisegnano solo se qualcosa si sposta. **Tetto** 4,5 ms su 16,6 (S): direzionale 1,2; rimbalzo 1,0; ombre 1,0; nebbia 0,8; il resto 0,5.

### 3.3 La tavola del capitolo
«Rosa» = quota dei pixel rosa nella cartolina: è la curva della storia, da 0 a 90.

| Min | Zona | Si prova | Chiave | Controluce, fondo | Accento | Cl. | Chiaro / scuro | Rosa % |
|---|---|---|---|---|---|---|---|---|
| | Menu | una carezza non voluta | la sua campana, da dentro | tempesta dietro la cupola | un lumino (cap. 4) | B | iride 85 / bordi 1 | 25 |
| 0-4 | Risveglio | la nave muore | il neon freddo del campione approvato | rosso dalla porta in fondo | giallo del cartello | L | neon 90 / zoccolo 1,5 | 0 |
| 4-7 | Spogliatoi, stanzino | sollievo | una lampada calda sullo zaino | neon morente dietro il vapore | i colori dello zaino | L | zaino 70 / docce 2 | 0 |
| 7-13 | Sala | meraviglia | la tempesta dalla cupola, che respira | 5 rosse sulle uscite, azzurro dall'alto | lei sotto il lampione caldo | L | lampione 85 / sotto gli sdrai 1,5 | 1 |
| 13-16 | Piscina | solitudine | dal fondo: anello ambra, medusine | la cupola | controluce sui suoi capelli, bordo nord | L | anello 80 / pareti 2 | 1 |
| 16-18 | Pozzo, onde | gola stretta | una luce fredda dietro ogni pala | una rossa in fondo | nessuno | B | pala 60 / pozzo 1 | 0 |
| 18-21 | Sala pompe | orgoglio, poi lutto | fascio freddo dal cavedio; dopo la leva, rosa dal fondo | tre luci a terra dietro le pompe | lampada calda sulla scrivania | B, C, N 3,6 s, B | fascio 70 / angoli 1 | 0→60 |
| 21-29 | Rapide | imparare la regola | rosa sotto le pozze, gli scogli in ombra sul soffitto | azzurro da un boccaporto alto | turchese sugli scogli buoni | B | pozza 55 / fondo 1 | 12 |
| 29-32 | Raccordo, corridoio | sospetto | l'oblò di lei | una rossa ogni 8 m, in fondo alla vista | le vene nei tubi | B | oblò 60 / scale 1 | 8 |
| 32-38 | Fiume | una giostra accesa per te | la lucina che corre, i fari sotto il pelo | stelle, sagome | verde fosforo | B | lucina 80 / roccia 1 | 3 |
| 38-44 | Disegni falsi | paranoia | una lampada da officina per incrocio, bassa, che dondola | rosa dai boccaporti aperti | la firma turchese | B | foglio 60 / acqua 1 | 5 |
| 44-49 | Infermeria | riposo malato | il negatoscopio | verde dell'uscita | cassaforte; la grata, 6 s | L, B | schermo 85 / tende 2 | 2 |
| 49-53 | Pozze | una vetrata | 25 pozze da sotto, sul soffitto | i neon che muoiono | il suo rosa che si gonfia | C, B | pozza 75 / angoli 3 | 10→40 |
| 53-55 | Scala di servizio | vertigine | l'oblò in cima, in controluce | azzurro minimo | nastro verde | B | oblò 65 / sotto 1 | 10 |
| 55-59 | Show, camerini | nostalgia | lampadine dello specchio | nessuno: è un riparo | il settimo letto, in ombra | C | specchio 85 / armadio 3 | 0 |
| 59-72 | Show, teatro e vasca | amore | un solo faro bianco, su di lei | sipario turchese dietro le teste | ribalta calda | B | faro 95 / platea 1 | 15 |
| 72-78 | Magazzino | un gioco crudele | le pile accese da dentro | una lampada storta che oscilla | gli occhi dei peluche | B | pila 45 / corsie 1 | 12 |
| 78-81 | Sala al buio | la stessa sala, morta | la stessa cupola, lampi vicini | 8 rosse a 30 cm da terra, dietro le cose | rosa con le ombre nelle vasche | B | lampo 90 / resto 1 | 15 |
| 81-85 | Acquari, portone | tregua | i cilindri colorati, come vetrate | lampadine calde del portone | un punto rosa lontano | L | cilindro 60 / muri 2 | 1 |
| 85-90 | Torre | vuoto sotto i piedi | la tempesta dagli oblò alti, a colpi | due fari su cinque, verde in fondo al salto | rosa negli scarichi | L | faro 80 / vuoto 1 | 8 |
| 90-96 | Condotte | fuga | una lampada da lavoro per vasca | verde e rosso dei bersagli | lei | L | lampada 85 / tubi 1 | 25 |
| 96-99 | Tunnel, prima metà | la luce ti insegue | **lei, alle spalle** | lampade tonde come oggi, che muoiono | blu degli oblò | B | riflessi 40 / volta 1 | 40 |
| 99-104 | Stazione | silenzio | una lanterna gialla per terra | oblò neri | poi l'occhio | L | lanterna 75 / oblò 1 | 0→5 |
| 104-108 | Tunnel, fine | **la luce vince** | lei: mediana da 4 a 45 negli ultimi 60 m | non c'è più un angolo buio | **il portello, nero** | B, C | tutto 90 / portello 3 | 90 |
| 108-110 | Portello, bambini | tenerezza | nero, poi il pastello turchese | le sagome dei sei | il lumino | N 2 s, B | foglio 60 / resto 1 | 0→? |

### 3.4 Interventi, in ordine d'importanza

**1. Togliere il tappo · S, 2 giorni**
- **Vivi.** Apri la porta degli spogliatoi. Stesse lampade di ieri. Però il muro in fondo c'è: gli oblò, gli sdrai in fila, le piastrelle bagnate. Il primo lampo arriva fin negli angoli, e per mezzo secondo vedi quanto è grande.
- **Come.** `colore_viola`: `contrasto` 0, via il `pow` di riga 23, `vignetta` 0, `tinta` 0,35; la nebbia che ha scelto lui resta uguale. Massimo 28 luci per VoxelGI, le altre `BAKE_DISABLED`; mai lasciare nel volume luci a energia 0. `luci_bianche.gd:192` taglia solo il VoxelGI degli interni, l'unico cotto con le lampade accese. Contrasto AgX 1,0-1,1. Fuoco lontano a 45 m in sala, 14 nei corridoi.
- **Costo** si guadagnano 0,2-0,5 ms (S). **Rischio** 1. **Prova** `test_luci_gi.gd`: conta le luci di ogni volume, sopra 32 è rosso; le 76 viste della sala rifatte con `LuciRisveglio` e nebbia. **Tocca** il colore viola del 29 ottobre. **Indietro** cinque valori.

**2. Un banco luci solo, e l'impronta · M**
- **Vivi.** Passi una porta e l'occhio ci mette due secondi ad abituarsi. E l'autore non deve più scrivere «Hai fatto casino un'altra volta con le luci?».
- **Come.** `RegiaLuce` (autoload) e una `SchedaLuce` (Resource) per zona e per stato, VIVA, FESTA, NERA, MORTA, LEI: due colori di riempimento, esposizione, contrasto, nebbia, fuoco, guadagni, e i numeri della sua classe. `ZonaLuce` (Area3D con `contiene()`, come `ZonaNebbiaViola`) sfuma fra due schede in 2 s, 3 verso il buio, su un `Environment` solo, invece dei tre che oggi si scambiano di colpo (`look_interni.gd`, `look_tecnici.gd`). Ogni luce ha la meta `ruolo_luce`: chiave, contro, accento, pratica. **Le pratiche, le lampade che si vedono, restano al 40% e al 20% come le ha volute lui**; le altre ne escono in `VarianteLuci._esclusa`. Una manopola, `gioco/buio`, scurisce o schiarisce tutto il gioco con un numero.
- **Riempimento con un verso** (P), uguale a ogni preset: `ambient_light_source` = cielo, radianza 32, sfondo nero. In sala lo stesso ramo va dentro `cielo_tempesta.gdshader`.
```glsl
shader_type sky;  // lo sfondo resta nero: esiste solo per la luce ambiente
uniform vec3 alto : source_color = vec3(0.16, 0.25, 0.32);
uniform vec3 basso : source_color = vec3(0.05, 0.03, 0.045);
void sky() {
	COLOR = vec3(0.0);
	if (AT_CUBEMAP_PASS) { float k = EYEDIR.y * 0.5 + 0.5; COLOR = mix(basso, alto, k * k); }
}
```
- **Schede di partenza (S).** Sala VIVA: alto 0,10 · 0,16 · 0,24, basso 0,03 · 0,02 · 0,04, energia 0,8, esposizione 1,3, contrasto 1,05, nebbia 0,005, fuoco 45 m. Tunnel: alto 0,06 · 0,13 · 0,17, basso 0,05 · 0,02 · 0,04, energia 1,0, esposizione 1,5, contrasto 1,0, nebbia 0,006, fuoco 14 m.
- **Impronta.** `tests/impronta_luce.gd` rifà 50 cartoline fisse e confronta otto numeri con `docs/luce/impronta.json`: se una zona cambia più di 3 punti senza essere scritta in `cambi_voluti.json`, il test è rosso.
- **Costo** nullo. **Rischio** 2. **Prova** quattro preset entro 8 punti fra loro. **Tocca** le bianche al 40% solo per le luci che non si vedono. **Indietro** `RegiaLuce.attiva = false`.

**3. La sala: cinque isole e una cupola · L**
- **Vivi.** Buio. Poi la cupola respira: in tre secondi l'ombra dei costoloni attraversa il pavimento e ti passa sulle mani. Accende in fila gli sdrai, il bordo della piscina, la torretta dei bambini. In mezzo, sotto l'unica lampada calda, lei. Il resto è acqua nera che riflette. Sei secondi, nessun suono.
- **Come.** `look_sala.gd` da circa 90 luci a 26 nel rimbalzo e 6 con ombra (più lei e la lanterna): cupola 1, lei 2 (lampione, controluce a nord), piscina 3, area bimbi 5, uscite 5 rosse, 4 neon vivi, insegne 2, portone 2, acquari 2. Gli altri 25 tubi restano appesi, spenti. Vetro negli oblò neri dei muri, che si accende col lampo. **Dopo il blackout** è un'altra stanza: niente neon, 8 rosse a 30 cm da terra dietro sdrai, palloni e struttura, e tutto diventa sagoma.
- **Costo** da una trentina di ombre a 6, -0,6 ms (S). **Rischio** 3: è la stanza che conosce meglio. **Prova** cartolina da (0; 1,6; 18,6) verso nord, viva e morta; classi L e B. **Tocca** neon e rosse di ottobre. **Indietro** `regia_061 = true`.

**4. Una tempesta sola, che si avvicina · M**
- **Vivi.** Minuto 2: un chiarore verde trema sul muro, tredici secondi dopo un brontolio. Minuto 80: il lampo e il tuono sono la stessa cosa, e la sagoma sul bordo l'hai vista davvero.
- **Come.** `Tempesta` diventa della nave: una sola direzionale fa luna, respiro e lampo. **Respiro** (nuovo): 2,5-4 s fino a energia 0,4-1,3, la direzione gira di 4° al secondo e le ombre camminano di circa 4 m. **Lampo**: com'è. **Scarica**: solo dalla regia. Dal minuto 0 al 90: un lampo ogni 28 → 7 s, distanza 5 → 0,3 km. `FinestraTempesta`: spot con sagoma (croce d'oblò, gocce), 26-30°, più il vetro. Parametri globali `nave_lampo` e `nave_lampo_dir`, registrati come fa `water_manager.gd:85`.
- **Costo** una direzionale al posto di due; finestre 0,1 ms l'una. **Rischio** 2: con «riduci lampi» resta solo il respiro. **Prova** `test_tempesta.gd`: stesso lampo in tutte le zone, tuono a 2,9 s per km. **Tocca** i lampi ogni 7-18 s. **Indietro** `solo_sala = true`.

**5. Il rosa: un cuore solo, e la gabbia · M**
- **Vivi.** Cammini sul grigliato. Sotto i piedi si accende qualcosa. Le sbarre si staccano dal pavimento e salgono sui muri, si allargano sul soffitto, ti girano intorno. Lei nuota libera, e in gabbia ci sei tu. Quando si ferma, si ferma la stanza.
- **Come.** (P, `prova_grata/foglio.jpg`: oggi due aloni piatti, con le ombre una gabbia intera.) `_luce.shadow_enabled = true` nei sei punti di `acqua_di_lei.gd`, `SHADOW_CUBE`, bias 0,02 e 0,3, energia da 2,6 a 5, portata 7, attenuazione 0,8, luce 45-60 cm sotto le sbarre. `LuceDiLei` (autoload) è l'unico rosa e l'unico cuore: `lei_battito` globale, da 55 a 140 battiti con `AcquaDiLei.vicinanza`; lo leggono bava (al posto di `respiro`), tentacoli, pozze, lanterna, medusine. Se lei si avvicina, tutto il rosa del mondo accelera insieme. L'alone è solo suo, col `glow` spento come vuole l'autore: un `FogVolume` rosa di 2 m che la segue, un cartellone additivo al preset basso.
- **Lanterna** (di `meccaniche`, conti miei): con le loro curve 10 litri danno sul pavimento a 3 m 29/255 con la scheda nuova e **7/255 con la catena di oggi**; con energia `2,8·√(l/20)` sono 40, dentro il loro traguardo.
- **Costo** 0,4 ms solo quando passa. **Rischio** 2: con `ombre` a 0 serve priorità 0. **Prova** foglio di sei fotogrammi in pozze, onde, rapide; il battito in un test. **Tocca** la luce del 15 novembre, che resta solo nell'acqua. **Indietro** due costanti.

**6. Passi di luce · S**
- **Vivi.** Sala al buio. Dove lei è passata l'acqua è rimasta viva: a ogni tuo passo si apre un anello rosa e muore in un secondo. Ti fermi. Buio. A otto metri si apre un anello piccolo. Un altro, più vicino. Ti girano intorno, si fermano a un metro e mezzo. Due piedini, uniti. Non c'è nessuno.
- **Come.** `WaterManager.add_drop_ring(punto, forza)` esiste già, 24 posti. Forza oltre 2 = acqua viva: in `wet_surface.gdshader`, dove c'è pozza, emissione rosa che cala in 1,2 s. Il Regista dà una fila di punti, uno ogni 0,45 s: nessun modello, nessuna animazione.
- **Costo** zero. **Rischio** 1. **Prova** sei fotogrammi; test sulle distanze. **Tocca** niente. **Indietro** `acqua_viva_nei_passi = false`.

**7. La tua ombra davanti · M (col tunnel)**
- **Vivi.** Corri. Non ti volti: non serve. La sua luce ti arriva da dietro e butta la tua ombra sulla strada. È lunga quanto la distanza che ti resta. Dodici metri. Otto. Le gambe si accorciano. Negli ultimi sessanta metri la luce sale dappertutto, rosa, poi bianca, e davanti resta una cosa nera sola: il portello. Ci corri dentro. Buio. Respiri.
- **Come.** `EffettiInseguimento.luce` esiste già: accendere l'ombra e mettere `LUCE_DA` a 3,5 m sopra la banchina; con una figura di 1,75 m l'ombra è lunga esattamente come il distacco. `shadow_caster_mask` solo sul corpo-ombra del giocatore (`SHADOWS_ONLY`, circa 4.000 triangoli). Poi 12 s di sfumata fra due schede.
- **Costo** 0,2 ms. **Rischio** 2: scaldare la pipeline in `riscalda_da`. **Prova** quattro scatti a 18, 12, 8, 4 m: ombra uguale al distacco ±10%. **Tocca** «come luce ci siamo» (25 ottobre): i primi 490 m restano scuri come li vuole. **Indietro** due interruttori.

**8. Ombre con un corpo, e senza · M**
- **Vivi.** Sul muro passa l'ombra dei suoi capelli. Ti giri verso la lampada: fra la lampada e il muro non c'è niente.
- **Come.** (P) Mesh `SHADOWS_ONLY` nel fascio di una chiave: resta solo l'ombra. Otto sagome da 256² per `light_projector`: sbarre, croce d'oblò, costoloni, foglie finte, catene, tenda, dita, gocce. Una sagoma per zona, un'ombra senza corpo ogni dieci minuti al massimo: decide il Regista.
- **Costo** quello della chiave che c'è già. **Rischio** 2. **Prova** due scatti per ombra. **Tocca** niente. **Indietro** per zona.

**9. Rimbalzo e riflessi dove mancano · L**
- **VoxelGI resta la scelta**: si cuoce da script (`bake()`), segue luci che cambiano, pesa 1-8 MB a stanza. Nuovi a 128 per infermeria, deposito, show, torre, condotte, col metodo di `tests/cuoci_gi_tecnici.gd`; mezza risoluzione (`rendering/global_illumination/gi/use_half_resolution`). Tunnel e fiume no: troppo lunghi, bastano riempimento e sonde.
- **LightmapGI no**: in 4.7.2 non ha un `bake` chiamabile da script (M, elenco delle classi), vuole le UV2 ovunque e congela luci che da noi muoiono. **SDFGI no**: passa i muri sottili e insegue in ritardo i lampi. **SSIL sì**, come contatto, ad alto. **Sonde**: una per stanza, `UPDATE_ONCE`, scatola proiettata, ricatturata a ogni stato: metà della paura è il pavimento bagnato che riflette. Ai preset medio e basso, senza GI, il riempimento sale di circa un terzo (S).
- **Costo** 0,6-1,0 ms nella stanza dove sei, circa 30 MB su disco. **Rischio** 2. **Prova** stessa cartolina con e senza. **Indietro** per stanza.

**10. Nebbia solo dove c'è un raggio · S**
- Densità di base da 0,015-0,03 a 0,004-0,006, `light_volumetric_fog_energy` a 0 per tutte tranne la chiave (2-2,5), al massimo due `FogVolume` per zona. Al preset basso la nebbia volumetrica non c'è: `FascioLuce`, un cono con shader additivo, fa lo stesso disegno. **Costo** -0,2 ms. **Rischio** 1. **Prova** la cartolina: il raggio si vede, il fondo resta pulito. **Tocca** le densità di `look_sala` e `look_tecnici`, mai la nebbia viola.

**11. Una zona al giorno · gli strumenti M, poi S a zona**
- `tests/scatti_luce.gd`: da `giro_parti.gd` (branch `lavoro/collaudo-0500`), ma con `LuciRisveglio`, giocatore nel punto (così la nebbia c'è), quattro stati e quattro preset. `tools/luce/misura_luce.py`: classi, strada, meta, tinta, foglio prima e dopo. Una vista costa circa 17 s di macchina: 40 viste in 11 minuti.

| Ore | Cosa |
|---|---|
| 0:30 | Spegni tutto. Riga della tavola, classe, due cartoline (entrata e uscita) in `cartoline.json` |
| 1:15 | **La chiave, una sola**, con ombra e un motivo che si vede. In miniatura grigia la stanza si capisce? Se no spostala, non alzarla |
| 0:45 | Il controluce, dietro la meta o dietro la cosa che fa paura |
| 0:30 | Riempimento in due colori: da solo deve bocciare |
| 0:30 | Un accento, un raggio; le lampade visibili ai valori di oggi |
| 1:00 | I quattro stati: viva, morta, lampo, lei vicina |
| 1:00 | VoxelGI, sonda, conto delle luci |
| 1:30 | Misura, correzioni, impronta, foglio per il coordinatore |

- **Ordine delle zone**: sala, sala pompe, interni, corridoi della risalita, tunnel, pozze, torre, infermeria, condotte, fiume; le zone nuove nascono già con la scheda.
- **Prima build**: 1 e gli strumenti (giorni 1-3), poi 2, 3, 4, 5, 6 e il primo lumino, quello della scala. Dopo: 10, 7, 8, 9.

## 4. L'idea che nessuno si aspetta: il lumino da notte

**Lei ha capito che hai paura del buio. E ti lascia la luce accesa.**

- In ogni corridoio della nave c'è, bassa accanto alla presa, una lucina da notte per bambini: una medusa di plastica col sorriso, 12 centimetri, la cupola lattea. Undici lungo la strada. Le vedi dal minuto 1, spente da anni. Nessuno te le indica.
- **Dopo il blackout alle prese non arriva più corrente.** Sulla scala di servizio non vedi il gradino e ti fermi. Otto secondi. All'altezza del ginocchio, *clic*. La lucina si accende. Rosa, debole, calda. Dentro la cupola c'è dell'acqua. Illumina proprio il gradino che non vedevi.
- **Non mente mai**: la strada che indica è sempre quella giusta. È la strada che porta da lei. Lo capisci tardi, dalla stazione, guardando indietro oltre la grata: lungo il tunnel ce n'è una fila intera, tutte accese, come per un bambino che si alza di notte.
- Se la spegni col getto, dietro il muro qualcuno sospira. La successiva la trovi già accesa, con un cerotto sopra.
- **L'ultima.** Portello chiuso, disegno, nero. *Clic.* Un lumino turchese: i bambini. Finalmente. Per tre secondi. Poi, piano, diventa rosa. Titolo. Da quel momento è acceso anche nel menu.
- **Come.** `scripts/luce/lumino_notte.gd`: mesh da 1.500 triangoli, Omni 0,35 a 1,6 m senza ombra e `BAKE_DISABLED`, accensione in 0,9 s, `WaterHitbox` per spegnerlo, stato `persist`. Lo accende il Regista quando sei fermo al buio o smarrito, mai più di uno ogni quattro minuti, sette a partita; la fila del tunnel è sola emissione. È l'aiuto di lei, accanto a quello turchese dei bambini: due mani tese, tutte e due vere.
- **Costo** zero. **Taglia** M, 3 giorni. **Rischio** 2: se sono tante diventano lampade. **Prova** `test_lumino.gd`: sempre sulla strada giusta, mai acceso mentre lo inquadri senza il clic; foglio di quattro fotogrammi, compreso il viraggio dal turchese al rosa. **Indietro** `lumini = false`; l'ultima lucina è un nodo a parte.
- **La frase per Steam:** «Sa che hai paura del buio. Per questo ti lascia la luce accesa.»

**Il fosfene della sala pompe** (idea di `tecnici_tessera`) l'ho provato e funziona (P, `prova/foglio2.jpg`): nel lampo non c'è nessuno, nel nero dopo la sagoma c'è, e resta ferma quando giri la testa. Due aiuti: la `SubViewport` con `UPDATE_ONCE` conserva da sola l'immagine, quindi niente `get_image()` e niente 10 ms; gli strati liberi sono dal 3 all'11, dal 12 al 20 sono occupati.

## 5. Asset nuovi
- **Lumino** e presa anni '90: Blender. **Corpo-ombra del giocatore**: lo stesso che serve a regista, tecnici e show; base Quaternius CC0, si fa una volta sola.
- **Otto sagome** 256² e il cono di `FascioLuce`: per codice. **Shader**: `ambiente_direzionale`, `fascio_luce`, `vetro_oblo`. Spunti di lampade navali vere: Poly Haven.
- **Suoni**: clic e ronzio del lumino, sospiro dietro il muro, relè delle lampade, vetro che si scalda. In tutto meno di 5 MB, più 30 di VoxelGI.

## 6. Cosa serve dagli altri reparti
- **atmosfera**: un solo segnale di rollio e uno di lampo; la nebbia viola resta sua, a me serve solo che non tocchi il contrasto. **post_camera**: esposizione e contrasto li scrive solo `RegiaLuce`; una vignettatura, non due; fuoco per zona.
- **acqua**: emissione viva in `wet_surface` e scia rosa nel canale A della simulazione, oggi libero (`ripple_sim.glsl`, ultima riga); quattro bagliori immersi bastano. **materiali**: pavimenti bagnati fra 0,08 e 0,25 di ruvidità, albedo mai sotto 0,04.
- **jilly_corpo**: tentacoli e campana leggono `lei_battito`; bianco pieno solo sotto il faro dello show. **jilly_mente**: `vicinanza` continua da 0 a 1 anche quando è lontana. **bambini_squalo**: l'agnellino col rosa piccolo e basso, mai sopra il ginocchio; una lanterna gialla dice sempre il vero.
- **regista**: comanda respiro, scariche, lampade che muoiono (`RegiaLuce.spegni_fila(gruppo, passo)`, mai quelle della strada), lumini, passi di luce. Il controluce sul bordo nord della vasca e quello della scala ci sono.
- **zone**: una riga della tavola, due cartoline e l'elenco delle lampade sacrificabili prima di costruire. Fiume a 14 luci per settore: confermato. Le `AreaLight3D` di infermeria e show passano da `RegiaLuce.area()`, che al preset basso mette uno spot largo.
- **menu, apertura**: nel corridoio la luce del neon torna forte come nel campione approvato, il tubo resta al 40%. **audio**: un relè per ogni luce che nasce o muore, il tuono dalla distanza vera. **mani**: guanto chiaro, è lui che dice quanta luce c'è. **meccaniche**: lanterna a 2,8. **interfaccia**: voce «Buio» nelle opzioni (la manopola). **racconto**: l'ultimo lumino. **tecnica**: impronta e conto delle luci in CI, `ombre` a priorità 0 per lei e la lanterna.

## 7. Trappole
1. **Alzare l'ambiente per far passare il test.** Se il riempimento da solo passa, la zona si boccia.
2. **Alzare le lampade che si vedono.** L'autore le ha fatte abbassare tre volte. Si aggiunge da dove viene la luce, mai la lampadina.
3. **Rosa per bellezza.** Un rosa senza lei e il segnale più importante del gioco è morto.
4. **Tutto che sfarfalla.** Due lampade malate per inquadratura, fuori dal rimbalzo (se no lo ricalcolano a ogni scatto); e si cambia l'energia, non `visible`, che rifà gli abbinamenti (`look_sala.gd:567` lo fa ancora).
5. **Luci a energia zero dentro un VoxelGI.** Rubano il posto a quelle vere: `BAKE_DISABLED`, o `visible = false` fuori vista.
6. **Le sbarre sul soffitto senza misure.** Luce troppo lontana dalla grata: niente disegno. Bias di serie: niente sbarre.
7. **Giudicare da uno scatto solo.** Quattro preset, quattro stati, e mai con `LuciRisveglio` fuori scena.
8. **Lampade che dondolano con l'ombra.** Una per zona: ogni ombra che si muove si ridisegna a ogni fotogramma.
9. **Il finale bianco usato prima.** Una volta sola, negli ultimi sessanta metri. Se la sala diventa chiara, il tunnel non vince più niente.
