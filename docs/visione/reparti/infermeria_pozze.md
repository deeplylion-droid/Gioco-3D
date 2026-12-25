# «LA VISITA»: infermeria, stanza delle pozze, morte col suo viso

Reparto `infermeria_pozze`, 24 dicembre. I percorsi sono relativi a `godot/`. Taglie: S = un file, nessun asset; M = uno script o una clip nuova; L = più clip o modelli, con regia. I costi GPU sono **tetti da rispettare**, non misure: qui non c'è una scheda video.

## 1. Diagnosi

1. **L'infermeria è una stanza vuota con gli arredi lungo i muri.** In `scatti/fasce/risalita_03.jpg` (g005_e, g005_s) il centro è graniglia nuda, con un trenino al buio. Voltandosi, g005_n è un pannello verde piatto a tutto schermo e g005_o sono piastrelle e basta. L'autore l'ha già detto il 24 ottobre: «sembra low quality».
2. **La scala è sbagliata.** La graniglia ha modulo 1,4 m (`infermeria_gioco.gd:105`, scala 0,7), con scaglie grandi come una mano; gli adesivi sono figurine piatte da 45-70 cm (riga 915). In una nave allagata niente porta un segno d'acqua.
3. **Il pezzo migliore è spento.** Il negatoscopio è un rettangolo bianco che mostra una lastra sola. Nove cassetti su dieci sono vuoti.
4. **Non succede niente.** Dal pulsante alla keycard non c'è un suono, uno sguardo, un cambiamento: per l'audio è «una pausa asciutta, senza canto» (`addons/audio/audio.gd:2064`). La pausa va bene, ma questa è vuota.
5. **Si può uscire senza keycard.** La porta nord si apre col pulsante (riga 987), la serranda chiede la tessera dopo le pozze e la scala: è un ritorno sui propri passi.
6. **Le pozze sembrano pannelli laccati.** La stanza non è in nessuno dei 24 riquadri della risalita: il giro si ferma prima. Negli scatti vecchi (`docs/collaudo/stanza_pozze/ricontrollo_0319/fogli/giro.jpg`) è una scatola grigia col soffitto nero e quattro neon uguali. L'acqua non ha increspature (`enigma_pozze.gd:188`) e non manda luce su niente.
7. **Lei è un pistone.** Finché non togli un colore «non succede niente» (`lei_pozze.gd:9`); poi esce ogni 15-20 s, dalla pozza più vicina, sempre con lo stesso gesto. Ci si salva con due passi, senza capire perché.
8. **La morte mostra un gomito.** `docs/proposte/pozze_morte_b/2_senza_effetti_070.jpg`: il braccio è un tubo blu tagliato. A 0,95 s c'è un triangolo nero su liquido arancione, poi il glitch, con «Tieni premuto Spazio» già dal primo fotogramma. Il viso lì non ci sta: testa e capelli sono larghi circa 1 m, la pozza è 1 × 1 × 0,7 m. In `death_sequence.gd` le righe 163-164 non si eseguono mai e la 151 moltiplica per 0,0.

## 2. La visione

> Su questa nave nessuno ti vuole male. Ti vogliono visitare.
> In una stanza asciutta per miracolo, dei peluche aspettano il dottore. Avevano due occhi. **Due occhi sono un difetto**: adesso ne hanno uno, grande, in mezzo al muso, e due cerotti dove stavano gli altri. L'ultima sedia è vuota, ed è della tua misura.
> Di là, venticinque pozze fanno luce da sotto come una vetrata. Per uscire devi spegnerle tu, e quelle giuste sono il turchese dei bambini, il viola e l'arancione con cui i bambini disegnano te. Quando hai risolto, resta acceso il suo rosa.
> E se ti prende non ti sbrana subito. Ti gira il viso con un dito, ti copre un occhio, e guarda come staresti.

**La curva** (prima volta, stima 8-11 minuti contro i 5-9 di oggi): disagio (i peluche), attesa (lei passa sotto e va avanti), un colpo solo e senza urlo (la sedia vuota), meraviglia (la vetrata), gioco (specchio e pianola), terrore da fermi (la mano che tasta), tenerezza sbagliata (la mano tesa).
**Quattro cartoline**: i peluche in controluce davanti alle lastre; la vetrata dall'ingresso delle pozze; la stessa vetrata vista da sotto, nel mare; la mano aperta accanto alla porta.
**Contesto il pilastro 3 in un punto**: nelle pozze il caso decide dove e quando, mai la regola. La mano deve essere sempre leggibile.

