# Richieste di suoni

Chi vuole un suono aggiunge **una riga in fondo alla sua tabella** (o me la manda col coordinatore) e va avanti: col nome che trova qui il suono
si suona subito, `Audio.suona(&"nome", nodo_o_posizione)`. I nomi senza numero hanno più varianti che si alternano da sole. Bus, stanza,
muri, distanza li mette l'audio. Prima di chiedere «un po' di ambiente», ascoltate un minuto così com'è: il fondo della nave è a −44 LUFS apposta.

**Come si usa il resto:** `Audio.silenzio(s)` tutto tace in 0,12 s, `rompi_silenzio()` il colpo arriva intero · `quadro(&"ascolto", 1.5)` e
gli altri di `missaggio.json` · `copione(&"pompe", {posti})` i momenti chiave · `viaggia(nome, percorso, m_al_s)` un rumore che corre in un tubo ·
`Spartito.coda(i)`, `settima()` le note: **mai il do prima dello show** (il controllo in CI boccia il file) · `respiro.trattieni(n)` la nave si tira e non schiocca.
**Zone nuove:** una riga in `addons/audio/stanze.json` col pezzo di percorso del pavimento, o la meta `acustica` sul pavimento col nome della riga;
la meta `passo` (`metallo`, `grata`, `moquette`, `legno`, `vetroresina`, `gomma`) dice come suona sotto i piedi; i vetri nel gruppo
`si_vede_attraverso`. Muri, varchi e ossa della nave si trovano da soli.

Stato: tutti quelli qui sotto **ci sono**, di sintesi, passati dall'officina. Se dal vivo uno non va, scrivete «rifare» e perché.

