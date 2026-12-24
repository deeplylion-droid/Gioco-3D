# Finitura, lente, camera: la paura toglie

Reparto `post_camera`, 24 dicembre, sulla 0.6.1. Percorsi relativi a `godot/`. **(P)** provato oggi in Godot 4.7.2 con prototipi miei; **(M)** misurato sui 244 riquadri delle fasce o letto nel codice; **(S)** stima, RTX 3060 a 1080p, preset alto, da verificare con `viewport_get_measured_render_time_gpu` (la usa già `qualita_automatica.gd`).
Prototipi che girano, prove e fogli da guardare: `/tmp/claude-0/s/039842774802/scratchpad/post_camera/consegna/`, da copiare in `labs/finitura/` il primo giorno.
Colori in codici 0-255. EV = stop di luce: 0 è il grigio medio, −5 la parete di una stanza buia.

## 1. Diagnosi

1. **Una riga sbagliata si mangia il buio.** (P) `impostazioni_grafiche.gd:576` riempie la LUT con `r / (N - 1)`, ma il motore la legge al centro del texel. Anche una LUT neutra porta 4 a 0, 6 a 2, 8 a 4, 16 a 12. Vale per tutte le zone e tutti i preset.
2. **La gradazione toglie il rosso a un gioco illuminato di rosso.** (P) Righe 592-593: meno rosso nelle ombre, poi un contrasto a retta che taglia. Una parete rossa a −4 EV dovrebbe uscire a 30: esce a **zero**. Con la nebbia viola (`colore_viola.gdshader:23,31`) un grigio da 13 diventa 0·1·6.
3. **Il risultato.** (M) Il 43% dei pixel sta sotto 4; nei tecnici e nel tunnel il 69%. Nella sala approvata a ottobre (`docs/report/qualita_sala/dopo_a_ingresso.jpg`) l'1%.
4. **Lontano è sempre sfocato.** (P) Fuoco fisso a 14 m (`:506`) in una sala da 45 e in un tunnel da 552: le lampade sono palline. Sfoca anche i trasparenti vicini, che ereditano la profondità del fondo: per questo le medusine sono dischi (`sala_accesa_01`, g009_o).
5. **Nel buio l'antialiasing è spento.** (P) SMAA ignora i bordi con meno di 13 livelli di differenza: su una barra da 9 su nero ammorbidisce 0 pixel; con la soglia a 0,02 ne ammorbidisce 564.
6. **La luce di lei è un punto bianco.** (P) AgX sbianca i nuclei forti; il colore vive nell'alone, e l'alone è spento perché a ottobre velava tutto: nel mio corridoio di prova alzava un muro nero da 4 a 33.
7. **La camera ha sei padroni e nessuno somma.** (M) `effetti_inseguimento.gd:194`, `getto_potente.gd:609`, `death_sequence.gd:161-186`, `jumpscare_glitch.gd:107`, `risveglio_squalo.gd`, e `impostazioni_grafiche.gd:537`, che rimette il campo visivo ogni volta che nasce una camera qualsiasi.
8. **Chi cade nella torre legge «[scena di morte provvisoria]»** (`death_sequence.gd:48`).
9. **Il glitch della presa può fare male.** (M) Dieci raffiche in 1,7 s, colori invertiti a caso a 60 Hz (`glitch_schermo.gdshader:41`); «Riduci i lampi» lo legge solo `tempesta.gd`.
10. **Dieci reparti mi chiedono un effetto a schermo.** Ognuno per conto suo sono dieci copie dello schermo, dopo il dither, a 8 bit. Serve un vetro solo.

## 2. La visione

> L'acqua che hai addosso è sua.
>
> Esci dalla piscina bagnato. Le gocce ti scendono sugli occhi, come devono. Poi una si ferma. Riparte di lato. Un'altra la segue. Vanno tutte a sinistra, a scatti, come formiche, verso un muro dove non c'è niente. Dentro ognuna, se guardi bene, c'è la stanza capovolta. E nella stanza capovolta, un punto rosa.
>
> Per due ore ti dicono dov'è. Non sbagliano mai.