## 3. Interventi

Prima ondata: 1, 2, 3, 5, 6, 7, 9, 11, 12. Seconda: 4, 8, 10 e l'idea della sezione 4. **Soluzioni invariate**: 4-1-7; via turchese, viola e arancione; stesso cartello, stessa griglia.

### 1. La morte: «La visita» (L)

| s | Cosa vedi | Cosa senti |
|---|---|---|
| 0,0-0,4 | La mano si chiude sullo stivale; cadi, il grigliato a 25 cm dagli occhi | Un colpo, il tuo fiato che esce |
| 0,4-1,2 | Tre strappi. Non vedi lei: guardi indietro, il muro e la porta più vicina che si allontanano, e il tuo guanto che gratta il metallo | Metallo graffiato |
| 1,2-1,4 | Il colore della pozza sale sulla lente e copre tutto (qui si cambia set) | Il mondo si chiude a 400 Hz |
| 1,4-2,7 | Affondi di schiena. La pozza da cui sei caduto rimpicciolisce; intorno le altre, una vetrata accesa, coi buchi neri dei colori che hai spento **tu**. Sotto il pavimento non c'è una stanza: c'è il mare | Bolle, il tuo cuore, poi la sigla nell'orecchio |
| 2,7-3,4 | Un dito grosso come il tuo polso ti prende il mento e ti gira la faccia, piano, come si fa coi bambini | La nota sbagliata |
| 3,4-4,7 | Lei, a 1,05 m. L'iride va da un tuo occhio all'altro, due volte. Una chiusura di palpebra. La testa si inclina di 12 gradi | L'ultima nota cala e muore in 0,8 s |
| 4,7-5,5 | Il pollice ti copre l'occhio sinistro: mezzo schermo nero. Con l'altro la vedi inclinarsi dall'altra parte. Così le piaci | Niente |
| 5,5-6,0 | La pupilla si allarga; la pelle sotto l'occhio cede dall'angolo, un centimetro alla volta | Stoffa bagnata che si strappa |
| 6,0-6,3 | Tutto insieme: fauce, vene, gola rosa a 55 cm, poi nero | L'urlo pieno, 0,3 s; nel nero, bolle |