| Chi | Che cosa | Dove | Quanto dura | Urgenza | Nome |
|---|---|---|---|---|---|
| acqua | l'anello che si chiude | dove c'è lei | 0,6 s | prima build | `goccia_contraria` (parte da sola) |
| acqua | il lenzuolo che si strappa (lei esce) | punto d'uscita | 1,6 s | prima build | `lenzuolo_acqua` |
| acqua | sciabordio a 10,7 s | l'acqua più vicina | 2-3 s | prima build | `goccia_sciabordio` (parte da solo col rollio) |
| acqua | corda d'acqua · acqua che cola | getto, tubi | 0,6 s | prima build | `corda_acqua` · `bocciolo` |
| acqua, atmosfera | lama che arriva e si ritira | corridoio | 4,6 s | prima build | `acqua_lama` |
| atmosfera | catena · mare sullo scafo in 3 forze · grata che espira · gocce addosso | nave | 0,3-3 s | prima build | `nave_catena` · `mare_colpo` · `grata_espira` · `gocce_addosso` |
| atmosfera | la ricaduta del mare | ovunque | 5,5 s | prima build | `mare_ricade` (parte da sola con `Nave.trattieni`) |
| luce | relè · lumino · vetro che si scalda · sospiro dietro il muro · tic | ogni luce | < 0,3 s | prima build | `rele` · `lumino_clic` · `vetro_scalda` · `sospiro_muro` · `lampadina_tic` |
| menu | vetro: crepa, ghiaccio, tre bussate, toc, fiato, onda, gomma intonata | vetro | 0,2-2,4 s | prima build | `vetro_crepa` · `vetro_ghiaccio` · `vetro_bussate` · `vetro_toc` · `vetro_fiato` · `vetro_colpo_onda` · `gomma_vetro` (si porta sulla nota con `Spartito.tono`) |
| menu | ronzio del tubo · passi scalzi | dietro la porta | ciclo · 0,2 s | prima build | `tubo_catodico_loop` · `passo_scalzo` |
| interfaccia | smalto, cera, foglio, foto, pastello che rotola, acqua che copre, canto 12 s | menu | 0,2-12 s | prima build | `smalto` · `cera` · `foglio` · `foto_esce` · `pastello_rotola` · `acqua_copre` · `canto_chiuso` |
| interfaccia | segnale per le didascalie | | | prima build | `Audio.suono_partito(nome, dove, bus)` |
| interni | gocce intonate più quella stonata | docce | 0,6 s | prima build | `goccia_nota` col tono di `Spartito.coda(0…4)`; la paperella `paperella` |
| interni | cabine, molla, tende, volantino, carta, stoffa, serranda, fischietto lontano | interni | 0,4-2 s | prima build | `cabina_scrocco` · `cabina_maniglia` · `molla_letto` · `tenda_asta` · `volantino_stride` · `carta_strappa` · `stoffa_flop` · `serranda_cade` · `fischietto_risponde` |
| mani | palmi (metallo, vetro, piastrella, bagnato), stoffa, cerata, fibbia, grilletto a vuoto, pioli, dita sul grigliato | corpo | < 1 s | prima build | `palmo_*` · `stoffa` · `cerata` · `fibbia` · `grilletto_vuoto` · `piolo` · `dita_grigliato` |
| mani | fiato: calmo, corsa, paura, trattiene, lascia, boccata | corpo | 0,4-2 s | prima build | partono da soli; `Audio.corpo.stato`, `.bagnato`, segnale `fiato(fuori, secondi)` |
| meccaniche | sputo, tosse, manometro, battito nel vetro | zaino | < 1 s | prima build | `getto_colpo` · `getto_tosse` · `manometro_tic` · `vetro_battito` |
| meccaniche | impatti per materiale | punto colpito | 0,5 s | prima build | `impatto_vetro` · `_lamiera` · `_stoffa` · `_gomma` · `_legno` · `_plastica` |
| meccaniche | esche · la pompa rifatta dalla sua bocca | esche · lei | 0,5-3 s | prima build | `esca_lamiera` · `esca_boa` · `esca_gomma` · `lei_imita_pompa` |
| materiali | mattonella, fili, cera che si sbriciola | muri | 0,5 s | prima build | `mattonella_scricchiola` · `fili_tendono` · `cera_sbriciola` |
| post_camera | l'acqua che copre l'orecchio | occhi | 1,4 s | prima build | `acqua_copre` e quadro `sottacqua` |
| jilly_mente | tubo che corre, manata, contenta, delusa, sospiro, pelle, dita sul vetro, vinile, palpebra | lei | 0,1-4 s | prima build | `lei_tubo_corre_loop` · `lei_manata_acqua` · `lei_contenta` · `lei_delusa` · `lei_sospiro` · `lei_pelle_strappa` · `lei_dita_vetro` · `lei_vinile` · `lei_palpebra` |
| jilly_mente, regista | ninna nanna a tre distanze · applauso | lei | 11 s · 3-5 s | prima build | `lei_ninna_lontana` · `_vicina` · `_orecchio` · `lei_applauso_due` · `lei_applauso_molti` |
| regista | cerotto, nastro adesivo, gonfiabile che si riempie, passo d'eco | in scena | 0,3-3,4 s | prima build | `cerotto_strappa` · `nastro_strappa` · `gonfiabile_riempie` · `pavimento_grata` (con un posto: è in 3D) |
| bambini_squalo | cubo (acqua, bolle, nocche, canto), lana, punti, risatine, coro, zampe, mano, manina, pastello, sonaglio | bambini | 0,2-5 s | prima build | `cubo_acqua` · `cubo_bolle` · `bimbo_nocche` · `bimbo_canticchia` · `lana_strizzata` · `punti_saltano` · `bimbo_risatina` · `bimbi_coro_sei` · `zampe_battono` · `mano_petto` · `manina` · `bimbo_pastello` · `sonaglio` |
| bambini_squalo | branchie, soffio, gomma, vetroresina | bagnino | 0,6-1,4 s | prima build | `bagnino_branchie` · `bagnino_soffio` · `bagnino_gomma` · `bagnino_vetroresina` |
| infermeria_pozze | la Visita · note di vetro e tonfo · nocca · mano che tasta · fonendoscopio · stanza che si svuota | pozze | 0,2-6,3 s | seconda build | `lei_visita` · `nota_vetro` e `nota_vuota` · `lei_nocca` · `lei_tasta_metallo` · `cuore_agnello`, `mare_fonendo` · `stanza_svuota` |
| risalita_fiume | carillon che si scarica, vinile che perde aria, unghie, chiusa, applauso anni '90, foglio, griglia, mattonelle | fiume | 0,4-6 s | seconda build | `carillon_scarica` · `lei_stride_aria` · `lei_unghie` · `chiusa_cade` · `applauso_anni90` · `foglio_scolla` · `acqua_griglia_loop` · `mattonelle_raschiano` |
| sala | plastica che flette, striscia, tonfo da 3 m, due note di risata, vetro strofinato, colpi nel tubo, vetri che tremano | sala | 0,9-4 s | prima build | `plastica_flette` · `lei_striscia` · `tonfo_tre_metri` · `lei_risata_due` · `vetro_strofinato` · `colpi_tubo` · `vetri_tremano` |
| show_quinte | carillon a manovella, dinamo, stoffa bagnata, nodo, attaccapanni | quinte | 0,6-5 s | seconda build | `carillon_manovella`, `carillon_nota` · `dinamo_loop` · `stoffa_bagnata` · `nodo_cede` · `grucce` |
| show_vasca | campane, gomma che stride e scoppia, relè, nastro | vasca | 0,2-5,5 s | seconda build | `nota_campana` (do5: si porta sulla nota) · `lei_gomma_stride` · `lei_gomma_scoppia` · `rele` · `nastro_sala_strappa` |
| tecnici_tessera | cuore-pompa, tre anelli, banchi, sonaglio, zoccoli, film, peluche, rulliera, montacarichi, conta | pompe, deposito | 0,3-3,4 s | prima e seconda | `cuore_pompa` · copioni `pompa_1…3` · `lampadine_banco` · `sonaglio` · `zoccoli_legno` · `film_scricchiola` · `peluche_piovono` · `rulliera` · `montacarichi_loop` · `lei_conta` |
| torre_inseguimento | conta, risucchio, giunti, tenda, flash, stampa, canticchio nel tubo, cavo | torre | 0,3-7 s | seconda build | `lei_conta` · `risucchio` · `giunto_tubo` · `tenda_gomma` · `flash_condensatore` · `stampa_foto` · `lei_firma_lontano` · `cavo_canta` |

## Nuove richieste

| Chi | Che cosa | Dove | Quanto dura | Urgenza | Nome |
|---|---|---|---|---|---|
| finale | lanterna, piedini, colpo, giù, tela, giusto, quiete, flash, motorino, la settima | barca | 0,6-6,5 s | prima build | `finale_*`, `appendi_pompa`, `batte_materasso`, `tre_colpi` |
