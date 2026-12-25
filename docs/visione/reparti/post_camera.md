# Finitura, lente, camera: la paura toglie

Reparto `post_camera`, 24 dicembre, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi in Godot 4.7.2 con prototipi miei; **(M)** misurato sui 244 riquadri delle fasce o letto nel codice; **(S)** stima, RTX 3060 a 1080p, preset alto, da verificare con `viewport_get_measured_render_time_gpu` (la usa già `qualita_automatica.gd`).
Prototipi che girano, prove e fogli da guardare: `/tmp/claude-0/s/039842774802/scratchpad/post_camera/consegna/`, da copiare in `labs/finitura/` il primo giorno.
Colori in codici 0-255. EV = stop di luce: 0 è il grigio medio, −5 la parete di una stanza buia.

## 1. Diagnosi

1. **Una riga sbagliata si mangia il buio.** (P) `impostazioni_grafiche.gd:576` riempie la LUT con `r / (N - 1)`, ma il motore la legge al centro del texel. Anche una LUT neutra porta 4 a 0, 6 a 2, 8 a 4, 16 a 12. Vale per tutte le zone e tutti i preset.
2. **La gradazione toglie il rosso a un gioco illuminato di rosso.** (P) Righe 592-593: meno rosso nelle ombre, poi un contrasto a retta che taglia. Una parete rossa a −4 EV dovrebbe uscire a 30: esce a **zero**. Questi due tagli vengono prima di quello trovato da `luce`; con `colore_viola.gdshader:23,31` sopra, un grigio da 13 diventa 0·1·6.
3. **Il risultato.** (M) Il 43% dei pixel sta sotto 4; nei tecnici e nel tunnel il 69%. Nella sala approvata a ottobre (`docs/report/qualita_sala/dopo_a_ingresso.jpg`) l'1%.
4. **Lontano è sempre sfocato.** (P) Fuoco fisso a 14 m (`:506`) in una sala da 45 e in un tunnel da 552: le lampade sono palline. Sfoca anche i trasparenti vicini, che ereditano la profondità del fondo: per questo le medusine sono dischi (`sala_accesa_01`, g009_o).
5. **Nel buio l'antialiasing è spento.** (P) SMAA ignora i bordi con meno di 13 livelli di differenza: su una barra da 9 su nero ammorbidisce 0 pixel; con la soglia a 0,02 ne ammorbidisce 564.
6. **La luce di lei è un punto bianco.** (P) AgX sbianca i nuclei forti; il colore vive nell'alone, e l'alone è spento perché a ottobre velava tutto: nel mio corridoio di prova alzava un muro nero da 4 a 34.
7. **La camera ha sei padroni e nessuno somma.** (M) `effetti_inseguimento.gd:194`, `getto_potente.gd:609`, `death_sequence.gd:161-186`, `jumpscare_glitch.gd:107`, `risveglio_squalo.gd:709`, e `impostazioni_grafiche.gd:537`, che rimette il campo visivo ogni volta che nasce una camera qualsiasi.
8. **Chi cade nella torre legge «[scena di morte provvisoria]»** (`death_sequence.gd:48`).
9. **Il glitch della presa può fare male.** (M) Dieci raffiche in 1,7 s, colori invertiti a caso a 60 Hz (`glitch_schermo.gdshader:41`); «Riduci i lampi» lo legge solo `tempesta.gd`.
10. **Undici reparti mi chiedono un effetto a schermo.** Ognuno per conto suo sono undici copie dello schermo, dopo il dither, a 8 bit. Serve un vetro solo.

## 2. La visione

> L'acqua che hai addosso è sua.
>
> Esci dalla piscina bagnato. Le gocce ti scendono sugli occhi, come devono. Poi una si ferma. Riparte di lato. Un'altra la segue. Vanno tutte a sinistra, a scatti, come formiche, verso un muro dove non c'è niente. Dentro ognuna, se guardi bene, c'è la stanza capovolta. E nella stanza capovolta, un punto rosa.
>
> Per due ore ti dicono dov'è. Non sbagliano mai.

