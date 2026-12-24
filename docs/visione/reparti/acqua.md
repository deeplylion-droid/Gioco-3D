# L'acqua (reparto `acqua`)

Base: 0.6.1 e `lavoro/stupore`. Percorsi relativi a `godot/`. **M** = misurato sugli scatti del gioco (luminanza 0-255); **P** = provato oggi in un banco Godot 4.7.2 con gli shader veri del gioco; **C** = calcolato fuori dal motore con le stesse formule e le stesse texture; **S** = stima. Taglie: S un file, M due o tre, L un sistema. Il prototipo (shader, compute, generatore delle onde, scene di prova, conteggi) sta in `/tmp/claude-0/s/039842774802/scratchpad/`: `acqua_lab/labs/acqua/addons/acqua2/` e `prove/`, `acqua_strumenti/py/`, scatti in `acqua_scatti/foglio_{p2,v2,c1,r2p3,b1}.jpg`. Da copiare subito nel ramo: lo scratchpad non dura.

## 1. Diagnosi

1. **La sua luce non entra nell'acqua.** `scripts/creature/acqua_di_lei.gd:1035` crea una `OmniLight3D` qualsiasi; `register_underwater_light()` esiste (`addons/acqua/scripts/water_manager.gd:198`) e non lo chiama nessuno. Al banco lo stesso codice dà piastrelle rosa e acqua nera (P). Il segnale più importante del gioco si vede dappertutto tranne che nell'acqua.
2. **L'acqua di oggi trattiene sempre il fiato.** Una lampada rossa riflessa resta una lampada: 4 o 5 pezzi, con l'85% della luce in uno solo (P). L'acqua vera la fa in venti pezzi. È il dettaglio che fa dire «videogioco», ed è il posto dove nascondere il segnale migliore che abbiamo.
3. **Esce dall'acqua e non la bagna.** All'uscita e al ritorno (`acqua_di_lei.gd:785`, `:806`, `:884`) ci sono solo suoni: nessun anello, nessuna schiuma, nessuna goccia. `WaterFloater` (scie, schizzi, galleggiamento) è scritto e non lo usa nessuno: né lei, né lo squalo, né i bambini, né tu.
4. **È nera.** Stessa vasca, stesso stile: prova di ottobre mediana 40, oggi 4, con l'81% dei pixel sotto 8 (M, `sala_accesa_02` g011_n). Piscina 6-7 (g009_o). Canale del tunnel fra 2 e 6: sembra asfalto bagnato (g018_e).
5. **Sono sei acque diverse:** `water_surface` (vasche), `water_flow` (fiume, tunnel, scivoli), `water_inseguimento` (torre), `water_murky` (condotte, menu), `acqua_acquario` (pannelli luminosi), tre veli scuri sull'oblò (`oblo_lei.gd:436`: lei sembra appesa in aria, `lei_oblo.jpg`). Solo la prima rifrange, assorbe e riflette. In `water_flow.gdshader:96` il riflesso è un numero fisso, 0,02: 552 m di tunnel non riflettono niente.
6. **Si muove come carta da parati.** Due normali che scorrono. Le caustiche nascono da 48 onde vere, il pelo da altre due: la luce che vedi non la disegnano le onde che vedi. L'unica onda lunga del progetto sta nello spot (`shaders/spot/acqua_onde_spot.gdshader:294`); la piscina a onde non ne ha.
7. **I muri non sanno di avere l'acqua davanti.** Fuori dall'acqua niente vene di luce (`water_receiver.gdshaderinc:99`). Eppure tutti i muri e i soffitti della sala hanno già `wet_surface` (`sala_principale.tscn:268`): manca solo la luce.
8. **Riflette lampade spente.** La cubemap si scatta al caricamento (`water_body.gd:474`) e mai dopo il blackout. La tabella tiene le prime 12 masse registrate, non le 12 vicine (`water_manager.gd:158`). Le pozzanghere senza SSR sono buchi neri (`reflected_light_source = 1` in `ambiente_sala.tres`, `ambiente_interni.tres`).
9. **Il bagnato è uno stampino, il getto è fatto di palline.** 80 decal che sbiadiscono insieme in 33 s (`addons/grafica/getto_potente.gd:502`), niente che coli; 1.870 particelle fra spruzzo e impatto e nessun corpo d'acqua.
10. **Sotto il pelo non c'è un sotto:** nessuna lama di luce, nessuna finestra tonda sul mondo di sopra, un pelo senza spessore.

**Da tenere:** l'ottica di `water_surface` (è buona: va data a tutti), la simulazione delle increspature, i pigmenti di `WaterMix`, `SchizzoTuffo`, il risucchio, le onde dello spot.

## 2. La visione

> Non guardare lei. Guarda le lampade nell'acqua.
> Finché sono a pezzi, l'acqua è solo acqua. Quando ne vedi una intera, ferma, come in uno specchio, qualcosa là sotto sta trattenendo il fiato. Hai mezzo secondo.
> I cerchi, qui, non si allargano: si chiudono. La sua acqua, se la versi, si rialza e torna a casa da sola. E lo specchio la mostra mentre esce, quando fuori non c'è ancora nessuno.