**La regola: la paura toglie, non aggiunge.** Gli altri horror aggiungono: bordi di sangue, battiti, neve, tremolio. Lei ti toglie: prima l'azzurro dal nero, poi il fiato, poi mezzo secondo di mondo. Non compare niente; qualcosa che c'era smette.
**Sui pilastri.** Al 5: il buio resta buio, si legge perché la curva smette di mangiarlo, non perché si alzano le lampade (d'accordo con `luce`). Al 2: la nave respira, la camera no. Seguo `mani`: tremano le mani, l'orizzonte sta fermo.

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
- **Costo** 0,02 ms mentre cambia, un passaggio in meno, 2 MB (S). **Rischio 2:** nel tunnel scrisse «troppo luminoso» quando la nebbia portò la mediana da 3 a 6. Stima sugli scatti: media 16 → 21, mediana 12 → 17, sotto 4 dal 43 al 7%; tunnel, mediana 3 → 9. Se è troppo, si abbassa la manopola «Buio» di `luce`, non la curva. **Prova** `prova_gradi.gd` → `test_finitura.gd`: rosso a −4 ≥ 12, grigio a −5 ≥ 8, curva che non scende mai; foglio 1, stessa scena e stesse luci: pixel morti dal 27% a 0. **Tocca** «Notte fredda» (15 ottobre) e il colore viola (29 ottobre). **Indietro** la voce «Color grading», che resta.

### 3.2 Nitido fino in fondo · S · prima build
- **Vivi.** Esci dagli spogliatoi e vedi il muro di fronte, a quaranta metri. Gli oblò, gli sdrai in fila. Su uno c'è seduto qualcosa. A quella distanza non sai cosa. Prima era una pallina di luce.
- **Come.** «Profondità di campo» diventa Mai · Solo nelle scene (di serie) · Sempre; in gioco il fuoco non si muove mai da solo. `smaa_edge_detection_threshold=0.02` in `project.godot`. Nitidezza adattiva al 25% nella Lente.

| | Basso | Medio | Alto | Ultra |
|---|---|---|---|---|
| Bordi | FSR 1 al 67% + SMAA | FSR 1 all'85% + SMAA | SMAA | MSAA 4× |
| Riflessi SSR | no | 32 passi, mezza risoluzione | 64, mezza | 96, intera (`environment_set_ssr_half_size(false)`) |
| SSAO · SSIL | no | media · no | alta · media, 4 sfumature | ultra · alta, 6 |
| Nebbia volumetrica | no | 64 × 64 | 96 × 64 | 128 × 96, riproiezione 0,9 |
| Gocce · scia nei tubi | 12 · no | 24 · radiale | 24 · 8 letture | 24 · 12 |

- TAA e FSR 2 restano scelte a mano: l'acqua non scrive il suo movimento e sbava, e «è tutto offuscato» l'autore l'ha già detto (v0.2.0). Uscita HDR (`Window.hdr_output_requested`): la 4.7 ce l'ha, ma vuole il 2D in HDR e gli shader a schermo rifatti. Seconda ondata, con uno schermo vero.
- **Costo** −0,5 ms (S). **Rischio 1.** **Prova** `prova_smaa.gd`. **Tocca** la sfocatura lontana approvata il 15 ottobre. **Indietro** «Sempre».

### 3.3 Una lente sola per tutti · M · prima build
- **Vivi.** Niente, ed è il punto: torsione, condensa e palpebre sembrano lo stesso occhio, il tuo.
- **Come.** `lente.gdshader`, livello 45, l'unico passaggio a schermo intero; dentro, in ordine: pelo d'acqua, torsione, condensa, nitidezza, coperture, retina, bordi 0,18, dither. Asciutta costa quanto i due passaggi di oggi, bagnata il 30% in più (P, llvmpipe). L'HUD sale a 60: gamma e bordi non lo sporcano più.

| Chi | Chiede | Dove finisce |
|---|---|---|
| interni | il corridoio che si torce | `Lente.torsione` |
| tecnici, luce | il fosfene | `Lente.retina`, copiata sulla scheda senza rilettura |
| bambini_squalo | appannamento, tre spinte sul petto | `Lente.condensa`; `RegiaCamera.colpo` |
| infermeria | garza e pollice su mezzo schermo | `Lente.copri` (maschera 256²) e fuoco vicino |
| risalita | palpebre | `Lente.palpebre`, orlo curvo e morbido |
| show | abbaglio del faro | `Pupilla.abbaglia(dove, forza)` |
| torre | scia e gocce | `SciaCamera`, `GocceOcchi` |
| menu | le stesse gocce e la stessa condensa | gli stessi file |
| mani, meccaniche | un padrone, i colpi | `RegiaCamera` |
| luce | esposizione e contrasto | li scrive solo `RegiaLuce`; io le do LUT e un fattore |

- **Al massimo due cose insieme.** Fra T 6 e 10 dei tecnici, solo la retina. **Costo** 0,3 ms (S). **Rischio 2.** **Prova** a parametri zero l'uscita è uguale all'ingresso ±1. **Tocca** niente. **Indietro** `lente = false` rimette `post_processing.gdshader`.

### 3.4 L'alone ce l'ha solo lei · S · prima build
- **Vivi.** In fondo al corridoio due luci. Una è una lampada. L'altra ha l'aria intorno. Dopo mezz'ora lo sai senza che te l'abbiano detto: se una luce ha l'alone, è viva. Poi aspiri la sua acqua, e l'alone ce l'hai in mano tu.
- **Come.** `alone_di_lei.gdshader`: un quadrato additivo rivolto a te, nove letture di profondità perché sparisca dietro le cose; lo sporco della lente si accende solo lì dentro. Sul rosa di `LuceDiLei`, sull'occhio, sulla tanica. I vetri delle lampade scendono da 10-14 a 1,8 di emissione: oggi un rosso così forte esce bianco, a 1,8 esce rosso, e la luce che fanno non cambia.
- **Costo** 0,05 ms. **Rischio 1.** **Prova** (P, foglio 5) il muro nero dietro di lei passa da 4 a 6; col bagliore di ottobre andava a 33. **Tocca** niente: «glow spento» resta, è la sua scelta migliore. **Indietro** `alone = false`.

### 3.5 Le gocce sugli occhi vanno da lei · M · prima build

| Lei (`AcquaDiLei.fase`) | Le gocce |
|---|---|
| lontana | scendono a scatti, come l'acqua vera |
| gira, entro 14 m | si piegano verso di lei, quanto `vicinanza` |
| ARRIVA, 2 s | corrono da lei |
| SPEGNE, 1 s | rallentano |
| SILENZIO, 0,5 s | ferme. Tremano di mezzo pixel |
| ESCE | schizzano via dal punto dove si apre l'acqua; otto nuove |
| respinta | ricominciano a cadere. È così che sai di essere salvo |

- **Come.** `GocceOcchi` (`MultiMeshInstance2D`, 24 quadrati, livello 46). Ogni goccia è una lente che mostra tutta la stanza capovolta: se lei è in vista c'è anche lei, a testa in giù, grande tre millimetri (P, foglio 2). Seguono `punto_luce`, anche dietro di te. Bagnano: emergere (18), il getto contro un muro a meno di un metro (6), una goccia dal soffitto (1), gli scivoli (3 al secondo). Vivono 22 s: da asciutto non hai la bussola. Nel mezzo dello schermo sbiadiscono al 35%.
- Mai spiegate. Chi non sente il canto ha comunque la direzione.
- **Costo** 0,1 ms, si paga solo dove c'è una goccia: un terzo dei passaggi di oggi (P). **Rischio 2:** fastidio; opzione «Gocce sugli occhi», mai su Polaroid e menu. La bussola non mente mai. **Prova** `prova_gocce.gd`, 5 su 5: calma giù, lei a sinistra a sinistra (−0,28 schermi al secondo), silenzio zero, respinta giù, finale verso il centro. **Tocca** niente; prende il posto di `lens_drops()` in `underwater_post.gdshader`. **Indietro** `gocce = false`.

### 3.6 La paura toglie · M · prima build
- **Vivi.** Sala al buio, fermo dietro uno sdraio. Il nero è blu, come sempre. Poi non è più blu, e non sapresti dire quando è successo.
- **Cosa toglie, in ordine.** *Il freddo:* il nero va da petrolio a vino in 6 s, col peso di `vicinanza`; le luci non cambiano. *I lati:* oltre il 60% del raggio il fuoco si perde appena, al posto del bordo nero (`effetti_inseguimento.gd:18`). *Il corpo:* nel mezzo secondo di SILENZIO si fermano fiato, braccia, tanica, campo visivo: una fotografia. *L'aria:* mentre trattieni il fiato (`respiro.gd` di meccaniche) l'immagine è più nitida e i lati calano di 0,3 EV; quando ti scappa, il vetro si appanna dal basso per 0,9 s, e se lei è vicina il tuo fiato si accende di rosa. Poi ti ridà tutto in 4 s, al contrario.
- **Come.** `scripts/player/percezione.gd`: l'unico che legge `AcquaDiLei`, `SalaSottomarino`, `Regista` e scrive LUT, Lente, gocce e camera.
- **Costo** nullo. **Rischio 2.** **Prova** quattro scatti dallo stesso punto: nel nero, blu meno rosso passa da +3 a −2; con «Comodità» a zero resta solo il colore. **Tocca** «bordi scuri quando è vicina» (25 ottobre). **Indietro** `percezione = false`.

### 3.7 La pupilla ferita · S · prima build
- **Vivi.** Il lampo ti regala la sala intera. Poi la paghi: per due secondi il buio è più buio di prima, e la cupola ti resta negli occhi, verdognola, anche se ti volti. In quei due secondi il Regista può spostare una sedia.
- **Come.** Su `Tempesta.lampo`, dopo 0,09 s: −1,1 EV per la forza, 0,35 s fermo, ritorno con costante 1,1 s. Fissare la sua luce entro 12° costa fino a 0,4 EV di tutto il resto. **Mai sopra lo zero:** «l'occhio che si abitua al buio» l'autore l'ha bocciato il 4 novembre; questo è il contrario, è la luce che ti toglie il buio. Retina: `DrawableTexture2D.blit_rect()` copia lo schermo a 320×180 (P, nessuna rilettura), 2,5 s nella Lente.
- **Accordo coi tecnici.** Il loro fosfene mente una volta sola, con sei bambini. Perché la bugia funzioni, prima deve aver detto il vero: due lampi onesti nella sala, minuti 7-13. Dopo la bugia, mai più.
- **Costo** 0,05 ms. **Rischio 2.** **Prova** foglio 4; mai oltre l'esposizione base in 60 s. «Riduci i lampi»: niente pupilla, retina al 40%. **Tocca** niente. **Indietro** `pupilla = false`.

### 3.8 Un padrone solo per la camera · M · prima build
- **Vivi.** Spari contro il muro e la testa va indietro, una volta, e torna. Nel tubo le pareti si sciolgono ai lati e il fondo sta fermo. Quando hai paura, invece, niente. L'orizzonte non si muove, ed è peggio.
- **Come.** `scripts/player/regia_camera.gd`, `process_priority` 900: il solo che scrive posizione, rotazione e campo. Somma strati; le scene prendono un peso da 0 a 1. I movimenti sono la tabella di `mani` (loro 9): passo com'è, spavento zero, nave zero.
  - `colpo(verso, gradi, cm)`: una molla, attacco in un fotogramma, 7 Hz, smorzamento 0,45. Getto 0,6°; spinta sul petto 3 cm; onda d'uscita 1,6° e 3 cm; presa 4° e 9 cm; giunto del tubo 6 mm. Il tremito bocciato a novembre erano seni a regime: un ronzio non ha un verso, un colpo sì.
  - `campo`: opzioni + corsa 2,5° + tubi fino a 14° (torre) + scene. Fuori dalle scene mai più di 4° al secondo.
  - `SciaCamera` (`CompositorEffect` dopo i trasparenti): dalla profondità e dalla matrice del fotogramma prima, 8 letture, al più il 2,5% dello schermo, centro fermo, lancia esclusa. Senza vettori di movimento, quindi senza pipeline nuove; stesso risultato di quella coi vettori (P). Solo nei tubi, nella presa, nella caduta.
- **Costo** 0,35 ms, solo nei tubi (S). **Rischio 3:** tocca sei file. **Prova** `test_regia_camera.gd`: dopo ogni colpo torna a zero in 0,6 s; un controllo in CI vieta agli altri file di scrivere sulla camera. **Tocca** il tremito dei morsi (25 ottobre), che diventa un colpo. **Indietro** un interruttore per strato.

### 3.9 Il risveglio: mezza faccia nell'acqua · M · prima build

| s (`mostro_squalo_A_rig.json`) | Inquadratura | Curva |
|---|---|---|
| −4 → 0,5 | Nero, poi un occhio solo. Sei su un fianco, la guancia in un velo d'acqua: orizzonte a 78°, occhi a 6 cm. L'acqua taglia lo schermo dall'alto in basso e va e viene con la nave | periodo 2,8 s |
| 0,55 · 1,30 · 2,00 | I tre lampi. Un quarto di secondo prima l'acqua ti copre l'occhio. Si ritira, ed è più vicino | sale piano, scende svelta |
| 2,4 → 3,3 | Luce. Ti tiri su, 78° → 30°; la mano scivola, giù 7 cm; poi 8° | due strappi |
| 4,9 → 5,4 | La bocca: campo 62 → 50, fuoco a 50 cm. I denti, e dietro più niente | accelera |
| 7,60 | Il morso: 50 → 72 in due fotogrammi, 6 cm indietro | torna in 0,5 s |
| 8,40 | **Lei chiama.** Le gocce che hai sugli occhi si fermano. Poi vanno, tutte, verso la porta in fondo | la prima lezione, muta |
| 13,9 → 15,3 | In piedi. La camera è tua, senza stacco | 1,4 s |

- **Come.** `Ripresa` (Resource): chiavi `t, pos, guarda, campo, rollio, fuoco`, con l'interpolazione di `regia_spot.gd:_camera`, già collaudata nello spot. `risveglio_squalo.gd:_camera` legge le chiavi e tiene i suoi 24 cm dalla pelle. Il pelo lo disegna la Lente con la quota che decidiamo noi, non il piano vicino (`menu`: lì un'onda di 2 cm salta 208 pixel). Le tre spinte del bagnino e le mani ci stanno dentro.
- **Costo** nullo. **Rischio 2.** **Prova** foglio 3 (P); `test_interni` verde; scatti a −1 · 0,5 · 1,3 · 2,1 · 3,0 · 7,6 · 8,8. **Tocca** altezza e inclinazione di partenza (25 cm, 25°); lampi, annusata, goccia e niente tremolio restano. **Indietro** le chiavi di oggi.