**La regola: la paura toglie, non aggiunge.** Gli altri horror aggiungono: bordi di sangue, battiti, neve, tremolio. Lei ti toglie: prima l'azzurro dal nero, poi il fiato, poi mezzo secondo di mondo. Non compare niente; qualcosa che c'era smette.
**Sui pilastri.** Al 5: il buio resta buio, si legge perché la curva smette di mangiarlo, non perché si alzano le lampade. Al 2: la nave respira, la camera no. Seguo `mani`: tremano le mani, l'orizzonte sta fermo.

## 3. Interventi

### 3.1 Il nero che si legge: la LUT viva · M · prima build
- **Vivi.** Corridoio, minuto 1, le stesse lampade di ieri. Dove c'era un buco c'è una lamiera coi suoi bulloni, e il rosso continua fin dentro l'angolo. È buio uguale. Ma adesso nell'angolo può esserci qualcuno.
- **Come.** Subito, mezz'ora: `(r + 0.5) / N` alla riga 576. Poi `addons/grafica/lut_viva.gd` e `.glsl`: 64³ a 16 bit calcolati sulla scheda (schema di `water_ripple_sim.gd`), `Texture3DRD` in `Environment.adjustment_color_correction`. Si rifà solo quando cambia un peso: zona di prima, zona di adesso (2,5 s), nebbia viola, lei. Contrasto a potenza, tinte che moltiplicano, nero mai 0·0·0 e mai sopra 5. Assorbe la gamma di «Luminosità» e `colore_viola`, che sparisce come passaggio.

| Cosa esce (P) | −6 EV | −5 | −4 | −3 | −2 | +2 |
|---|---|---|---|---|---|---|
| Grigio, oggi | 0·1·3 | 0·3·11 | 7·15·22 | 24·31·37 | 48·53·58 | 191 |
| Grigio, sala al buio | 4·4·8 | 7·10·13 | 15·17·22 | 29·31·36 | 49·50·55 | 221·215·213 |
| Rosso, oggi | 0·0·1 | 0·0·2 | **0·0·2** | 13·0·3 | 31·0·3 | 148·57·40 |
| Rosso, interni | 4·3·4 | 8·3·4 | **15·3·4** | 27·3·4 | 44·5·4 | 222·71·46 |

- **I gradi** (`gradi.json`, dodici, già tarati nel motore): menu e sala petrolio; interni ferro freddo; tecnici ottone malato; fiume rame; infermeria verde da ospedale; pozze l'unica col nero alto, troppo chiara per essere sana; torre ottone e verde-acqua; tunnel abisso; finale nero neutro e morbido, il primo riposo; `lei_vicina` vino.
- **Costo** 0,02 ms mentre cambia, un passaggio in meno, 2 MB (S). **Prova** `prova_gradi.gd` → `test_finitura.gd`: rosso a −4 ≥ 12, grigio a −5 ≥ 8 (tunnel 6), curva che non scende mai; foglio 1, stessa scena e stesse luci: pixel morti dal 27% a 0.
- **Rischio 2.** Stima sugli scatti: sotto 4 dal 43 al 10%, media 16 → 21. Nel tunnel, quando la nebbia portò la mediana da 3 a 6, l'autore scrisse «troppo luminoso»: lì il grado è più scuro degli altri (contrasto 1,40; mediana stimata poco sotto 6) ed è il primo scatto da fargli vedere. Se è troppo scende la manopola «Buio» di `luce`, non la curva. **Tocca** «Notte fredda» (15 ottobre) e il colore viola (29 ottobre). **Indietro** la voce «Color grading», che resta.

### 3.2 Nitido fino in fondo · S · prima build
- **Vivi.** Entri in sala e vedi il muro di fronte, a quaranta metri. Gli oblò, gli sdrai in fila. Su uno c'è seduto qualcosa. A quella distanza non sai cosa. Prima era una pallina di luce.
- **Come.** «Profondità di campo» diventa Mai · Solo nelle scene (di serie) · Sempre, col `fuoco` per zona di `luce`. In gioco il fuoco non si muove mai da solo. `anti_aliasing/quality/smaa_edge_detection_threshold=0.02` in `project.godot`. Nitidezza adattiva al 25% nella Lente.