**Altrove fa paura l'acqua che si muove. Qui fa paura quella che si ferma.** Una sola acqua dal menu al portello, che dondola con la nave. Il rosa non è una luce dentro l'acqua: è l'acqua che diventa sua. Pilastri: li seguo tutti; il 4 lo rovescio, perché il segnale più forte è la quiete. La lingua è una sola e non cambia mai (col regista):

| Cosa guardi | Calma | Lei c'è | Arriva, 3,0 s | Fiato, 0,5 s | Esce |
|---|---|---|---|---|---|
| **Lampade riflesse** | in venti pezzi | intere solo dentro una chiazza di 1,7 m che si sposta | la chiazza arriva a 3,4 m | tutte intere | esplodono |
| **Pelo** | onde, e pende con la nave | liscio nella chiazza; un anello ogni 2,4 s **che si chiude** | anelli che si chiudono uno dietro l'altro, gobba di 5 cm | vetro | corona, schiuma, anelli che si aprono |
| **Muri, soffitto** | vene chiare e lente | una macchia di vene rosa sopra di lei | corre verso il punto | ferma | si strappa |
| **Quello che galleggia** | dondola | **si gira verso di te**, 20° al secondo | si scosta | fermo | salta |

È la tabella di `jilly_mente` 7 e lo «specchio» di `risalita_fiume`, disegnati. Si legge in bianco e nero, al preset basso e senza audio. **Lo squalo è il contrario di lei:** lui rompe l'acqua (gobba di 9-12 cm, schiuma, scia che si apre), lei la stira. Le gocce ferme a mezz'aria no: quelle succedono una volta sola, nel «fiato» di `atmosfera`; questo mezzo secondo è il seme che lo prepara.

**Tre cartoline.** (1) Buio, e sul soffitto una rete di luce verde con dentro una macchia rosa. (2) Il canale del tunnel, mezzo chilometro di lampade rotte. (3) Lei intera e capovolta nello specchio, e sopra l'acqua nessuno.

## 3. Interventi

### 3.1 L'acqua trattiene il fiato · M · prima build
- **Vivi.** Sala al buio, accucciato a due metri dalla vasca. La lampada rossa sul pelo è uno sciame di virgole. A 0,0 s le virgole a destra si cuciono: tre, due, una riga. Una chiazza di vetro larga come un tavolo scivola verso di te, e dove passa le gocce del soffitto non fanno più cerchi. A 2,0 gli anelli partono dal bordo e si chiudono su un punto, a un metro da te. A 3,0 la lampada è una lampada: intera, capovolta, ferma, mentre la nave dondola. Hai già imparato a spostarti. A 3,5 esplode.
- **Come (P per lo shader).** `addons/acqua/scripts/lingua_acqua.gd`, figlio di `WaterManager`, è l'unico che scrive due globali: `water_lei` (x, z, raggio, presenza) e `water_lei_stato` (arrivo, fiato, quota del pelo, tempo della fase). Legge `AcquaDiLei.fase` e `punto_luce`, poi `Lei.segno()`; per tunnel e fossa `LeiTunnel` e `LeiSbuca`. LONTANA con `vicinanza` > 0,1: presenza a 1 in 1,2 s, raggio 1,7, e un battito di arrivo a 0,35 ogni 2,4 s. ARRIVA: arrivo 0→1 in 2,0 s, raggio a 3,4. SILENZIO: fiato a 1 in 0,12 s. ESCE: in due fotogrammi fiato 0 e arrivo −1, e gli stessi anelli si aprono. Vale solo dove il pelo è entro 0,6 m dalla sua quota.
```glsl
float quiete(vec2 xz){ float d = length(xz - water_lei.xy);            // 1 = specchio
  return clamp(max(water_lei.w * (1.0 - smoothstep(water_lei.z*.45, water_lei.z, d)), water_lei_stato.y), 0., 1.); }
vec2 anelli(float r){ float k = 9., f = r*k + sign(water_lei_stato.x)*water_time*7.;  // + si chiudono, - si aprono; x altezza, y pendenza
  float e = abs(water_lei_stato.x) * (1.-water_lei_stato.y) * exp(-r*.55) * smoothstep(.05, .4, r);
  float g = .05 * max(water_lei_stato.x, 0.) * exp(-r*r/.22);          // la gobba
  return vec2(sin(f)*.035*e + g, cos(f)*k*.035*e - g*2.*r/.22); }
// in water_surface: s = (s*.45 + onde.xy*forza) * (1.-q) + dir*anelli(r).y;  ROUGHNESS = mix(rough, .02, q);
```
- **Costo** 0,06 ms (S); identico al basso: lo stato sta nella normale, non nel riflesso. **Rischio 2:** senza lampade riflesse non si vede. Ogni specchio da cui lei esce ne ha almeno due visibili dalla strada (`luce`, `zone`).
- **Prova (P, `foglio_p2.jpg`).** La lampada rossa contata in pezzi: oggi 4-5, calma 20-27, lei c'è 15, arriva 9, fiato 2. Da fermi gli anelli da 2 cm si leggono poco: si parte da 3,5 e si tara in movimento. In gioco `test_lingua_acqua.gd`: calma ≥ 8, fiato ≤ 2, anche in scala di grigi, in vasca, canale e pozza. **Tocca** niente: l'avviso resta di 3,5 s. **Indietro** `LinguaAcqua.attiva = false`.