- **Come.** Nuova causa `&"medusa_sotto"` da `AcquaDiLei._prendi()` nel modo MANO: `DeathSequence` la dà a `MorteVisita` (nuovo `scripts/ui/morte_visita.gd`) al posto di `JumpscareGlitch`; `Audio._su_morte` suona una traccia sola, `lei_visita`, coi tempi della tabella (come `cassaforte_apre`). Il set `SottoLePozze` sta 40 m più in basso, nascosto, **figlio di AcquaDiLei** (`_lei` è statica: deve essere liberata con lui): il soffitto 5,4 × 5,4 m legge lo stesso `pozze[25]` dell'intervento 3, più 25 fasci additivi (un MultiMesh), neve marina e, in sagoma, le cose che ha raccolto (sandaletti, una seggiolina, il trenino).
- **Camera.** `environment` propria, `far` 25 m, `fov` fisso a 62 (meta `grafica_fov_fisso`, c'è già), primo piano sfocato per il pollice. Nessun tremito: l'autore l'ha bocciato per lo squalo. Il mouse muove ancora lo sguardo di 6 gradi. Si inquadra dal mento in su: il busto resta sagoma nera dietro i capelli (regola del GDD).
- **Lei.** Una clip nuova, `inseguimento/sotto_visita`, in `tools/blender/medusa_inseguimento.py`. Il resto esiste: `pupilla`, `venatura`, `chiudi_occhio(0.12)`, `fauce_apre` (rallentata nei primi 0,5 s), `MorbidezzaLei`.
- **Dalla seconda morte** resta la durata di 1,1 s, ma con queste immagini: presa, viso già a 55 cm, nero. L'invito a saltare compare solo se premi un tasto.
- **Costo**: meno della stanza, che con `far` 25 m non si disegna; tetto 15 MB. **Rischio**: pelle e mani viste a 10 cm (le mani hanno solo il colore dei vertici): serve jilly_corpo, intanto regge la sfocatura.
- **Prova.** `tests/collaudo/scatti_pozze_lei.gd`, modo `morte`, otto scatti (0,3 0,9 1,9 2,6 3,2 4,2 5,2 6,1). In automatico: a 4,2 s iride entro il 15 % dal centro e alta il 24-32 % dello schermo; a 5,2 s metà sinistra almeno 6 volte più buia; alla fine camera com'era; `test_morte_breve` verde.
- **Tocca** il piano B del 15 novembre (viso mai visto) e il glitch con urlo del 17 ottobre. Ritorno: `AcquaDiLei.scena_visita = false`.

### 2. Infermeria: «La sala d'attesa» (L)

- **Scena.** Entri e il primo passo suona su una grata. Nel rosso, ad altezza di bambino, cinque iridi opache in fila, voltate verso uno schermo spento. Colpisci il pulsante, lo schermo si accende e diventano sagome: peluche seduti composti su seggioline. Ognuno ha due cerotti dove stavano gli occhi e, al centro del muso, una goccia della gelatina di lei con dentro una pupilla. Sulla poltrona del medico, girata verso di loro, la bambola di Jilly da negozio di souvenir, col fonendoscopio al collo. La settima sedia è vuota, alta come una da adulto, con un braccialetto di carta: l'omino arancione. Accanto, su un vassoio, due cerotti già aperti e una goccia più grande delle altre.
- **Il dettaglio.** Uno non ha cerotti: l'agnello in seconda fila ha ancora i bottoni d'ottone. Cinque peluche, lui e tu: sono i sei bambini più uno, lo stesso settimo posto vuoto della festa sul fiume e dei camerini. L'orsetto, coi suoi due cerotti, sta sul lettino dietro la tenda: è già ricoverato. Se butti giù un peluche col getto, alla prossima occhiata è di nuovo seduto, con un cerotto in più.
- **Il colpo.** Prendi la keycard: buio per 0,7 s. In seconda fila l'agnello **brilla**, a chiazze rosa, la testa girata verso di te. Torna la luce: la sua sedia dondola vuota e gli altri cinque musi ti guardano. Zampette di corsa, verso le pozze: è lui che poi riempie di nuovo il colore. Nessun urlo.
- **Come.** `scripts/risalita/sala_attesa.gd`, chiamato in `InfermeriaGioco._costruisci()` dopo `_bambini()` con la sua `_pausa()`. Due file a z −0,35 (tre sedie) e +0,25 (quattro), x da −1,65 a 0,15: restano liberi 1,3 m a est e 1 m a ovest. L'orsetto resta sul lettino (evento 33 del regista). Occhio: semisfera da 4 cm con `occhio_gelatina.gdshader` (pupilla spostata col vettore di vista, `segue` da 0 a 1, emissione al più 0,4: le lucine sugli oggetti l'autore le ha bocciate il 23 ottobre). L'agnello è `bambino_agnello.tscn` con la clip nuova `seduto` e `AgnelloFluorescente` spento finché c'è luce. Se lo bagni o gli stai a 60 cm per 3 s il colpo parte prima: nessuno tocca i bambini. Con «riduci lampi» il buio è una dissolvenza.
- **Luce.** Una `AreaLight3D` 2,6 × 0,44 m (già usata in `addons/grafica/neon.gd:154`) al posto di omni e spot del negatoscopio: controluce sulle file, il resto buio come scelto il 25 ottobre.
- **Costo**: tetto 45 MB e 120 mila triangoli, una luce ad area con ombre al posto di due (tutto si scarica con la risalita, la sala non cresce). **Rischio**: le iridi lette come codice; una per muso, con la pupilla, mai gruppi di 4, 1 o 7.
- **Prova.** `tests/scatti_infermeria_gioco.gd` dalla porta sud nei tre stati; `test_infermeria_gioco`; `controllo_posizionamento.gd` in tutti gli stati. **Tocca** «l'agnellino non si vede mentre ostacola» (qui si nasconde). Ritorno: `SalaAttesa.attiva = false`.

### 3. Pozze: «La vetrata» (M)