| | Basso | Medio | Alto | Ultra |
|---|---|---|---|---|
| Bordi | FSR 1 al 67% + SMAA | FSR 1 all'85% + SMAA | SMAA | MSAA 4× |
| Riflessi SSR | no | 32 passi, mezza risoluzione | 64, mezza | 96, intera (`environment_set_ssr_half_size(false)`) |
| SSAO · SSIL | no | media · no | alta · media, 4 sfumature | ultra · alta, 6 |
| Nebbia volumetrica | no | 64 × 64 | 96 × 64 | 128 × 96, riproiezione 0,9 |
| Gocce · scia nei tubi | 12 · no | 24 · radiale | 24 · 8 letture | 24 · 12 |

- TAA e FSR 2 restano scelte a mano: l'acqua non scrive il suo movimento e sbava, e «è tutto offuscato» l'autore l'ha già detto (v0.2.0). Uscita HDR (`Window.hdr_output_requested`): la 4.7 ce l'ha, ma vuole il 2D in HDR. Seconda ondata, con uno schermo vero.
- **Costo** −0,5 ms (S). **Rischio 1.** **Prova** `prova_smaa.gd`. **Tocca** la sfocatura lontana approvata il 15 ottobre. **Indietro** «Sempre».

### 3.3 Una lente sola per tutti · M · prima build
- **Vivi.** Niente, ed è il punto: torsione, condensa e palpebre sembrano lo stesso occhio, il tuo.
- **Come.** `lente.gdshader`, livello 45, l'unico passaggio a schermo intero; in ordine: pelo d'acqua, torsione, condensa, nitidezza, coperture, retina, bordi 0,18, dither. Asciutta costa quanto i due passaggi di oggi, bagnata il 30% in più (P, llvmpipe). L'HUD sale a 60: gamma e bordi non lo sporcano più. In pausa si ferma.

| Si chiede qui | Chi |
|---|---|
| `Lente.torsione` | interni: il corridoio che si torce |
| `Lente.condensa` | bambini_squalo: il soffio in faccia; menu; il tuo fiato |
| `Lente.retina` | tecnici, luce: il fosfene, senza rilettura della scheda; la pupilla (3.7) |
| `Lente.palpebre` | risalita, jilly_mente; l'orlo è un file solo con `dissolvenza.gd` di interfaccia |
| `Lente.copri` | infermeria: garza e pollice su mezzo schermo (maschera 256²) |
| `Pupilla.abbaglia(dove, forza)` | show: il faro in faccia |
| `GocceOcchi`, `SciaCamera` | menu, mani, torre |
| `RegiaCamera.colpo`, `.campo` | bambini_squalo: tre spinte sul petto; meccaniche, mani, torre; show_quinte: campo 62 → 50 mentre guardi, si spegne con «Comodità»; atmosfera: 0,8° nelle due grandi onde, confermato |

- Esposizione e contrasto li scrive solo `RegiaLuce`: io le do LUT e un fattore. **Al massimo due cose insieme**, e fra T 6 e 10 dei tecnici solo la retina. **Costo** 0,3 ms (S). **Rischio 2.** **Prova** a parametri zero l'uscita è uguale all'ingresso ±1. **Tocca** niente. **Indietro** `lente = false` rimette `post_processing.gdshader`.

### 3.4 L'alone ce l'ha solo lei · S · prima build
- **Vivi.** In fondo al corridoio due luci. Una è una lampada. L'altra ha l'aria intorno. Dopo mezz'ora lo sai senza che te l'abbiano detto: se una luce ha l'alone, è viva. Poi aspiri la sua acqua, e l'alone ce l'hai in mano tu.
- **Come.** `alone_di_lei.gdshader`: un quadrato additivo rivolto a te, nove letture di profondità perché sparisca dietro le cose; lo sporco della lente si accende solo lì dentro. Sul rosa di `LuceDiLei`, sull'occhio, sulla tanica. Il `FogVolume` di `luce` è l'aria intorno a lei; questo è dentro il tuo occhio, e c'è a ogni preset. I vetri delle lampade scendono da 10-14 a 1,8 di emissione: oggi un rosso così forte esce bianco, a 1,8 esce rosso, e la luce che fanno non cambia.
- **Costo** 0,05 ms. **Rischio 1.** **Prova** (P, foglio 5) il muro nero dietro di lei passa da 4 a 5; col bagliore di ottobre andava a 34. **Tocca** niente: «glow spento» resta, è la sua scelta migliore. **Indietro** `alone = false`.

### 3.5 Le gocce sugli occhi vanno da lei · M · prima build