### 3.2 Esce bagnata · M · prima build
- **Vivi.** 3,50: il vetro si gonfia, e per due decimi il suo viso è ancora sotto un lenzuolo d'acqua, i lineamenti tirati. 3,72: il lenzuolo si strappa dall'alto. La corona ti arriva addosso, l'onda batte sul bordo, torna, si porta via una paperella. Lei resta lì e gocciola: le senti una a una sul pavimento. Quando se ne va, l'acqua si richiude e continua a dondolare per otto secondi. Rosa.
- **Come.** *Luce:* `register_underwater_light(_luce, 1.6, 5.0)` in `_assicura_lei()`. **La riga da sola non basta:** l'acqua mangia il rosso, AgX brucia il resto, e la sua luce diventa una luna grigia (P, `foglio_p1.jpg`). Serve un assorbimento suo in `water_glow_inscatter`: `sg = sigma_t*0.25 + vec3(.15,.60,.25)`, colore `× vec3(1.,.26,.72)`. Al centro la saturazione passa da 0,27 a 0,61 e la tinta da 300° a 326° (`ROSA` è 327°), e resta 320° fino in fondo: mai rossa, che è la nave (C). Nel motore la vasca passa da mediana 4 a 16, e i pixel sotto 8 dal 76 al 19% (P): quando lei c'è, l'acqua si accende. La riconosce dal segno di `c.a`, che oggi nessuno shader legge. *Lenzuolo:* semisfera 32×16, raggio 0,55, legata all'osso della testa da −0,10 a +0,35 m dal pelo, con l'ottica dell'acqua; poi `discard` su un rumore che scende in 0,18 s, e da quel bordo partono le gocce. *Tuffo:* nei due timer che oggi fanno solo il suono, `SchizzoTuffo.schizza(punto, 1.0)`, `WaterBody.splash(punto, 2.2)` e tre `add_impulse` ogni 0,12 s; al ritorno 1,6. *Scia rosa:* canale A di `ripple_sim.glsl`, libero: `a = mix(a, media4, .4) * .9992`, 40 secondi. *Gocciola:* sei emettitori su mani, gomiti e orlo (`jilly_corpo`). *Tutti gli altri:* un `WaterFloater` a testa per giocatore (raggio 0,18), squalo, agnellino, giocattoli.
- **Costo** 0,2 ms per due secondi. **Rischio 2.** **Prova** fogli a 3,45 / 3,60 / 3,75 / 4,2 s; test: dopo ogni uscita la simulazione ha impulsi. **Tocca** la luce del 15 novembre, che resta solo nell'acqua. **Indietro** `BAGNA = false`.

### 3.3 L'acqua scrive sui muri · M · prima build
- **Vivi.** Giri l'angolo. Buio. Sul soffitto in fondo una rete di luce verdina respira con la nave. Poi un pezzo di quella rete, grande come un tavolo, diventa rosa e ti viene incontro camminando sul soffitto. Le vene si aprono a ventaglio da un punto solo: le segui all'indietro con gli occhi, e il punto è lei. Non hai visto né lei né l'acqua.
- **Come (P e C).** Due funzioni in `water_receiver.gdshaderinc`, chiamate da `wet_surface` e dai muri di `materiali`. **Vene sue:** il raggio dalla sua luce al muro buca il pelo in `q = lp.xz + (wp.xz-lp.xz)*k`, con `k = hw/(hw+1.333*ha)` (hw sotto, ha sopra il pelo); lì si leggono le caustiche, per `exp(-(vec3(.25,.75,.45)+torb*.35)*lungo)`. **Rimbalzo delle lampade** (h altezza sul pelo, d distanza dal bordo): `q = wp.xz + n.xz*h*.8`, scala 2,6 × (1+0,30h), lod 0,6+0,70h, spostato da un rumore di 0,8 m, seconda rete al 35%, chiazze da 0,35 a 1,65, per `exp(-(h+1.2*d)/2.4)`; mai sui pavimenti. Va in `EMISSION = albedo * luce`. Il colore per vasca lo fa la CPU: somma delle lampade entro 6 m × 0,35, rifatta quando cambiano le luci: al blackout le vene chiare muoiono, e restano le sue.
- **La mappa.** `water_mappa_tex`, 128² R8 su 64×64 m: ogni pixel dice qual è la massa più vicina (`Image.fill_rect`, ridisegnata ogni 4 m di cammino). Una lettura al posto del ciclo su 12, e le masse salgono a 48: dentro anche le 25 pozze, il cui soffitto diventa la mappa di dove sta lei (`infermeria_pozze`).
- **Costo** alto 0,3 ms, medio 0,15, basso solo le sue vene 0,05 (S). **Rischio 2:** se `q` si taglia al bordo della vasca vengono righe orizzontali, se si alza il contrasto viene pelle di giraffa (P); i valori qui sopra vengono da sei prove e nel motore tengono (P, `foglio_v2.jpg`). Sulle piastrelle blu le sue vene virano al viola: colore di partenza più caldo, (1; 0,22; 0,55). **Prova** soffitto della vasca d'arrivo acceso, spento, con lei. **Tocca** «niente caustiche nelle pozze» (31 ottobre), che resta per il fondo. **Indietro** `rimbalzo = 0`.