- **Scena.** La porta si apre e il soffitto è vivo: venticinque quadrati di colore che tremano, proiettati dall'acqua. Togli il turchese: cinque quadrati se ne vanno col gorgo in 3,5 s, e due neon muoiono con loro. **Ogni passo giusto verso l'uscita toglie luce.** Alla fine restano cinque pozze rosa, cinque bianche e i buchi. Quando lei nuota sotto una pozza, il quadrato sul soffitto diventa rosa e si gonfia: il soffitto è la mappa di dove sta. Con la schiena al muro non puoi guardare giù. Guardi su.
- **Come.** `pozze_luce.gdshader`, additivo, come `material_overlay` su soffitto, muri e grigliato, con `vec4 pozze[25]` (colore per riempimento, rosa dove c'è lei) scritto da `EnigmaPozze`. Sul soffitto è una proiezione tremolante, sui muri la somma delle 25 col coseno. Provato oggi coi numeri: sommando anche sul soffitto i colori si mescolano in un malva uniforme; proiettando i 25 quadrati si riconoscono (`/tmp/claude-0/s/039842774802/scratchpad/infermeria_pozze_luce2.png`). Tolti i tre colori giusti la luce delle pozze scende a 78, 73 e 58 %.
- **L'acqua.** `scatter_ambient` da 0,32 a circa 1,1 (il parametro c'è). Quando lei passa la pozza si gonfia di 3 cm senza shader nuovi: `WaterBody.set_flow(1, centro, 3.0, k, 0.0, -0.03, 0.0, 0.0)` (lo slot 1 è dell'aspirazione: non sulla pozza che si sta aspirando). I 25 peli si inclinano insieme col rollio (`get_surface().rotation`, al più 2,5 gradi = 2 cm; il bordo è a 5).
- **Le luci.** Le plafoniere diventano `Neon` (c'è già): due muoiono al primo colore, una al secondo, una al terzo, e tornano se sbagli. Due OmniLight invece di quattro: una sta vicino al giocatore col colore calcolato in quel punto, e tinge lancia, guanto e la mano di lei. `FogVolume` a 25 colonne dal preset medio in su.
- **Costo**: tetto 0,6 ms a 1080p, memoria quasi zero, due luci in meno. **Rischio**: i colori devono restare quelli del cartello.
- **Prova.** `tests/collaudo/colori_cartello_pozze.gd` nei quattro stati, scarto di tinta al più 12 gradi; scatto dall'ingresso nei quattro stati; la stanza entra nel giro degli scatti. **Tocca** «ben illuminata» (31 ottobre) e «non cambia niente di quello che vedi» (15 novembre). Ritorno: `vetrata = false`.

### 4. Pozze: «Mosca cieca» (L)

- **Scena.** Nelle pozze lei ha la testa sotto: **non ti vede, ti sente.** La prima volta esce lontano, dalla pozza bianca d'angolo a nord-est, dove qualcuno ha lasciato un paio di sandaletti. La mano tasta, li trova, li mette punta contro punta, dà due colpetti. Non si sono mossi: li lascia. Poi tocca a te. La sigla muore, mezzo secondo di niente, la mano sbatte a 85 cm. Hai la schiena al muro. Tasta a sinistra. Tasta a destra. Un tentacolo ti passa sugli stivali. Se per 3,2 s non fai un passo, torna giù. Se lo fai, ti ha trovato. Sul muro ovest, accanto a quello del pavimento bagnato che c'è già, il cartello di ogni piscina: vietato correre.
- **Come.** È la fase CERCA del modo MANO (`cerca_a_tentoni := true`): 3,2 s con la clip `pozza_tasta`. Il rumore è quello di `SensoDiLei` di meccaniche, non un secondo contatore: qui conta solo l'udito, e il grigliato vale il triplo (accovacciato in moto 0,15, camminando 0,45). `_prendi()` scatta se entro `portata_mano` (1,2 m, com'è) il richiamo passa 0,12. Sotto 0,55 m ti tocca comunque; girare lo sguardo non conta. Se `SensoDiLei` non c'è ancora basta la velocità: `v` sopra 0,35 m/s per 0,1 s.
- **La puoi chiamare.** Passi, aspirazione e getto accorciano la pausa (mai sotto 8 s) e scelgono la pozza: non la più vicina a te, la più vicina all'**ultimo rumore**. Un getto sul muro opposto, e lei va là.
- Restano le tre salvezze di oggi (allontanarsi, getto sulla mano, svuotare quel colore) e l'avviso di 3,5 s. Se il bianco è già stato tolto, la prima uscita è quella di oggi.
- **Costo**: due clip (`pozza_sandali` 5 s, `pozza_tasta` 3,2 s), logica, test; GPU niente. **Rischio**: troppo facile stando fermi; ma aspirare fa rumore, e senza aspirare non si esce.
- **Prova.** `test_pozze_mosca_cieca.gd`: fermo a 0,85 m, 0 prese su 20; un passo, presa; getto lontano, la luce va alla pozza più vicina al colpo; `test_pozze_lei` e `test_pozze_lei_strada` verdi. **Tocca** la regola della presa del 15 novembre. Ritorno: l'interruttore.

### 5. Infermeria: «Passa sotto la grata» (M)

- **Scena.** Appoggi la lastra, i puntini si accendono, il resto cala a un terzo. Dalla grata nel pavimento sale una luce rosa e le sbarre si stampano sul soffitto: ombre larghe un palmo che scorrono per tutta la stanza, dalla porta da cui sei entrato a quella da cui uscirai. A metà si fermano. Dietro le sbarre c'è un occhio che riempie quasi la grata, e ti guarda per 2 s. Poi la nenia riprende e va di là. Adesso sai dove ti aspetta.
- **Come.** Grata 60 × 60 cm in (0,9; 0; 1,35), quella su cui cammini entrando, con un pozzetto di 90 cm. Una OmniLight con ombre 40 cm sotto: sbarre da 2 cm, ombre da 17; muovendo la luce di 30 cm le ombre corrono per 2,2 m. L'occhio è la sola mesh `Medusa_Occhio` col suo shader, nel gruppo `LEI_IN_SCENA`. Parte da `Negatoscopio.radiografia_appoggiata`, una volta, 6 s.
- **Costo**: una luce con ombre per 6 s. **Rischio**: il pozzetto contro la vasca dell'oblò del personale, che entra sotto il muro sud: verificare con `tests/collaudo/sonda_spazi.gd`.
- **Prova.** Scatti al soffitto a 1, 3 e 5 s, la striscia più chiara si sposta di almeno 2 m. **Tocca** «infermeria senza canto» per una frase; resta sicura, la grata la ferma. Ritorno: `passa_sotto = false`.

### 6. Infermeria: «Le lastre che non dovrebbero esistere» (M)

- **Scena.** Lo schermo è lungo 2,6 m. Un orsetto ai raggi X: ovatta e fischietto, fa sorridere. Lo stesso orsetto, stessa posa: nell'ovatta è cresciuta una spina dorsale, e nel cranio c'è un buco solo, al centro. Due mollette vuote: lì va la tua, l'agnello. Una mano piccola, con la pelle fra le dita e un braccialetto di perline. Un torace: al posto del cuore una medusa che pulsa, piano. L'ultimo posto è vuoto. **Dopo la keycard non lo è più**: una mano destra col guanto, chiusa su una lancia. Gocciola ancora. È la tua.
- **Come.** Si fanno coi modelli del gioco, non con immagini: `tools/blender/radiografie.py`, camera ortografica, grigio dallo spessore attraversato. La lastra dell'orsetto ha la sagoma dell'orsetto che sta sul lettino, la mano viene da `guanto_destro.glb`. Torace in 16 fotogrammi. `Negatoscopio` prende `lastre_fisse` e `lastra.gdshader`. Per far posto, il pulsante va a x 2,55 e la giraffa accanto alla bilancia, con sei file di tacche a pastello: cinque si fermano, una continua sul muro fino a 2,60 m.
- **Costo**: 12 MB. **Rischio**: confondere l'enigma. Nessun puntino rosa sulle altre lastre, e quella giusta è l'unica che si prende.
- **Prova.** Scatto frontale a 0,9 m; `test_infermeria_gioco` trova ancora 4, 1, 7. **Tocca** il negatoscopio da 84 cm: logica e accensione uguali. Ritorno: `lastre_fisse` vuoto.

### 7. Pozze: «La pianola» (M)

- **Scena.** Prima che tocchi niente c'è una luce rosa sotto le pozze, esattamente di fronte a te. Un passo a destra, un passo a destra. Ti fermi, si ferma: gioca allo specchio. Tolto il primo colore si mette a nuotare, e ogni pozza che sfiora **suona**: cinque colori, cinque note di vetro. È la sigla. La nota sbagliata ha un perché: le manca il Si, con cinque pozze non ce l'ha. Ogni colore che togli è una nota in meno, al suo posto un tonfo vuoto. Risolto, ne restano due, Mi bemolle e Do: la cantilena del cucù.
- **Come.** In `LeiPozze` la fase `SPECCHIO` al posto di `DORME` (pozza opposta, 0,4 s di ritardo) e `_giro_sigla()` al posto di `_giro_a_caso()` (riga 512). Verificato oggi con un programma: sulla griglia approvata, con rosa = Do e bianco latte = Mi bemolle, le prime 12 note di `FRASE_A_1_6` nel minore si suonano sempre passando fra pozze vicine (anche in diagonale), con almeno 470 strade diverse. Mai due volte uguale.
- Le note escono da dove sta lei, quindi si sente da che parte è. Il canto resta sopra; nel mezzo secondo di silenzio tace tutto.
- **Costo**: sei suoni; GPU niente. **Rischio**: diventa carino. Volume basso, code lunghe, niente note mentre è fuori.
- **Prova.** Un test confronta i colori attraversati con la melodia e conta le note in `Audio.conteggio`. **Tocca** «finché non togli un colore non succede niente». Ritorno: `specchio` e `pianola` a false.

### 8. Pozze: «Applaude se sbagli, ti tende la mano se vinci» (M)

- **Se sbagli.** Il lampeggiante gira, l'acqua torna, e dalla pozza al centro, che la griglia fa **rosa**, escono due mani che battono tre volte, lente, bagnate. È l'unico momento in cui canta giusto: è contenta, resti.
- **Se vinci.** I neon sono morti, la porta stagna si apre. La pozza accanto alla porta, rosa anche lei, fa cu-cù. Esce una mano, si gira col palmo in su e resta lì, a 85 cm dalla tua strada, con un cerotto nel palmo. Se cammini si chiude piano sul niente. Se corri sbatte sullo stipite: non ti prende, ma ti ha sentito. E se vuoi luce per la scala buia, l'acqua rosa da aspirare è quella: con la mano dentro.
- **Come.** Clip `pozza_applaude` (3,5 s; va staccato anche `avambraccio.L`, come il destro) e `pozza_offre` (attesa, chiude, scatto). L'applauso parte da `ripristinato`, a 2,8 m dalla passerella. `_su_risolto()` chiama il motore sul punto d'uscita di `Pozza_1_0` con `letale = false`. A enigma risolto il rosa torna aspirabile e dà l'acqua viva di meccaniche (pigmento `lei`). L'applauso non ferma il giocatore: può già riprovare.
- **Costo**: due clip; GPU niente. **Rischio**: intralciare l'uscita; la mano resta sul bordo e lascia 0,9 m.
- **Prova.** Scatti dalla passerella sud e dalla porta; `test_pozze_strada` esce camminando e correndo. **Tocca** «risolto, lei se ne va» (15 novembre). Ritorno: due interruttori.

### 9. Infermeria: «La cassaforte risponde» (S)

- **Scena.** Clic. Da sotto il pavimento, mezzo secondo dopo: toc. Clic, toc. Dodici scatti, ogni risposta un po' più vicina alla grata. Quando ne manca uno solo ti fermi a ricontare i puntini. **Toc.** Ha battuto lei per prima.
- **Come.** Segnale `girata(i, cifra)` in `CassaforteRotelle.gira()` (riga 236), risposta `lei_nocca` dal pozzetto dopo 0,45-0,65 s. `mancano` = somma di `(codice − cifra + 10) % 10`: a 1, dopo 1,4 s senza tasti, batte da sola una volta.
- **Costo**: un suono. **Rischio**: nessuno sulla soluzione, per chi è fermo è un aiuto. **Prova**: 4-1-7 col test, 11 risposte e una anticipata in `Audio.conteggio`. Non tocca scelte. Ritorno: `risponde = false`.

### 10. Infermeria: «Il fonendoscopio» (M)

- **Scena.** Prendi il fonendoscopio dal collo della bambola. L'orsetto sul lettino: stoffa e mare lontano. Il coniglio: niente. Il muro nord: la sigla. L'agnello: **un cuore**, lento. Se resti tre secondi accelera. Ha capito che lo sai.
- **Come.** Nove punti `Interactable` (i sette pazienti, il muro nord, la grata). Tenendo E il bus Mondo scende a 350 Hz e −18 dB in 0,25 s e resta il suono del punto; il joypad batte col cuore (`Vibrazione`). Facoltativo, non serve all'enigma.
- **Costo**: cinque suoni, un gesto della mano sinistra. **Rischio**: rompere il buio col testo; solo il disegnino dell'orecchio nel mirino. **Prova**: test sul bus e sul suono di ogni punto. Non tocca scelte. Ritorno: `ascolto = false`.

### 11. Infermeria: «La riga di marea» (M)

- **Scena.** A 1,12 m da terra corre una riga di sale, su tutto: muri, sedie, schedari, letto. È ancora bagnata. Sotto, ogni cosa è scura, con qualche cirripede; sopra, polvere. Questa stanza si è riempita d'acqua, poche ore fa. È sicura solo perché adesso è asciutta.
- **Come.** Un solo `marea_overlay.gdshader` per quota nel mondo, `material_overlay` su muri e su tutti i modelli: scurisce e lucida sotto, sale in rilievo sulla riga, tre righe vecchie a 0,82, 0,55 e 0,30. Una trentina di arredi diversi diventa la stessa stanza. Graniglia a scala 2,0; adesivi più piccoli di un terzo, coi bordi sollevati e tagliati dalla riga; giostrina sul lettino che oscilla col rollio; tavola della vista a disegni, l'ultima riga un occhio a pastello. La nebbia viola è dell'autore e resta: `aria` 0,35, `alone` 0,6 (parametri che ha già).
- **Costo**: tetto 0,3 ms. **Rischio**: troppo sporco, e perde la dolcezza: sopra la riga i pastelli restano puliti. **Prova**: stessi quattro punti di g005, prima e dopo. **Tocca** aspetto B e misura degli adesivi (19 ottobre). Ritorno: overlay nullo.

### 12. «La porta in due tempi» (S)

- **Scena.** Il pulsante sblocca la porta nord, che si apre di un palmo e si ferma sulla catenella: una lama di luce colorata trema sulla graniglia, si sente l'acqua. Si spalanca quando prendi la keycard.
- **Come.** `_apri_porta_nord()` a 14 gradi (21 cm) dal pulsante, a 180 da `keycard.interacted`; nei salvataggi, aperta se hai la keycard o sei già alle pozze.
- **Costo**: test da aggiornare (`test_infermeria_gioco` punti 2, 6, 7, 8; `test_strada`). **Rischio**: nessuno resta chiuso, la keycard è nella stanza. **Tocca** la richiesta del 25 ottobre (si apre col pulsantone): ora comincia lì. Ritorno: `due_tempi = false`.

## 4. L'idea che nessuno si aspetta: «Non muori, ti ricovera»

Se ti prende nelle pozze non riparti dalla porta. **Ti svegli sul lettino dell'infermeria, con la coperta tirata fino al mento.** La stanza è allagata fin quasi al materasso e si sta svuotando: le porte sono chiuse, l'acqua rosa gira intorno alla grata e se ne va, portandosi via la luce. Ha riempito la stanza per riportarti qui: ecco la riga di sale. La tenda è chiusa; sulla tela, in controluce, la sagoma dell'agnello ti guarda, inclina la testa, trotta via. Sul guanto hai un cerotto. Scosti la tenda: **sulla settima sedia, la tua, adesso c'è l'orsetto. Lui è guarito. Il malato sei tu.**
La seconda volta c'è un cerotto in più, e le seggioline stanno in cerchio intorno al letto. La terza ti svegli con mezzo schermo coperto di garza: il cerotto è sull'occhio sinistro, lo strappi con E. Dalla quarta basta: si riparte dall'ingresso delle pozze, come oggi. Nessuno spiega niente. Ma adesso sai cosa facevano ai peluche.

- **Una cosa sola col regista.** È la scena madre di «Ti rimette a posto»: stessa conta (`GameState.morti_totali`), stessi cerotti sul guanto, stessa squadra. Altrove ti rimette dov'eri; qui il posto è un letto vero, e si vede da dove vengono i cerotti.
- **Come.** Il checkpoint resta il 14; `stato_lei.gd` tiene `ricoveri`. Su `player_respawned`, appena `costruita` è vero, l'infermeria (si carica insieme alle pozze) porta il giocatore al letto e guida la camera come `RisveglioSqualo`; con la ripartenza sul posto di meccaniche non serve ricaricare niente. L'acqua è un `WaterTank` 6,4 × 6,4 m, di solito spento e tolto da `WaterManager` come le pozze: da 0,62 m a 0 in 5 s, col gorgo sulla grata; poi la porta nord si riapre da sola. Prima volta 6 s, comandi dopo 2,5; poi 1,5 s. Dal letto alla porta sono 6,2 m.
- **Taglia** L; GPU una vasca per 5 s. **Rischio**: annoiare chi muore spesso (tre volte e basta, si salta con un tasto). È un passo indietro di 6 m, in una stanza cambiata: lo dichiaro, è l'unico. **Prova**: quattro prese di fila, tre stati e poi il 14; scatti a 0,5, 2 e 4 s. **Tocca** la ripartenza dal checkpoint d'ingresso. Ritorno: `ricovero = false`.

## 5. Asset nuovi

- **Meshy**: coniglio, papera, polpo, elefantino e foca di peluche; bambola di Jilly da souvenir (30 cm); seggiolina e sedia grande; vassoio con barattolo di occhi di plastica; giostrina; sandaletti.
- **Già pronti e non usati**: `paravento_B`, `guanti_N`, `bombola_A` (in `assets/infermeria/`), `cubi_N` (solo in `assets_src/infermeria/meshy/`); `Neon`, `FarettoSoffitto`, `AgnelloFluorescente`.
- **Blender**: `radiografie.py` (cinque lastre); grata e pozzetto; set `SottoLePozze`; clip `sotto_visita`, `pozza_tasta`, `pozza_sandali`, `pozza_applaude`, `pozza_offre`; `seduto` per l'agnello.
- **Shader**: `pozze_luce`, `sotto_griglia`, `occhio_gelatina`, `lastra`, `marea_overlay`, nebbia a 25 colonne. Tutti in `materiali_campione.tres` e `risorse_stanze.json`, se no il gioco si ferma quando compaiono.
- **Suoni** (sintesi nostra, `assets_src/audio/`): `lei_visita` 6,3 s; cinque note di vetro e un tonfo vuoto; `lei_nocca`; applauso bagnato; mano che tasta il metallo; cuore dell'agnello, stoffa, mare nel fonendoscopio; stanza che si svuota.
- **Disegni**: vietato correre, tavola della vista, tacche della giraffa, omino sul braccialetto.

## 6. Cosa mi serve dagli altri

- **regista**: `vista.gd` comune per tutto quello che cambia alle spalle (peluche, sedie). Due avvisi: il suo evento 36 sulle pozze non farebbe niente, `add_impulse` è muto perché `simulate_ripples` è spento (usare `set_flow` o gli anelli di acqua) e cadrebbe sullo specchio; l'applauso torna nel fiume e allo show, il mio solo allo sbaglio. **meccaniche**: `SensoDiLei` prima di «Mosca cieca», acqua viva, ripartenza sul posto.
- **jilly_corpo**: dettaglio di pelle, dita e palpebra da reggere a 10 cm. **jilly_mente**: far sua la regola «testa sotto, sente; occhio fuori, vede».
- **bambini_squalo**: agnello seduto, testa che gira, bagliore a comando. **mani**: guanto che gratta il grigliato, cerotti sul guanto, gesto del fonendoscopio.
- **acqua**: anelli analitici sulle 25 pozze (passi, gocce) senza simulazione. **luce**: `AreaLight3D` con ombre e un ripiego per il preset basso. **materiali**: la riga di marea riusabile altrove. **atmosfera**: rollio unico (oggi non c'è) e nebbia viola tarabile anche nel colore.
- **post_camera**: primo piano sfocato, garza su mezzo schermo, camera guidata senza tremito. **audio**: filtro sott'acqua a comando, canto che muore sempre in 0,8-1 s, mai tagliato.
- **racconto**: conferma di «eri già stato qui» (la lastra della tua mano) e dei cerotti nel disegno finale. **interfaccia**: orecchio nel mirino; invito a saltare la morte solo a richiesta.
- **zone**: la scala dopo le pozze buia, così la scelta dell'acqua rosa conta. **menu**, **apertura**: la bambola souvenir e il saluto con la mano sono semi da mostrare presto. **tecnica**: riscaldamento degli shader e stanza delle pozze nel giro degli scatti.

## 7. Trappole

1. **Niente sangue, aghi, ferite, urla di bambini.** Cerotti e gelatina, non cuciture: con ago e bottoni diventa un'altra storia già nota.
2. Niente salti sulla sedia in infermeria: un solo colpo, muto.
3. Nessun gruppo di puntini rosa fuori dalla lastra dell'agnello, nessuna cifra, nessuna lettera sulla tavola della vista.
4. Non rendere trasparente il liquido per far vedere lei: è alta 4,5 m, attraversa il fondo. Il mare sotto esiste solo nella morte.
5. Non inquadrare mai il busto; se una posa lo scopre, si cambia la posa.
6. Non 25 luci vere, non 25 acque in `WaterManager` (ne tiene 12): un array e uno shader.
7. Niente si muove mentre lo guardi, tranne la medusa nella lastra e la sedia che dondola.
8. Non allungare la morte ripetuta: la scena intera è una volta sola.
9. Sulla passerella resta un solo paio di sandaletti, senza collisione, nell'angolo opposto all'ingresso.
10. Le «Forme sui colori» devono restare leggibili quando i neon sono morti: provarle nei quattro stati.
11. Se il tempo stringe: prima 3, 2 e 1. Una vetrata, una sala d'attesa e un viso valgono più di dodici cose a metà.