| Lei (`AcquaDiLei.fase`) | Le gocce |
|---|---|
| lontana | scendono a scatti, come l'acqua vera |
| gira sotto | si piegano verso la sua luce, quanto `Lei.vicinanza` |
| ti è alle spalle | ti scappano dal viso, all'indietro. Nel tunnel, tutte |
| ARRIVA 2 s · SPEGNE 1 s | corrono da lei · rallentano |
| SILENZIO, 0,5 s | ferme. Tremano di mezzo pixel |
| ESCE | schizzano via dal punto dove si apre l'acqua; otto nuove |
| respinta | ricominciano a cadere. È così che sai di essere salvo |

- **Come.** `GocceOcchi` (`MultiMeshInstance2D`, 24 quadrati, livello 46). Ogni goccia è una lente che mostra tutta la stanza capovolta: se lei è in vista c'è anche lei, a testa in giù, grande tre millimetri (P, foglio 2). Seguono `Lei.punto_luce`, cioè l'acqua, non le sue intenzioni: anche la finta di `jilly_mente` si legge lì. Bagnano: emergere (18), il getto contro un muro a meno di un metro (6), una goccia dal soffitto (1), gli scivoli (3 al secondo). La mano di `mani` che ti passa sulla faccia toglie il velo e ne lascia sei: e quelle sei vanno a sinistra. Vivono 22 s: da asciutto non hai la bussola. Nel mezzo dello schermo sbiadiscono al 35%.
- **Una fonte sola.** Il pelo della tanica (`interfaccia`) lo dice a chi si porta la sua acqua, le gocce a chi è bagnato. Finché le hai addosso, la polvere di `atmosfera` e i fili di `materiali` non tirano: quattro frecce insieme sono un'indicazione, una sola è un sospetto. Mai spiegate; chi non sente il canto ha comunque la direzione.
- **Costo** 0,1 ms, si paga solo dove c'è una goccia: un terzo dei passaggi di oggi (P). **Rischio 2:** fastidio; opzione «Gocce sugli occhi», mai su Polaroid e testi. **Prova** `prova_gocce.gd` e `prova_gocce_dietro.gd`, 11 controlli su 11: calma giù, lei a sinistra a sinistra (0,28 altezze di schermo al secondo), alle spalle verso i bordi, silenzio zero, respinta giù. **Tocca** niente; prende il posto di `lens_drops()` in `underwater_post.gdshader`. **Indietro** `gocce = false`.

### 3.6 La paura toglie · M · prima build
- **Vivi.** Sala al buio, fermo dietro uno sdraio. Il nero è blu, come sempre. Poi non è più blu, e non sapresti dire quando è successo.
- **Cosa toglie, in ordine.** *Il freddo:* il nero va da petrolio a vino in 6 s, quando `Lei.vicinanza` passa 0,5; le luci non cambiano. *I lati:* oltre il 60% del raggio il fuoco si perde appena, al posto del bordo nero (`effetti_inseguimento.gd:18`). *Il corpo:* nel mezzo secondo di SILENZIO si fermano fiato, braccia, tanica, campo visivo: una fotografia. *L'aria:* mentre trattieni il fiato (`respiro.gd` di meccaniche) l'immagine è più nitida e i lati calano di 0,3 EV; quando ti scappa, il vetro si appanna dal basso per 0,9 s, e se lei è vicina il tuo fiato si accende di rosa. Poi ti ridà tutto in 4 s, al contrario.
- **Come.** `scripts/player/percezione.gd`: l'unico che legge `Lei`, `SalaSottomarino`, `Regista` e scrive LUT, Lente, gocce e camera. L'orologio è `nave_moto.w`: quando il mare trattiene il fiato (`atmosfera` 4) si fermano anche le gocce sui tuoi occhi, e in ognuna c'è lei. **Costo** nullo. **Rischio 2.** **Prova** quattro scatti dallo stesso punto: nel nero, blu meno rosso passa da +3 a −2; con «Comodità» a zero resta solo il colore. **Tocca** «bordi scuri quando è vicina» (25 ottobre). **Indietro** `percezione = false`.