### 3.10 La presa: è lei che ti gira il viso · M · prima build

| s | La prima volta allo stesso punto |
|---|---|
| 0 | Un colpo solo, 9 cm verso di lei. Il resto si ferma, gocce comprese |
| 0,1-0,9 | Due dita sotto il mento, piano, come a un bambino: la testa te la gira lei. Campo 62 → 46, fuoco sull'iride, tutto il resto −0,7 EV. Il suo fiato appanna il bordo in basso |
| 0,9-1,0 | Niente. Un decimo di fotografia |
| 1,0 | Il morso, a tempo col suono di oggi: 46 → 84 in tre fotogrammi, scia, tre raffiche (1,00 · 1,12 · 1,31) invece di dieci |
| 1,05-1,6 | L'acqua si chiude sulla lente dal basso, rosa. Nero. Riparti con dieci gocce sue ancora addosso |

- **La caduta**, al posto della scritta: 1,4 s, un colpo, l'orizzonte a 78°, l'acqua che ti copre l'occhio. Muori come ti sei svegliato. Il cerchio lo chiude la testa del giocatore.
- **Come.** `Ripresa` col bersaglio mobile in `death_sequence.gd:_camera_medusa`; il glitch diventa un parametro della Lente. Dalla seconda, 1,1 s come oggi; pozze, show e presa dolce del regista usano gli stessi pezzi. Con «Riduci i lampi» una raffica, niente inversione, niente lampo rosso.
- **Costo** 0,5 ms per un secondo. **Rischio 2:** servono le dita di `jilly_corpo`; senza, la camera basta. **Prova** otto scatti; `test_morte_breve`; mai più di tre lampi al secondo. **Tocca** «glitch forte» (17 ottobre): urlo, tempi e fauce restano. **Indietro** `presa_061 = true`.