### 3.4 Una sola acqua · L · tunnel, fiume e condotte nella prima build
- **Vivi.** Il canale del tunnel non è più una striscia nera. È una strada di lampade rotte che scorre accanto a te per mezzo chilometro, con dentro il verde, il fondo, un braccialetto di carta che ti segue. Ti accorgi che hai smesso di guardare avanti: guardi l'acqua. È quello che lei voleva.
- **Come (P per il canale, `foglio_c1.jpg`: nell'acqua entrano le lampade, pixel oltre 60 dallo 0,6 al 2%).** `acqua_ottica.gdshaderinc`: onde, quiete, anelli, assorbimento, bagliori, SSR, schiuma. La leggono in tre:

| Shader | Prende il posto di | Dove |
|---|---|---|
| `water_surface` | sé stesso | vasche, pozze, menu, show |
| `acqua_corrente` | `water_flow`, `water_inseguimento`, `water_murky` | fiume, tunnel, scivoli, torre, condotte. Basta cambiare lo shader di `assets/fiume_lento/acqua_fiume.tres`, tenendo i nomi dei parametri. `corpi[4]` per gobbe e scie. Se la squadra del fiume ha già scritto `acqua_fiume.gdshader` si parte da quello: il file è uno solo |
| `acqua_vetro` | `acqua_acquario`, i veli dell'oblò | acquari, oblò, finestre dello show, SB1: il volume si calcola dentro il vetro, 8 passi (4 al medio, 1 al basso), con menisco, bolle e lei che sfuma nel verde |

  Il canale ha due triangoli per sezione (`sala_sottomarino.gd:891`): diventano 8 quadrati per 0,25 m, 1 m oltre i 20 di distanza. Torbidità 0,25, ruvidità 0,045.
- **Costo** alto 1,2-1,8 ms a mezzo schermo d'acqua, medio 0,7, basso 0,25 con cubemap (S). **Rischio 3:** una zona alla volta, con foglio prima e dopo. **Prova** g009_e, g012_o, g018_e e `acquari.jpg` rifatti. **Tocca** i verdi delle vasche della torre (22 ottobre), che restano come tinta; nei tubi da sotto resta opaca (30 ottobre). **Indietro** i `.tres` tornano sugli shader vecchi, che non si toccano.

### 3.5 La piscina torna a fare le onde · M · prima build
- **Vivi.** La macchina delle onde è spenta da ieri notte. Eppure, ogni sette secondi, una cresta sola parte dal muro, attraversa il buio e si rompe sulla spiaggia: un metro di piastrelle che si bagna, coriandoli trascinati indietro, silenzio. È la nave. Dopo un po' cammini contando. Poi, una volta, l'onda arriva prima.
- **Perché è vero.** Una vasca dondola col suo periodo, `T = 2L/√(g·h)`. La pozza misura 14 m di traverso e 9,3 verso la spiaggia, con 0,7 d'acqua: 10,7 e 7,1 secondi. Il rollio di `atmosfera` ha due periodi: 10,7 e 7,3. La piscina è in risonanza con la nave, e nessuno l'ha deciso (la vasca d'arrivo, 6,8, quasi).
- **Come.** *Onde (P):* `onde_3d.png`, 128×128×64 RGBA, dalle stesse 48 onde di `caustics_3d.png` (`caustics()` in `labs/acqua/tools/genera_texture_acqua.py`, seme 1997: basta salvare anche pendenza, altezza e cresta). Le caustiche ricalcolate somigliano a quelle dell'addon per 0,974: **l'onda che vedi disegna la luce che vedi**. Scala 2,0 m, forza 0,9. *Schiuma:* nasce dalle creste (canale A) e dagli impulsi, muore sciogliendosi in pizzo (`smoothstep(1.-quanta, 1.-quanta+.12, foam)`), e prende la luce della stanza. *Pendenza:* le sei righe di `atmosfera` 3.4. *Cresta:* `onda_lunga()` dello spot portata in `acqua_ottica`, fase legata a `nave_moto.w`, 12 cm al largo e 20 a riva, 2,6 m/s. La spiaggia ha pendenza 0,15: il bagnasciuga corre 1,1 m su e giù. *Galleggianti:* `get_surface_height()` somma le sei onde maggiori. «Arriva prima» si usa una volta sola (`Nave.sfasa`, regista).
```glsl
vec4 onda(vec2 p, float t, float sc, float lod){ vec4 o = textureLod(water_onde_tex, vec3(p, t), lod);  // sampler3D: RG pendenza, B altezza, A cresta
  return vec4((o.rg*2.-1.)*.5, (o.b*2.-1.)*.012*sc, o.a); }
vec4 onde(vec2 xz, float sc, float lod){ float t = water_time*.22; mat2 m = mat2(vec2(.8,-.6), vec2(.6,.8));
  vec4 a = onda(xz/sc, t, sc, lod), b = onda(m*(xz/(sc*2.7)) + vec2(.31,.77), t*.61+.5, sc*2.7, lod);
  b.xy = b.xy*m; return vec4(a.xy+b.xy, a.z+b.z, max(a.w, b.w*.6)); }
```
- **Costo** zero sulla scheda: toglie due normali e mette due letture. **Rischio 2:** soglie di gioco sulla quota ferma (`test_enigma_giocattoli`). **Prova** otto fotogrammi in 7 s dalla spiaggia. **Tocca** l'acqua quasi ferma della pozza. **Indietro** `onda_altezza = 0`.

### 3.6 Il verde che si beve la luce · M · prima build
- **Vivi.** Ti affacci. A mezzo metro il gradino è turchese, a un metro è bottiglia, a due c'è una lampada da fondale che sembra lontanissima. Accanto c'è qualcosa di appoggiato. Il verde se l'è quasi bevuto.
- **Come (P, `foglio_r2p3.jpg`).** `stile_3_scura.tres`: assorbimento da (1,35; 0,75; 0,80) a **(0,95; 0,24; 0,20)**, torbidità 0,16, diffusione (0,03; 0,16; 0,17) con ambiente 0,012, riflesso 1,4. **I numeri da soli non bastano:** senza una luce dentro, l'acqua resta nera (86% sotto 8). La accendono due lampade da fondale per vasca, `WaterGlowLight` (0,62; 1,0; 0,88), energia 1,5, portata 5, bagliore 1,0, a 20 cm dalla parete e 85 sotto il pelo: mediana da 3 a 16, sotto 8 al 27%. Dopo il blackout ne resta una su quattro, a metà, e trema. `_update_glow_table()` tiene le prime quattro registrate: va ordinata, prima la sua, poi le più vicine alla camera, se no le lampade spengono lei. Cubemap rifatta a ogni cambio di luci, una vasca per fotogramma. *La festa:* una `MultiMesh` per vasca con 200 coriandoli e 12 stelle filanti che seguono corrente e anelli. *Olio,* solo condotte e stazione: `0.5+0.5*cos(6.283*(spessore*vec3(1.,1.25,1.55)))` × 0,08 sul riflesso, mai rosa.
- **Costo** 0,1 ms, luci senza ombra dentro i quattro bagliori che ci sono già. **Rischio 1.** **Prova** g011_n rifatto: P95 da 37 a oltre 60, pixel sotto 8 dall'81% a meno del 30% con le lampade e del 65% al buio. **Tocca** i valori degli stili di ottobre, non i nomi; pozze opache e liquido opaco come sono. **Indietro** i `.tres` vecchi in `presets/scartati/`.

### 3.7 La sua acqua torna a casa · L · prima build (con `meccaniche`)
- **Vivi.** Vuoti la tanica rosa contro il muro per farti luce. La macchia resta accesa e cola, come tutte. Arriva a terra. E non si asciuga: si raccoglie in fili e si mette in cammino, piano, tutta dalla stessa parte, anche quando la nave pende dall'altra. La segui con gli occhi fino alla vasca in fondo. Sta tornando da lei. A dirle dove sei.
- **La regola.** «Casa» è lo specchio dove sta lei adesso, se è entro 12 m; se no, l'acqua più vicina. Una goccia rosa versata per terra è una domanda, e il filo ti risponde. Ma la risposta la sente anche lei.
- **Come (P, `foglio_b1.jpg`: il giro completo, dal muro alla vasca).** `VolumeBagnato`: 96×40×96 celle da 12,5 cm intorno a te, due `Texture3DRD` da 3 MB, un passo di compute ogni 50 ms. R è l'acqua chiara, G la sua. Le scrivono getto, passi, tuffi, lei che gocciola, la riva che si ritira. I muri le leggono con una lettura sola e una soglia di rumore stirato in verticale: il bagnato scende in fili, non in blocco. A terra il rumore è polare intorno a casa, e i fili puntano tutti lì, come radici. Con un'emissione piena sembra vernice: velo a 0,3 e solo le perle in testa ai fili a 1,0. Quando un filo arriva, `SensoDiLei` lo sente (quanto, lo decide `meccaniche`).
```glsl
R = max(R - .0008, mix(R, R_sopra - .016, .35));                              // la chiara cola e si asciuga dov'e', in 60 s
if (c.y > pavimento + 1) G = max(G - .0048, mix(G, G_sopra - .008, .35));      // la sua cola
else { vec2 v = casa - vec2(c.xz); bool x = fract(n*.618 + float((c.x*7+c.z*13)&15)/16.) * (abs(v.x)+abs(v.y)) < abs(v.x);
  G = mix(G, max(x ? G_dietro_x : G_dietro_z, G_sopra), .2) - .0016; }          // e a terra cammina: 0,5 m/s, un asse alla volta
```
- **Costo** 0,1 ms di media, 6 MB; al basso 64×32×64 (S). Toglie 80 decal. **Rischio 3:** la quota del pavimento viene da un raggio sotto il giocatore; su scale e pozzi la sua acqua cola e basta. **Prova** `prova_bagnato.tscn`: colpo, cola, torna, casa. **Tocca** le chiazze del getto B: identiche all'impatto, poi colano. **Indietro** `volume_bagnato = false` rimette le decal.

### 3.8 Il getto è una corda · M · prima build (con `meccaniche`)
- **Vivi.** Non escono palline: esce una corda di vetro grossa come un polso. A due metri comincia a tremare, a cinque si strozza in perle, a otto è pioggia. Sulle piastrelle apre un piatto d'acqua largo un metro che corre in fuori; sul canotto rimbalza; sulla tela sparisce e la scurisce. Su di lei si piega, e le gira intorno alla faccia come se la conoscesse.
- **Come.** Sul tubo che c'è, raggio `r = r0*(1 + .45*smoothstep(1.5,5.,s)*sin(s*6.283/(9.*r0) - w*t))` (un filo d'acqua si spezza così, ogni nove raggi), `discard` dove si strozza; rifrazione, ruvidità 0,03, `bagliore` 0,06 chiara e 1,2 sua. `ventaglio.gdshader`: disco 24×6 sulla normale del colpo, strisce che corrono in fuori a 4 m/s, orlo di perle, piega in basso sui muri. Particelle da 1.870 a 520. Il materiale colpito sceglie il ventaglio. *Aspirare:* il pelo si incava di 8 cm (`set_flow` 1) e le lampade riflesse ci cadono dentro a spirale; la chiara sale in una colonna che gira, la sua in un nastro solo, che tira indietro.
- **Costo** −0,2 ms: meno trasparenze una sull'altra (S). **Rischio 2:** lo stile B è approvato, foglio affiancato a 1, 4, 8 m. **Indietro** `corda = false`.

### 3.9 Sotto il pelo · L · prima build per menu, caduta e SB1; poi la galleria dello show
- **Vivi.** L'acqua ti copre l'occhio e il suono si chiude. Sopra di te la stanza è tutta dentro un cerchio, curva come in una palla di vetro; fuori dal cerchio c'è solo lo specchio del fondo. Lame di luce scendono dalle lampade e si muovono con le onde. Una, laggiù dove non ci sono lampade, è rosa. E si sposta.
- **Come.** In `underwater_post.gdshader` (è 3D e legge la profondità: resta mio, prima della `Lente`). *Lame:* 8 passi entro 6 m (4 al medio, 0 al basso); ogni passo risale lungo la luce fino al pelo e legge le stesse caustiche, per l'assorbimento. *Neve marina:* due strati di celle nello shader, niente particelle. *Cerchio:* in `water_surface` da sotto, oltre 48,6° riflessione totale del fondo, dentro stanza rifratta, orlo largo 2° appena iridato. *Menisco:* il piano vicino è alto 6 cm, quindi la riga scura è di 0,35 cm: più grossa sembra una cornice. `distanza_vetro` 0,65 m per il menu; `min_depth` da 0,5 a 0,25; `bagnato` 0-1 e segnale `emerso` per le gocce di `post_camera`.
- **Costo** 0,6 / 0,3 / 0,05 ms, solo sotto (S). **Rischio 3.** **Prova** quattro scatti fissi, uno per posto, più uno col pelo a metà schermo. **Tocca** «l'occhio non va sotto il pelo» nei tubi: rispettato. **Indietro** `lame = 0`, `cerchio = false`.

### 3.10 Sipari, rivoli, pozzanghere · M · pozzanghere prima, sipari con lo show
- **Vivi.** Il neon del bar sta tutto nella pozza ai tuoi piedi, capovolto. Ci cammini dentro e si rompe. Dietro la cascata dello show una sagoma si ferma. Passi la lancia: il sipario si apre come una tenda. Non c'è niente. Si richiude, e la sagoma c'è ancora.
- **Come.** *Pozzanghere:* una cubemap di zona da 256² passata a `wet_surface` come riserva dell'SSR (oggi: nero), anelli analitici dai passi con `add_drop_ring`. *Sipario:* `sipario_acqua.gdshader`, coordinata `sqrt(y)` perché l'acqua acceleri davvero, si sfrangia in fili dopo 2 m, legge lo schermo spostato del 3-8% (le sagome dietro si vedono), `taglio` (x, larghezza) per getto e giocatore. *Rivoli:* `velo(wp, n)` sui muri guidato da `nave_acqua.y`, come chiede `atmosfera` 3.10; colonne di 6-15 cm che pendono con la nave.
- **Costo** 0,2 ms. **Rischio 2.** **Prova** pozzanghera vista senza SSR. **Tocca** niente. **Indietro** un parametro per parte.

### 3.11 Quanto costa tutto insieme (S, RTX 3060, 1080p, mezzo schermo d'acqua)

| | Oggi | Alto | Medio | Basso |
|---|---|---|---|---|
| Superfici (3.1, 3.4, 3.5) | 1,4 | 1,5 | 0,7 | 0,25 |
| Muri e bagnato (3.3, 3.7, 3.10) | 0,5 | 0,9 | 0,5 | 0,2 |
| Getto e tuffi (3.2, 3.8) | 0,6 | 0,5 | 0,3 | 0,2 |
| Sott'acqua (3.9), solo sotto | 0,2 | 0,6 | 0,3 | 0,05 |

Memoria: +5 MB onde, +6 bagnato, +2 cubemap; −80 decal, −3 shader in uso. Nel pacchetto +3 MB. Il banco su llvmpipe dà il nuovo a 1,8 volte il vecchio: prima di tarare l'alto si misura su una scheda vera (contatore F3).

## 4. L'idea che nessuno si aspetta: nell'acqua succede prima

Sei sul bordo. La vasca è nera, la luce rosa ti arriva sotto. Guardi giù e nell'acqua, capovolta, proprio sotto di te, **lei sta già uscendo**: le dita, la testa che sale, l'occhio che si apre. Alzi gli occhi. Sopra l'acqua non c'è nessuno. Riabbassi lo sguardo: ti sta guardando. Poi l'acqua si ferma, lo specchio diventa perfetto, e per mezzo secondo la vedi tutta. Poi la realtà la raggiunge.

- **È una legge, non un evento.** L'acqua corre 3,5 secondi avanti. Chi guarda solo avanti ha l'avviso di sempre; chi guarda l'acqua sa anche da che lato e con quale mossa. Il gioco ti insegna a fissare la cosa di cui hai più paura.
- **Ci sei anche tu.** In quei tre secondi lo specchio mostra anche una sagoma arancione sul bordo, senza volto: l'unico modo, in tutto il gioco, di vederti. Con lei davanti.
- **L'ultima volta** non sono tre secondi. Prima del portello c'è un'ultima acqua ferma. Guardi giù: i sei bambini sono seduti in cerchio, e il settimo posto non è vuoto. C'è la sagoma arancione, seduta. Tu sei in piedi. Hai imparato che nell'acqua succede prima.
- **Come (P, `foglio_r2p3.jpg`: nello specchio una sagoma nera a braccia aperte con l'occhio acceso, sopra nessuno. Fa paura già con un manichino di capsule).** `WaterPlanarReflection` c'è già. Una copia di lei da 20.000 triangoli sul livello 11 (`1 << 10`, libero), che vede solo la camera riflessa (`cull_mask` = quel livello, `transparent_bg`, 960×540; quella del giocatore lo esclude), con una luce rosa sua (`light_cull_mask` uguale). Fa a 0,0 quello che lei farà a 3,5: `esce` e poi `incombe`, le clip che ci sono già. `water_surface` la mette sopra l'SSR con l'alfa, `mix(riflesso, lei.rgb*avanti_forza, lei.a)`, e dove c'è la sagoma spegne al 70% la luce che viene da sotto: senza, si vedono solo l'occhio e la campana. Sotto gli anelli arriva a pezzi, nel fiato si ricompone da sola: la 3.1 è il suo fuoco. A quell'angolo l'acqua riflette il 3%: `avanti_forza` 9. A 3,5 la corona rompe lo specchio e la copia si spegne lì dentro: da quel momento il riflesso è quello vero. La sagoma arancione è il corpo-ombra di `mani`, in piedi e, l'ultima volta, seduto.
- **Dove.** Solo acqua scura e ferma, lei intera, tu entro 4 m: sala al buio, tunnel e SB1 nella prima build, poi rapide e show. Mai nelle pozze opache. La prima volta il regista fa in modo che tu stia guardando giù.
- **Costo** 0,4 ms per 3,5 secondi; al basso 480×270. **Rischio 3:** se è debole nessuno la vede, se è forte sembra un errore; si tara su un foglio solo. **Prova** `prova_riflesso.tscn`: prima, arriva, fiato, esce; test: durante l'avviso nessun pixel suo fuori dallo specchio. **Tocca** i riflessi che «dicono la verità»: la dicono in anticipo. **Indietro** `avanti = false`.

## 5. Asset nuovi

| Cosa | Da dove |
|---|---|
| `onde_3d.png` 2,1 MB; pizzo di schiuma 1024²; rumore per i fili | numpy, `genera_onde.py` (pronto) |
| Coriandoli, stelle filanti, braccialetti, palloncini sgonfi: un atlante 512² | procedurale, Kenney CC0 |
| Copia di lei da 20.000 triangoli; lenzuolo; ventaglio; sipario; canale fitto | Blender dai modelli approvati (`jilly_corpo`), `SurfaceTool` |
| Suoni: anello che si chiude (una goccia al contrario), lenzuolo che si strappa, cresta sulla spiaggia, sciabordio a tempo con la nave, corda d'acqua su piastrella, gomma, tela, ferro, filo rosa che entra in acqua | sintesi del gioco, Kenney CC0 |

Nessun credito Meshy.

## 6. Cosa serve dagli altri

- **luce:** due lampade riflesse per ogni specchio da cui lei esce; lampade da fondale; `LuceDiLei` è la luce che registro. Segnale quando le luci cambiano. **atmosfera:** `Nave` come orologio unico anche di `water_time`; le sei righe della pendenza. **apertura:** il velo d'acqua sulla guancia usa `acqua_ottica`.
- **materiali:** un solo file `ricevi_acqua` in tutti gli shader dei muri: vene, bagnato, rivoli. **zone:** acqua ferma entro 1,8 m dalla strada dove lei esce; un `WaterFloater` a ogni cosa che galleggia.
- **jilly_corpo:** osso della testa stabile, copia leggera con le stesse clip. **jilly_mente:** `Lei.segno(specchio, stato)` e il punto d'uscita deciso a inizio avviso, mai cambiato. **regista:** primo e ultimo riflesso, «arriva prima». **racconto:** il cerchio col settimo posto.
- **meccaniche:** pigmento `lei` e litri per colpo; quanto sente quando il filo torna a casa. **mani:** corpo-ombra anche in piedi sul bordo e seduto; onde delle dita con `add_impulse`. **post_camera:** `Lente` dopo il mio sott'acqua, gocce da `bagnato`. **menu:** `distanza_vetro`.
- **audio:** silenzio vero nel fiato; un suono per stato; filtro sott'acqua. **bambini_squalo, risalita:** posizioni in `corpi[4]`. **torre, show, infermeria:** passano ai materiali nuovi quando sono nel ramo, non prima.
- **interfaccia:** niente testo che spieghi la regola. **tecnica:** i nuovi shader in `RiscaldamentoShader`, i conteggi nella CI, una misura su scheda vera.

## 7. Trappole

1. **Spiegarla.** «Quando vedi una lampada intera, spostati» sta in questo file e da nessun'altra parte nel gioco.
2. **Un'eccezione sola** (acqua ferma senza di lei, uscita senza fiato) e la lingua è morta. Le pozzanghere calme tremano sempre: 2 mm bastano. L'unica acqua ferma senza di lei è l'ultima, prima del portello.
3. **Rosa che diventa grigio:** mai alzare la forza, si alza la saturazione. **Contare sul `glow`:** è spento, e resta spento.
4. **Sommare.** La sala è al limite della memoria: ogni shader nuovo ne spegne uno, ogni volume toglie delle decal, ogni `SubViewport` vive solo nei 3,5 secondi.
5. **Le tabelle piene.** Bagliori e masse oggi sono «i primi registrati»: devono diventare «i più vicini», con lei sempre dentro. `add_impulse` è muto dove `simulate_ripples = false` (pozze): lì anelli analitici. `set_flow` 1 è dell'aspirazione. La riflessa prende il primo `WorldEnvironment` che trova: va passato quello della zona.
6. **Scrivere i globali da un thread,** o shader fuori dal riscaldamento: scatti al primo sguardo nell'acqua.
7. **Enigmi di livello.** L'acqua pende, sbatte, si ritira: non apre e non chiude mai una strada.
8. **Mal di mare e buio.** Nessuna onda muove la camera; nessun effetto vale se gli scatti restano sotto le soglie di `luce`.

**Ordine di lavoro.** (1) `onde_3d`, `acqua_ottica`, globali, 3.1 e 3.6 in una vasca: anteprima al coordinatore. (2) 3.2 e 3.3. (3) 3.4 su canale e fiume. (4) 3.5, sezione 4. (5) 3.8 e 3.7 con `meccaniche`. (6) 3.9, 3.10.
**Controlli a occhio, sempre gli stessi sei:** vasca d'arrivo accesa e al buio, piscina dalla spiaggia, canale del tunnel a 1,6 m, pozza con lei sotto, oblò, soffitto sopra l'acqua. Ognuno in calma, lei c'è, fiato; alto e basso; e una volta in bianco e nero.