### 3.7 La pupilla ferita · S · prima build
- **Vivi.** Il lampo ti regala la sala intera. Poi la paghi: per due secondi il buio è più buio di prima, e la cupola ti resta negli occhi, verdognola, anche se ti volti. In quei due secondi il Regista può spostare una sedia.
- **Come.** Su `Nave.lampo` (oggi `Tempesta.lampo`), dopo 0,09 s: −1,1 EV per la forza, 0,35 s fermo, ritorno con costante 1,1 s. Fissare la sua luce entro 12° costa fino a 0,4 EV di tutto il resto. **Mai sopra lo zero:** «l'occhio che si abitua al buio» l'autore l'ha bocciato il 4 novembre; questo è il contrario, è la luce che ti toglie il buio. Retina: `DrawableTexture2D.blit_rect()` copia lo schermo a 320×180 (P, nessuna rilettura), 2,5 s nella Lente.
- **Accordo coi tecnici.** Il loro fosfene mente una volta sola, con sei bambini. Perché la bugia funzioni, prima deve aver detto il vero: due lampi onesti nella sala, minuti 7-13. Dopo la bugia, mai più: alla terza è un filtro.
- **Costo** 0,05 ms. **Rischio 2.** **Prova** foglio 4; mai oltre l'esposizione base in 60 s. «Riduci i lampi»: niente pupilla, retina al 40%. **Tocca** niente. **Indietro** `pupilla = false`.

### 3.8 Un padrone solo per la camera · M · prima build
- **Vivi.** Spari contro il muro e la testa va indietro, una volta, e torna. Nel tubo le pareti si sciolgono ai lati e il fondo sta fermo. Quando hai paura, invece, niente. L'orizzonte non si muove, ed è peggio.
- **Come.** `scripts/player/regia_camera.gd`, `process_priority` 900: il solo che scrive posizione, rotazione e campo. Somma strati; le scene prendono un peso da 0 a 1. I movimenti sono la tabella di `mani` (loro 9): passo com'è, spavento zero, nave zero.
  - `colpo(verso, gradi, cm)`: una molla, attacco in un fotogramma, 7 Hz, smorzamento 0,45. Getto 0,6°; spinta sul petto 3 cm; onda d'uscita 1,6° e 3 cm; presa 4° e 9 cm; giunto del tubo 6 mm. Il tremito bocciato a novembre erano seni a regime: un ronzio non ha un verso, un colpo sì.
  - `campo`: opzioni (62° verticali, come oggi) + corsa 2,5° + tubi fino a 14° (torre) + scene. Fuori da lì mai più di 4°. Le braccia restano a 62 (`fov_override`).
  - `SciaCamera` (`CompositorEffect` dopo i trasparenti): dalla profondità e dalla matrice del fotogramma prima, 8 letture, al più il 2,5% dello schermo, centro fermo, lancia esclusa. Senza vettori di movimento, quindi senza pipeline nuove; stesso risultato di quella coi vettori (P). Solo nei tubi, nella fauce, nella caduta.
- **Costo** 0,35 ms, solo lì (S). **Rischio 3:** tocca sei file. **Prova** `test_regia_camera.gd`: dopo ogni colpo torna a zero in 0,6 s; un controllo in CI vieta agli altri file di scrivere sulla camera. **Tocca** il tremito dei morsi (25 ottobre), che diventa un colpo. **Indietro** un interruttore per strato.

### 3.9 Il risveglio: mezza faccia nell'acqua · M · prima build

| s (`mostro_squalo_A_rig.json`) | Inquadratura | Fuoco, curva |
|---|---|---|
| −4 → 0,5 | Nero, poi un occhio solo. Sei su un fianco, la guancia in un velo d'acqua: orizzonte a 78°, occhi a 6 cm. L'acqua taglia lo schermo dall'alto in basso e va e viene con la nave. Davanti, la tua mano e il nastro rosa che la lascia (`mani`) | 25 cm: dietro, solo macchie |
| 0,55 · 1,30 · 2,00 | I tre lampi. **Ogni suo passo è un'ondina: ti copre l'occhio un quarto di secondo prima.** Si ritira, ed è più vicino | 25 cm · 1,7 m · 60 cm |
| 2,4 → 3,3 | Luce. Ti tiri su, 78° → 30°; la mano scivola, giù 7 cm; poi 8° | due strappi |
| 4,9 → 5,4 | La bocca: campo 62 → 50. I denti, e dietro più niente | 50 cm |
| 7,60 | Il morso: 50 → 72 in due fotogrammi, 6 cm indietro | torna in 0,5 s |
| 8,40 → 9,05 | **Lei chiama.** Il segno sul polso lampeggia, lui lo guarda. Le gocce che hai sugli occhi si fermano. Poi, mentre lui arretra, vanno: tutte, verso la porta in fondo | la prima lezione, muta |
| 13,9 → 15,3 | In piedi. La camera è tua, senza stacco | 1,4 s |