### 3.11 Il finale: il fuoco racconta · M
- **Vivi.** *Girata:* prima gli occhi, 40° in 0,35 s, una pausa, poi il corpo. Vedi sei macchie di colore: il fuoco è rimasto sull'oblò. *Fermi:* il fuoco arriva in 0,9 s, da 0,6 a 2,3 m. Le macchie sono bambini. *Porge:* ti inginocchi, 42 cm in 1,1 s. Per la prima volta sei alla loro altezza. *Foglio:* campo 62 → 34, solo pastello; negli ultimi 1,6 s il fuoco scivola oltre il bordo, sul muro, dove un'ombra apre le braccia.
- **Come.** Tre `Ripresa` sui tempi di `sala_sottomarino.gd:1643-1660`, incastrate col girotondo di `bambini_squalo`. **Costo** 0,4 ms, solo qui. **Rischio 2.** **Prova** sei scatti; nel fotogramma giusto è nitido solo il soggetto giusto. **Tocca** la camera che scende sul foglio in un movimento solo (15 novembre). **Indietro** le chiavi di oggi.

### 3.12 Comodità, e la scheda che boccia gli scatti · S · prima build
- **Opzioni**, una scheda «Comodità» con `interfaccia`: movimento della testa 0-100 (oggi sì o no), scia Mai · Nei tubi · Sempre, gocce, bordi, campo 50-100, «Riduci i lampi» che comanda **anche** glitch, neon, retina e pupilla, puntino fisso contro la nausea (c'è già il mirino). Tutto vale a partita in corso.
- **Scheda** (`scheda_immagine.py`, in CI su una cartolina per stanza; le classi di luce le misura `luce`):

| Misura | Buono | Oggi: media · tecnici · tunnel | Sala, ottobre |
|---|---|---|---|
| Pixel morti (tutti i canali sotto 2) | ≤ 1% | 12 · **38** · 4 | 0 |
| Toni vivi sotto 32 (su 32) | ≥ 26 | 25 · 20 · **18** | 29 |
| P99 | ≥ 110, zone buie ≥ 80 | 73 · 38 · **33** | 128 |
| Solo rosso fra i pixel accesi | ≤ 45% | 14, risalita **66** | 1 |
| Bruciati | ≤ 0,5% | 0 | 0 |

- **A occhio, sei domande.** Dove guardo per primo? Ci sono tre piani? Che cosa fa quella luce? C'è una sagoma? A 160 pixel riconosco la stanza? Che cosa non torna? Due no, e lo scatto si rifà.
- **Costo** nullo. **Rischio 1.** **Tocca** «Oscillazione della camera», che diventa un cursore. **Indietro** 100 è oggi.

## 4. L'idea che nessuno si aspetta: vengono verso di te

Per due ore le gocce hanno detto la verità. Tu lo sai, anche se nessuno te l'ha spiegato: dove vanno loro, lì c'è lei.

L'ultima inquadratura. Il portello è chiuso, il canto è spento, i bambini ti guardano, la lanterna fa giallo. Lei se n'è andata. Sei ancora bagnato del tunnel e le gocce ti scendono sugli occhi, normali. Si fermano. Tu pensi: è qui. La cerchi: a sinistra no, a destra no.

Si muovono. Quelle di sinistra vanno a destra. Quelle di destra a sinistra. Quelle in alto scendono, quelle in basso salgono. Vengono tutte al centro. **Vengono verso di te.**

Un secondo e mezzo. La lanterna si spegne. Una manina prende la tua.

- **Che cosa vuol dire** non lo dice nessuno, ed è la domanda con cui si esce dal gioco: chi sei tu, se l'acqua ti riconosce? Nel disegno ci sei anche tu, in mezzo a loro.
- **Come (P).** È già scritta: `GocceOcchi.passo()` col punto al centro. Provata: la distanza media dal centro va da 0,41 a 0,13 in 2,5 s, e le code puntano tutte lì (`fogli/2_gocce_finale_verso_di_te.jpg`). Se a quel punto sei asciutto, ti bagna la porta: dieci gocce dallo schianto sull'oblò.
- **Costo** zero. **Taglia** S sopra la 3.5. **Rischio 2:** funziona solo se prima non hanno mai sbagliato. Ogni bugia della bussola in due ore costa il finale. **Prova** `prova_gocce.gd`, ultimo controllo. **Indietro** un interruttore.
- **La frase per Steam:** «Le gocce sui tuoi occhi vanno da lei.»

## 5. Asset nuovi
- **Sporco della lente** 1024×576 in grigio, orlo delle palpebre, garza e pollice 256²: con numpy, sotto 1 MB. **Rumore** 256²: `noise_rgba.png` c'è già.
- **Quarantotto cartoline**: una camera fissa per stanza e per stato (`cartoline.json` di `luce`), non un modello.
- **Suoni** (audio): lo stacco di quando le gocce si fermano, un niente a 40 ms; l'acqua che copre l'orecchio insieme all'occhio nel risveglio e nella caduta.
- Niente modelli, niente Meshy.

## 6. Cosa mi serve dagli altri
- **luce**: `SchedaLuce` col campo `grado`; `RegiaLuce` che moltiplica per `Pupilla.fattore`; AgX fermo a 1,15, o me lo dice (0,1 in meno lì sono 0,08 in più nella LUT); vetri delle lampade a 1,8; zone sfumate e non scambiate (`look_interni.gd:304`).
- **jilly_mente**: `punto_luce` e `vicinanza` veri dal primo istante, anche quando gira lontana: la bussola vive di quello. **jilly_corpo**: due dita sotto il mento in 0,8 s, iride che regge a 40 cm. **regista**: `Regista.chiedi(&"retina")`, e mai due effetti insieme.
- **acqua**: `UnderwaterEffect` che dice quanto sei bagnato. **atmosfera**: `Nave` per il pelo del risveglio, `Tempesta.lampo` con la direzione. **mani, meccaniche**: `respiro.gd` da 0 a 1; braccia fuori dal fuoco; anche `guarda_dietro` passa da `RegiaCamera`.
- **bambini_squalo**: i tempi nuovi nel JSON, l'ombra pronta 1,6 s prima della fine del foglio. **apertura, menu**: le stesse `Ripresa`, la stessa Lente; l'ultimo fotogramma prima del risveglio è nero vero.
- **audio**: battiti e fischi restano suoi: sullo schermo non li rifaccio. **interfaccia**: HUD a 60, «Comodità», avviso di fotosensibilità all'avvio. **racconto**: il sì alla sezione 4. **materiali**: ruvidità mai sotto 0,08, o l'SMAA perde contro i riflessi.
- **zone**: niente `CanvasLayer` a schermo intero e niente scritture sulla camera: si chiede un parametro. **tecnica**: tre calcoli e tre shader nel riscaldamento, tempo della scheda misurato a ogni candidata, `prova_luminosita.png` rifatta con la LUT nuova.

## 7. Trappole
1. **Alzare le lampade perché «non si vede».** L'autore se n'è accorto tre volte. Prima la riga 576.
2. **Colori dopo il dither.** Ogni contrasto messo in un `CanvasLayer` lavora su 8 bit e rifà i gradini. I colori stanno nella LUT e basta.
3. **LUT con `r / (N - 1)`.** Il centro del texel è `(r + 0,5) / N`. Il test neutro resta in CI per sempre.
4. **Bordi rossi, battiti sullo schermo, neve, colori rotti quando lei è vicina.** Li hanno tutti. Il glitch vive tre decimi, nel morso, e lì è suo.
5. **Rallentare il mouse, ammorbidire lo sguardo, ritardare la mira.** Mai. L'autore fece togliere il ritardo alla torcia.
6. **Tremare in continuo.** Un colpo ha un verso, un attacco e una fine. Un seno no.
7. **Una goccia che mente**, anche una, anche bella. E gocce per bellezza da asciutti.
8. **Il fuoco che si muove mentre giochi.** Solo nelle scene, solo se cambia quello che capisci.
9. **`get_image()` in gioco** e `needs_motion_vectors`: il primo ferma la scheda, il secondo compila pipeline nuove a metà corsa.
10. **Grana.** «Con la nebbia stona»: resta spenta. E niente bande nere: non sei al cinema, sei lì.
11. **Usare la retina tre volte.** Alla terza è un filtro.