- **Come.** `Ripresa` (Resource): chiavi `t, pos, guarda, campo, rollio, fuoco`, con l'interpolazione di `regia_spot.gd:_camera`, già collaudata nello spot. `risveglio_squalo.gd:_camera` legge le chiavi e tiene i suoi 24 cm dalla pelle. Il pelo lo disegna la Lente con la quota che decidiamo noi, non il piano vicino (`menu`: lì un'onda di 2 cm salta 208 pixel). Se passa il bagnino, 1,9 s in più, si spostano le chiavi, non il codice.
- **Costo** nullo. **Rischio 2.** **Prova** foglio 3 (P); `test_interni` verde; scatti a −1 · 0,5 · 1,3 · 2,1 · 3,0 · 7,6 · 8,8. **Tocca** altezza e inclinazione di partenza (25 cm, 25°); lampi, annusata, goccia e niente tremolio restano. **Indietro** le chiavi di oggi.

### 3.10 Le prese: non guardi, ti fanno guardare · M · prima build
Quale presa e perché lo decide `jilly_mente`; il dito che ti gira il viso è di `infermeria_pozze`. Qui diventano una lingua sola: quattro battute, sempre quelle. I secondi sono della presa corta; le loro, più lunghe, allungano solo la seconda battuta.

| s | La battuta | La camera |
|---|---|---|
| 0 | Il contatto | Un colpo solo, 9 cm verso di lei. Il resto si ferma, gocce comprese |
| 0,1-0,9 | **Ti fa guardare** | La testa te la gira lei, piano, come a un bambino. Campo 62 → 46, fuoco sull'iride, tutto il resto −0,7 EV. Il suo fiato appanna il bordo in basso |
| 0,9-1,0 | La fotografia | Un decimo di secondo in cui non si muove niente |
| 1,0-1,6 | Il buio | L'acqua si chiude sulla lente dal basso, rosa; il nero arriva come una palpebra. Riparti con dieci gocce sue ancora addosso |

- **«La fauce»** è l'unica col glitch: al morso 46 → 84 in tre fotogrammi, scia, tre raffiche invece di dieci. In «Fare il morto» il pelo dell'acqua ti sta ai due lati del viso, come al risveglio.
- **La caduta**, al posto della scritta: 1,4 s, un colpo, l'orizzonte a 78°, l'acqua che ti copre l'occhio. Muori come ti sei svegliato. Il cerchio lo chiude la testa del giocatore.
- **Come.** `Ripresa` col bersaglio mobile, letta da `morte_lei.gd` e da `death_sequence.gd:_camera_medusa`; il glitch diventa un parametro della Lente. Dalla seconda volta 1,1 s, com'è. «Riduci i lampi»: una raffica, niente inversione, niente lampo rosso.
- **Costo** 0,5 ms per un secondo. **Rischio 2:** servono le dita di `jilly_corpo`; senza, la camera basta. **Prova** otto scatti a presa; `test_morte_breve`; mai più di tre lampi al secondo. **Tocca** «glitch forte» (17 ottobre): urlo e fauce restano, dove il viso si strappa. **Indietro** `presa_061 = true`.

### 3.11 Il finale: il fuoco racconta · M
- **Vivi.** *Girata:* prima gli occhi, 40° in 0,35 s, una pausa, poi il corpo. Vedi sei macchie di colore: il fuoco è rimasto sull'oblò. *Fermi:* il fuoco arriva in 0,9 s, da 0,6 a 2,3 m. Le macchie sono bambini. *Porge:* ti inginocchi, 42 cm in 1,1 s. Per la prima volta sei alla loro altezza. *Foglio:* campo 62 → 34, solo pastello; negli ultimi 1,6 s il fuoco scivola oltre il bordo, sul muro, dove un'ombra apre le braccia.
- **Come.** Tre `Ripresa` sui tempi di `sala_sottomarino.gd:1643-1660`, dentro il girotondo di `bambini_squalo`. **Costo** 0,4 ms, solo qui. **Rischio 2.** **Prova** sei scatti; nel fotogramma giusto è nitido solo il soggetto giusto. **Tocca** la camera che scende sul foglio in un movimento solo (15 novembre). **Indietro** le chiavi di oggi.

### 3.12 Comodità, e la scheda che boccia gli scatti · S · prima build
- **Opzioni**, scheda «Comodità» di `interfaccia`: movimento della testa 0-100 (oggi sì o no), scia nei tubi 0-100, gocce, bordi, campo 50-100, «Riduci i lampi» che comanda **anche** glitch, neon, retina e pupilla. Tutto vale a partita in corso.
- **Scheda** (`scheda_immagine.py`, in CI su una cartolina per stanza; le classi di luce le misura `luce`):

| Misura | Buono | Oggi: media · tecnici · tunnel | Sala, ottobre |
|---|---|---|---|
| Pixel morti (tutti i canali sotto 2) | ≤ 1% | 12 · **38** · 4 | 0 |
| Toni vivi sotto 32 (su 32) | ≥ 26 | 25 · 20 · **18** | 29 |
| P99 (soglie di `luce`) | ≥ 102, zone buie ≥ 76 | 73 · 37 · **32** | 128 |
| Rosso puro, verde e blu morti, fra gli accesi | ≤ 45% | 14, risalita **66** | 1 |
| Bruciati | ≤ 0,5% | 0 | 0 |

- **A occhio, sei domande.** Dove guardo per primo? Ci sono tre piani? Che cosa fa quella luce? C'è una sagoma? A 160 pixel riconosco la stanza? Che cosa non torna? Due no, e lo scatto si rifà. **Costo** nullo. **Rischio 1.** **Tocca** «Oscillazione della camera», che diventa un cursore. **Indietro** 100 è oggi.

**Ordine.** Giorno zero: la riga 576 e via la scritta provvisoria. Una squadra 3.1, 3.3, 3.5, 3.4; un'altra 3.8, 3.9, 3.10. In coda 3.2, 3.6, 3.7, 3.12. **Se c'è posto per tre cose sole:** 3.1, 3.9, e 3.5 con la sezione 4.

## 4. L'idea che nessuno si aspetta: vengono verso di te

Per due ore le gocce hanno detto la verità. Tu lo sai, anche se nessuno te l'ha spiegato: dove vanno loro, lì c'è lei.

L'ultima inquadratura. Il portello è chiuso, il canto è spento, i bambini si tengono per mano, la lanterna fa giallo. Lei se n'è andata. Sei ancora bagnato del tunnel e le gocce ti scendono sugli occhi, normali. Si fermano. Tu pensi: è qui. E per due secondi lo sguardo torna tuo, perché tu la possa cercare.

Si muovono. Quelle di sinistra vanno a destra, quelle di destra a sinistra, quelle in alto scendono, quelle in basso salgono. Al centro. Giri la testa: al centro. Guardi il portello: al centro. Non c'è un'altra direzione. **Vengono verso di te.**

La lanterna si spegne. Una manina prende la tua.

- **Che cosa vuol dire** non lo dice nessuno, ed è la domanda con cui si esce dal gioco: chi sei tu, se l'acqua ti riconosce? La risposta è nel nero, un secondo dopo: il segno di `mani` che si riaccende da solo, e la settima nota di `audio`, a bocca chiusa, con la tua voce. Domanda, risposta, basta: il lumino di `luce` viene dopo il titolo.
- **Come (P).** È già scritta: `GocceOcchi.passo()` col punto fermo al centro dello schermo invece che nel mondo. La distanza media dal centro va da 0,41 a 0,13 in 2,5 s, e le code puntano tutte lì (`fogli/2_gocce_finale_verso_di_te.jpg`). La bussola vera cambia lato quando ti volti; questa no. Sguardo libero ±50°, piedi fermi. Se sei asciutto ti bagna il portello: dieci gocce dallo schianto sull'oblò.
- **Costo** zero. **Taglia** S sopra la 3.5. **Rischio 2:** funziona solo se prima non hanno mai sbagliato. Ogni bugia della bussola in due ore costa il finale. **Prova** `prova_gocce.gd`, ultimo controllo. **Indietro** un interruttore.
- **La frase per Steam:** «Le gocce sui tuoi occhi vanno da lei.»

## 5. Asset nuovi
- **Sporco della lente** 1024×576 in grigio, orlo delle palpebre, garza e pollice 256²: con numpy, sotto 1 MB. **Rumore**: `noise_rgba.png` c'è già. Niente modelli, niente Meshy.
- **Suoni** (audio): lo stacco di quando le gocce si fermano, un niente a 40 ms; l'acqua che copre l'orecchio insieme all'occhio, nel risveglio e nella caduta.

## 6. Cosa mi serve dagli altri
- **luce**: `SchedaLuce` col campo `grado`; `RegiaLuce` che moltiplica per `Pupilla.fattore`; vetri delle lampade a 1,8. E l'ordine: prima la LUT, poi si rimisura, poi l'esposizione, **partendo da 1,0**. AgX 1,0 ed esposizione 1,5 sopra i miei gradi portano la parete buia da 10 a 20 (P). Se il contrasto AgX scende di 0,1, quello dei gradi sale di altrettanto. **sala**: la luna girata prima, il grado dopo, sullo stesso foglio.
- **jilly_mente**: `Lei.punto_luce` e `Lei.vicinanza` veri dal primo istante; `morte_lei.gd` che legge `Ripresa`. **jilly_corpo**: due dita sotto il mento in 0,8 s, iride che regge a 40 cm. **regista**: `Regista.chiedi(&"retina")`.
- **acqua, mani**: un solo `bagnato` da 0 a 1, lo leggo io per le gocce; `underwater_post` resta 3D e viene prima della Lente, confermato. **atmosfera**: `Nave.u` per il pelo del risveglio, `Nave.lampo` con la direzione, `nave_richiamo` a zero finché hai le gocce. **meccaniche**: `respiro.gd` da 0 a 1; braccia fuori dal fuoco; anche `guarda_dietro` passa da `RegiaCamera`.
- **bambini_squalo**: i tempi nuovi nel JSON; nel finale due secondi con lo sguardo libero prima che la lanterna si spenga. **apertura, menu**: le stesse `Ripresa`, la stessa Lente; l'ultimo fotogramma prima del risveglio è nero vero.
- **interfaccia**: le palpebre partono quando finisce la `Ripresa`, non a 1,6 s fissi; avviso di fotosensibilità all'avvio. **audio**: battiti e fischi restano suoi, sullo schermo non li rifaccio. **racconto**: il sì alla sezione 4.
- **zone**: niente `CanvasLayer` a schermo intero e niente scritture sulla camera: si chiede un parametro. **tecnica**: tre calcoli e tre shader nel riscaldamento, tempo della scheda misurato a ogni candidata, `prova_luminosita.png` rifatta con la LUT nuova.

## 7. Trappole
1. **Due rimedi insieme.** LUT nuova ed esposizione alzata lo stesso giorno, e torna «troppo luminoso». L'autore se n'è accorto ogni volta.
2. **Colori dopo il dither.** Ogni contrasto messo in un `CanvasLayer` lavora su 8 bit e rifà i gradini. I colori stanno nella LUT e basta, e la LUT si legge al centro del texel: il test neutro resta in CI per sempre.
3. **Bordi rossi, battiti sullo schermo, neve, colori rotti quando lei è vicina.** Li hanno tutti. Il glitch vive tre decimi, nella fauce, e lì è suo.
4. **Rallentare il mouse, ammorbidire lo sguardo, ritardare la mira.** Mai. L'autore fece togliere il ritardo alla torcia.
5. **Tremare in continuo.** Un colpo ha un verso, un attacco e una fine. Un seno no.
6. **Una goccia che mente**, anche una, anche bella. E gocce per bellezza da asciutti.
7. **Il fuoco che si muove mentre giochi.** Solo nelle scene, solo se cambia quello che capisci.
8. **`get_image()` in gioco** e `needs_motion_vectors`: il primo ferma la scheda, il secondo compila pipeline nuove a metà corsa.
9. **Grana.** «Con la nebbia stona»: resta spenta. E niente bande nere: non sei al cinema, sei lì.
