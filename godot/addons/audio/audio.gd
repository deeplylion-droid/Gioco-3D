extends Node
## Autoload "Audio": tutto il suono del gioco, che si collega da solo a quello che c'è.
##
## In project.godot basta una riga (dopo gli altri autoload):
##   Audio="*res://addons/audio/audio.gd"
##
## Cosa fa da solo:
##  - crea i bus Musica, Ambiente ed Effetti (più Mondo e Interfaccia, interni) con il
##    riverbero lungo della sala, il passa-basso per il sott'acqua e la pausa, il limitatore;
##  - carica e salva i volumi in user://settings.cfg, sezione [audio];
##  - suona i fondi (pioggia sulla cupola, vento, nave) e ogni tanto scricchiolii, gemiti
##    metallici, colpi lontani e la sirena d'allarme, intorno al giocatore;
##  - a ogni cambio di scena cerca i nodi che conosce e si collega ai loro segnali (o ne
##    legge lo stato): Tempesta, Neon, LuceEmergenza, Gocce, Torcia (addon grafica), effetto
##    sott'acqua e gocciolatoi (addon acqua), giocatore, zaino, pulsanti, turbine, porte,
##    portelli, vasche, Polaroid, statua della medusa, bambini, morte, la piscina a onde con
##    il pulsante della botola e le micro medusine (tappa 5), monitor a tubo e paratie della
##    sala pompe, la fossa dell'area bimbi (tappa 8), il morso quando ti prende lei e il
##    portone della sala della torre;
##    le luci al neon e d'emergenza della sala (dal GLB) ronzano;
##  - aggiunge la scheda "Audio" al menu delle opzioni dell'addon grafica.
## API: suona(), suona_sigla(), musica_titolo(), ferma_musica(), imposta_volume(), volume().
## Vedi addons/audio/README.md.

signal volume_cambiato(chiave: String, valore: float)
## Un suono è partito: il suo nome e da dove (null = addosso al giocatore). Lo ascoltano le didascalie.
signal suono_partito(nome: StringName, dove: Variant)

const Catalogo := preload("res://addons/audio/catalogo.gd")
const Missaggio := preload("res://addons/audio/missaggio.gd")
const Stanze := preload("res://addons/audio/stanze.gd")
const RespiroNave := preload("res://addons/audio/respiro_nave.gd")
const Nascosta := preload("res://addons/audio/nascosta.gd")
const VoceAcqua := preload("res://addons/audio/voce_acqua.gd")
const CorpoSuono := preload("res://addons/audio/corpo.gd")
const Copione := preload("res://addons/audio/copione.gd")
const Spartito := preload("res://addons/audio/spartito.gd")
const DueRitmi := preload("res://addons/audio/due_ritmi.gd")
const OrchestraNave := preload("res://addons/audio/orchestra_nave.gd")
const VoceBimbi := preload("res://addons/audio/voce_bimbi.gd")
const SiglaVoci := preload("res://addons/audio/sigla_voci.gd")
const CorsaTubo := preload("res://addons/audio/corsa_tubo.gd")
const NastroUccelli := preload("res://addons/audio/nastro_uccelli.gd")
const ContaLei := preload("res://addons/audio/conta_lei.gd")

## I nomi con cui altre squadre chiamano suoni che ci sono già.
const SINONIMI := {&"zaino_spallaccio": &"cerata", &"zaino_fibbia": &"fibbia", &"toc_vetro": &"vetro_toc",
	&"mano_piolo": &"piolo", &"palmo_muro": &"palmo_piastrella"}

const BUS_MUSICA := &"Musica"
const BUS_AMBIENTE := &"Ambiente"
const BUS_EFFETTI := &"Effetti"
## Interno: Musica, Ambiente ed Effetti passano di qui (filtro sott'acqua e pausa).
const BUS_MONDO := &"Mondo"
## Interno: menu e Polaroid (niente riverbero né filtri); segue il volume degli Effetti.
const BUS_INTERFACCIA := &"Interfaccia"

const SEZIONE := "audio"
const PREDEFINITI := {"generale": 0.7, "musica": 0.8, "ambiente": 1.0, "effetti": 1.0}
const BUS_DEL_VOLUME := {"generale": &"Master", "musica": BUS_MUSICA, "ambiente": BUS_AMBIENTE,
	"effetti": BUS_EFFETTI}
## Tutto il suono più basso di questi dB, anche con il volume generale al massimo (l'utente, 18 ottobre:
## "i suoni risultano tutti troppo alti", e teneva il generale al 10%: il massimo ora suona come quel 10%).
## Dalla build di stupore quei 20 dB li fa il missaggio, che abbassa il fondo e non i colpi: qui ne restano 3, il cursore è
## quadratico e di serie sta al 70% (-9 dB in tutto). Il fondo che sente è 11 dB più basso di prima, i colpi escono dal nero.
const ABBASSAMENTO_GENERALE_DB := -3.0
const ABBASSAMENTO_VECCHIO_DB := -20.0
## Le impostazioni salvate prima dell'abbassamento non hanno questa versione: il loro volume generale
## torna al massimo, altrimenti il vecchio 10% diventerebbe 20 dB più basso ancora.
const VERSIONE_VOLUMI := 3
## Come si ascolta (scheda Audio): tutta la dinamica, il piano più su, o quasi niente fra piano e forte.
const ASCOLTI: Array[StringName] = [&"cuffie", &"casse", &"notte"]
const LETTORI_3D := 48

## Taratura per cartella: [bus, volume dB, unit_size (0 = non posizionale), max_distance, variazione di tono (semitoni)].
const PER_CARTELLA := {
	"giocatore": [BUS_EFFETTI, 0.0, 0.0, 0.0, 0.5],
	"effetti": [BUS_EFFETTI, 0.0, 4.0, 45.0, 0.3],
	"ambiente": [BUS_AMBIENTE, 0.0, 10.0, 80.0, 0.6],
	"musica": [BUS_MUSICA, 0.0, 0.0, 0.0, 0.0],
	"interfaccia": [BUS_INTERFACCIA, 0.0, 0.0, 0.0, 0.3],
	"tecnici": [BUS_EFFETTI, 0.0, 6.0, 60.0, 0.2],
	"lei": [BUS_EFFETTI, 0.0, 6.0, 50.0, 0.0],
	"piscina": [BUS_EFFETTI, 0.0, 5.0, 50.0, 0.0],
	"torre": [BUS_EFFETTI, 2.0, 8.0, 90.0, 0.0],
	"squalo": [BUS_EFFETTI, 0.0, 3.0, 40.0, 0.0],
	# la giostra del fiume (build di stupore): la lucina, le scene, la chiusa, la ninna nanna
	"fiume": [BUS_EFFETTI, 0.0, 5.0, 55.0, 0.0],
	# i passi di corsa dei bambini (0.3.21): dal piede, piano come i passi del giocatore, e si sentono anche alle spalle
	"bambini": [BUS_EFFETTI, -4.0, 2.5, 30.0, 0.6],
	"enigmi": [BUS_EFFETTI, 0.0, 4.0, 45.0, 0.0],
	"finale": [BUS_EFFETTI, 0.0, 6.0, 60.0, 0.3],
	"show": [BUS_MUSICA, 0.0, 8.0, 70.0, 0.0],
	"tunnel": [BUS_EFFETTI, 0.0, 5.0, 40.0, 0.5],
	# il Regista: i suoni nello spazio; quelli «dentro la testa» stanno sotto, coi loro nomi
	"regia": [BUS_EFFETTI, 0.0, 3.0, 40.0, 0.0],
}
## Taratura dei singoli suoni (sovrascrive quella della cartella). Stessi campi.
const TARATURA := {
	# alle spalle, a un passo: il tono non cambia mai, si sente una volta sola in tutto il gioco
	&"ricordo_risata": [BUS_EFFETTI, 0.0, 2.0, 20.0, 0.0],
	# «Ti rimette a posto»: a un palmo dall'orecchio, a occhi chiusi. Sul bus dell'interfaccia: la morte abbassa il mondo
	&"ninna_nanna": [BUS_INTERFACCIA, -14.0, 0.0, 0.0, 0.0],
	&"ninna_nanna_lontana": [BUS_INTERFACCIA, 0.0, 0.0, 0.0, 0.0],
	&"ninna_nanna_giusta": [BUS_INTERFACCIA, -14.0, 0.0, 0.0, 0.0],
	&"cerotto_strappo": [BUS_INTERFACCIA, -13.0, 0.0, 0.0, 0.3],
	&"caduta_vuoto": [BUS_INTERFACCIA, -14.0, 0.0, 0.0, 0.0],
	# il canto di sirena di lei nel tunnel: dalla sua bocca, più forte quando si avvicina (25 ottobre)
	&"lei_tunnel_canto": [BUS_EFFETTI, 0.0, 3.0, 40.0, 0.0],
	# l'inseguimento nel tunnel (25 ottobre sera): il cuore del giocatore dentro la testa (niente riverbero), il ritmo nello
	# scafo; tutti e due non posizionali. Il cuore -5 dB (collaudo del 29 ottobre): nel gioco arrivava al livello del canto,
	# nell'esempio approvato (inseguimento_esempio_36s) stava 4,6-5,5 dB sotto. Il ritmo -3,5 dB per lo stesso motivo (a 8 m
	# nell'esempio 5,6 dB sotto il canto, nel gioco circa 2)
	&"cuore_battito": [BUS_INTERFACCIA, -5.0, 0.0, 0.0, 0.25],
	&"inseguimento_colpo": [BUS_EFFETTI, -3.5, 0.0, 0.0, 0.4],
	&"passo_piastrelle": [BUS_EFFETTI, -2.0, 0.0, 0.0, 0.8],
	&"passo_bagnato": [BUS_EFFETTI, -2.0, 0.0, 0.0, 0.8],
	&"passo_acqua": [BUS_EFFETTI, -2.0, 0.0, 0.0, 0.8],
	&"passo_metallo": [BUS_EFFETTI, -3.0, 0.0, 0.0, 0.8],
	&"passo_scala": [BUS_EFFETTI, -4.0, 0.0, 0.0, 0.8],
	&"salto": [BUS_EFFETTI, -6.0, 0.0, 0.0, 0.8],
	&"zaino_sciabordio": [BUS_EFFETTI, -4.0, 0.0, 0.0, 0.8],
	&"tuono_vicino": [BUS_AMBIENTE, 0.0, 0.0, 0.0, 0.8],
	&"tuono_lontano": [BUS_AMBIENTE, -1.0, 0.0, 0.0, 0.8],
	&"sirena_lontana": [BUS_AMBIENTE, -7.0, 0.0, 0.0, 0.3],
	&"goccia_acqua": [BUS_EFFETTI, -6.0, 1.6, 26.0, 1.2],
	&"goccia_pavimento": [BUS_EFFETTI, -7.0, 1.6, 26.0, 1.2],
	&"nave_gemito": [BUS_AMBIENTE, -3.0, 14.0, 90.0, 0.8],
	&"nave_scricchiolio": [BUS_AMBIENTE, -5.0, 10.0, 80.0, 0.8],
	&"nave_tic": [BUS_AMBIENTE, -9.0, 8.0, 60.0, 1.0],
	&"nave_colpo_lontano": [BUS_AMBIENTE, -6.0, 14.0, 100.0, 0.6],
	&"neon_clic": [BUS_EFFETTI, -10.0, 1.2, 14.0, 1.0],
	&"neon_scintilla": [BUS_EFFETTI, -6.0, 2.0, 25.0, 0.8],
	&"faro_acceso": [BUS_EFFETTI, 0.0, 9.0, 70.0, 0.0],
	&"pulsante_premuto": [BUS_EFFETTI, -2.0, 4.0, 45.0, 0.2],
	&"pulsante_rilasciato": [BUS_EFFETTI, -6.0, 3.0, 30.0, 0.3],
	&"turbina_bloccata": [BUS_EFFETTI, -3.0, 4.0, 40.0, 0.8],
	&"gonfiabile_colpito": [BUS_EFFETTI, -4.0, 3.0, 35.0, 1.5],
	&"portello_apre": [BUS_EFFETTI, 0.0, 7.0, 70.0, 0.0],
	&"secchio_ribalta": [BUS_EFFETTI, 0.0, 9.0, 80.0, 0.0],
	&"secchio_ritorno": [BUS_EFFETTI, -3.0, 7.0, 60.0, 0.0],
	# il volantino sotto il pavimento delle pozze (0.5.0, enigmi): da sotto un grigliato, a 1-3 m, in una stanza piccola
	# (prima era la ruota grande del cancello, a 8 m e -2 dB, mai usata)
	&"cancello_ruota": [BUS_EFFETTI, -6.0, 3.0, 30.0, 0.0],
	&"cancello_fine": [BUS_EFFETTI, 0.0, 8.0, 70.0, 0.2],
	&"quadro_scintille": [BUS_EFFETTI, 0.0, 7.0, 60.0, 0.3],
	&"vasca_svuotata": [BUS_EFFETTI, -2.0, 6.0, 50.0, 0.0],
	&"medusa_risveglio": [BUS_EFFETTI, 0.0, 10.0, 80.0, 0.0],
	&"tuffo": [BUS_EFFETTI, -3.0, 0.0, 0.0, 0.5],
	&"riemersione": [BUS_EFFETTI, -4.0, 0.0, 0.0, 0.5],
	&"polaroid_raccolta": [BUS_INTERFACCIA, -2.0, 0.0, 0.0, 0.0],
	&"polaroid_chiudi": [BUS_INTERFACCIA, -6.0, 0.0, 0.0, 0.5],
	&"stinger_bambini": [BUS_MUSICA, -2.0, 0.0, 0.0, 0.0],
	&"stinger_morte": [BUS_MUSICA, 0.0, 0.0, 0.0, 0.0],
	# ambienti tecnici (tappe 5-6)
	&"pompa_avvio": [BUS_EFFETTI, 0.0, 6.0, 60.0, 0.3],
	&"corrente_salta": [BUS_EFFETTI, 0.0, 0.0, 0.0, 0.0],
	# lontani: la distanza è già nel suono (riverbero, passa-basso); qui solo la direzione
	&"plastica_piega_lontano": [BUS_EFFETTI, 0.0, 40.0, 220.0, 0.0],
	&"tonfo_acqua_lontano": [BUS_EFFETTI, 0.0, 40.0, 220.0, 0.0],
	&"maniglione_bloccato": [BUS_EFFETTI, 0.0, 3.0, 35.0, 0.6],
	&"porta_ponte_apre": [BUS_EFFETTI, 0.0, 5.0, 50.0, 0.0],
	# i cancelli stagni della camera delle onde: forti, pieni fino a circa 6 m (il tetto è max_db 0)
	&"cancello_stagno_apre": [BUS_EFFETTI, 2.0, 5.0, 60.0, 0.0],
	# l'agnellino che corre via dentro il condotto della grata di C2 (v0.3.6): vicino, poi si perde nel muro
	&"zampette_condotto": [BUS_EFFETTI, 0.0, 3.0, 25.0, 0.0],
	# la storia (0.5.0): gli ostacoli dell'agnellino si sentono soltanto. La catena e il lucchetto dalla grata verde di C2
	# (dietro le sbarre, a pochi metri); il fischietto nella sala al buio, lontano: la distanza è già nel suono (passa-basso
	# e coda della sala), qui solo la direzione, come i suoni lontani
	&"catena_tirata": [BUS_EFFETTI, -3.0, 3.0, 30.0, 0.0],
	&"lucchetto_scatto": [BUS_EFFETTI, -4.0, 2.5, 25.0, 0.0],
	&"fischietto": [BUS_EFFETTI, -3.0, 40.0, 220.0, 0.0],
	# lei (tappa 8): il morso è da vicino, sul bus che durante la morte non si abbassa
	&"morso": [BUS_INTERFACCIA, 0.0, 0.0, 0.0, 0.0],
	&"squalo_passo": [BUS_EFFETTI, 0.0, 3.0, 40.0, 0.6],
	&"jilly_richiamo": [BUS_EFFETTI, 2.0, 12.0, 60.0, 0.0],
	# il suo urlo nel jumpscare (JumpscareGlitch): forte, scelto così dall'utente il 17 ottobre
	&"lei_urlo": [BUS_INTERFACCIA, 0.0, 0.0, 0.0, 0.0],
	# la piscina a onde (tappa 5): scelti dall'utente il 16 ottobre; le medusine appena percettibili
	&"piscina_vuota": [BUS_EFFETTI, 4.0, 5.0, 55.0, 0.0],
	&"pulsante_botola_attiva": [BUS_EFFETTI, 2.0, 5.0, 60.0, 0.0],
	&"pulsante_botola_bibu": [BUS_EFFETTI, 3.0, 5.0, 60.0, 0.0],
	&"medusina_aspirata": [BUS_EFFETTI, 2.0, 1.5, 12.0, 0.0],
	&"medusine_sparate": [BUS_EFFETTI, 3.0, 2.0, 25.0, 0.0],
	# il portone della sala della torre
	&"portone_torre_apre": [BUS_EFFETTI, 2.0, 8.0, 90.0, 0.0],
	# i ritocchi degli enigmi (0.3.21, scelte del 4 novembre): i clic delle rotelle della cassaforte si sentono da
	# vicino; il colpo sul disco del fiume arriva alla ciambella (il disco è a 3-8 m dal canale); il "fatto giusto" dal
	# punto dell'enigma, pieno fino a circa 6 m
	&"cassaforte_clic_a": [BUS_EFFETTI, -2.0, 1.5, 15.0, 0.25],
	&"cassaforte_clic_b": [BUS_EFFETTI, -2.0, 1.5, 15.0, 0.25],
	&"cassaforte_clic_c": [BUS_EFFETTI, -2.0, 1.5, 15.0, 0.25],
	&"cassaforte_apre": [BUS_EFFETTI, 0.0, 3.0, 35.0, 0.0],
	&"disco_lamiera_colpo": [BUS_EFFETTI, 0.0, 6.0, 70.0, 0.4],
	&"giusto": [BUS_EFFETTI, 0.0, 6.0, 60.0, 0.0],
	# la build di stupore
	&"goccia_nota": [BUS_EFFETTI, -4.0, 2.0, 26.0, 0.0],
	&"goccia_contraria": [BUS_EFFETTI, 4.0, 2.5, 20.0, 0.5],
	&"goccia_sciabordio": [BUS_EFFETTI, 0.0, 3.0, 22.0, 1.0],
	&"mare_ricade": [BUS_AMBIENTE, -2.0, 0.0, 0.0, 0.0],
	&"mare_colpo": [BUS_AMBIENTE, 6.0, 14.0, 90.0, 0.5],
	&"nave_catena": [BUS_AMBIENTE, 0.0, 6.0, 45.0, 1.0],
	&"rele": [BUS_EFFETTI, -4.0, 2.0, 20.0, 0.8],
	&"lei_mano": [BUS_EFFETTI, 0.0, 4.0, 45.0, 0.6],
	&"lei_tentacolo": [BUS_EFFETTI, 0.0, 5.0, 55.0, 0.6],
	&"lei_mm": [BUS_EFFETTI, 0.0, 2.0, 18.0, 0.3],
	&"lei_dita_vetro": [BUS_EFFETTI, 0.0, 2.0, 18.0, 0.8],
	&"bimbo_nocche": [BUS_EFFETTI, 2.0, 4.0, 35.0, 0.3],
	&"bimbo_risatina": [BUS_EFFETTI, 0.0, 3.0, 22.0, 0.5],
	&"bimbo_pastello": [BUS_EFFETTI, 0.0, 2.0, 14.0, 0.5],
	&"bimbi_coro_sei": [BUS_EFFETTI, 0.0, 0.0, 0.0, 0.0],
	&"nota_vetro": [BUS_EFFETTI, 0.0, 4.0, 45.0, 0.0],
	&"nota_vuota": [BUS_EFFETTI, 0.0, 4.0, 45.0, 0.0],
	&"nota_campana": [BUS_EFFETTI, 0.0, 9.0, 90.0, 0.0],
}
## Loop sulle sorgenti: [volume dB, unit_size, max_distance].
const LOOP_3D := {
	# la festa che la piscina ricorda: dal pelo dell'acqua, si sente in tutta la stanza
	&"ricordo_festa_loop": [0.0, 6.0, 45.0],
	&"neon_ronzio_loop": [-5.0, 0.9, 8.0],
	&"emergenza_ronzio_loop": [-6.0, 0.7, 7.0],
	&"emergenza_rotante_loop": [-8.0, 1.2, 12.0],
	&"faro_ronzio_loop": [-10.0, 1.5, 14.0],
	&"turbina_loop": [-2.0, 4.0, 40.0],
	&"porta_motore_loop": [-3.0, 4.0, 40.0],
	&"saracinesca_loop": [-3.0, 4.0, 45.0],
	&"ruota_pale_loop": [-3.0, 5.0, 50.0],
	&"scarico_loop": [-3.0, 4.0, 40.0],
	&"riempie_loop": [-4.0, 3.0, 35.0],
	&"scivolo_loop": [-4.0, 3.0, 40.0],
	&"medusa_presenza_loop": [-2.0, 1.4, 8.0],
	# (25 ottobre sera, con il canto di sirena: "il respiro abbassato del 70%", x0,3)
	&"lei_tunnel_fiato_loop": [-10.5, 3.0, 30.0],
	&"zaino_impatto_loop": [-2.0, 2.5, 30.0],
	&"zaino_impatto_acqua_loop": [-2.0, 2.5, 30.0],
	&"pompe_ruggito_loop": [0.0, 6.0, 60.0],
	&"paratia_scende_loop": [0.0, 12.0, 80.0],
	&"crt_neve_loop": [0.0, 2.0, 16.0],
	&"fossa_ribolle_loop": [0.0, 5.0, 45.0],
	&"piscina_svuota_loop": [4.0, 4.0, 45.0],
	&"pulsante_botola_lampeggiante_loop": [2.0, 5.0, 50.0],
}
## Quando lei ti prende (morte con causa &"medusa"): secondi dall'inizio del morso a quando la
## fauce si chiude, che è il lampo rosso di DeathSequence. Lo stinger di morte parte lì.
const MORSO_COLPO := 1.0
## Il portone della sala della torre (portone_torre_apre, 8,5 s, da "apertura_iniziata"): dopo
## quanti secondi il portone comincia a scorrere e quando sbatte a fine corsa. L'animazione di
## PortoneTorre deve seguire questi tempi (accelera in circa 1,1 s, frena nell'ultimo 0,9 s).
const PORTONE_PARTE := 0.7
const PORTONE_ARRIVA := 6.4
## I cancelli stagni della camera delle onde (cancello_stagno_apre, 3,7 s, due varianti con gli
## stessi tempi): dopo quanti secondi dall'inizio del suono la porta comincia a muoversi (con uno
## strappo; è a velocità piena circa 0,4 s dopo) e quando sbatte a fine corsa. L'animazione dei
## cancelli deve seguire questi tempi (rallenta appena nell'ultimo quarto di secondo).
const CANCELLO_STAGNO_PARTE := 0.55
const CANCELLO_STAGNO_ARRIVA := 2.55
## La cassaforte dell'infermeria che si apre (cassaforte_apre, col codice giusto): il chiavistello a 0 s, poi lo
## sportello che gira sui cardini cigolando da CASSAFORTE_CIGOLIO_DA a CASSAFORTE_CIGOLIO_A (s), dove arriva aperto col
## colpetto del fermo. CassaforteRotelle muove lo sportello con questi tempi (uguali in assets_src/audio/genera_enigmi.py).
const CASSAFORTE_CIGOLIO_DA := 0.38
const CASSAFORTE_CIGOLIO_A := 1.75
## Volume (dB) dei fondi.
const FONDI := {
	&"pioggia_cupola_loop": 0.0,
	&"vento_loop": -2.0,
	&"nave_loop": 0.0,
	&"sottacqua_loop": 0.0,
}

## Il pavimento "generico" della sala è bagnato (passi con lo splat): se vero vale sempre;
## altrimenti solo se nella scena c'è un WetSurfaceConverter (addon acqua).
var pavimento_bagnato := false
## Clic su pulsanti, cursori e scelte dei menu.
var suoni_interfaccia := true
## Aggiunge la scheda "Audio" al menu delle opzioni dell'addon grafica.
var inietta_nel_menu := true
## Scricchiolii, gemiti, colpi lontani e sirena casuali.
var eventi_casuali := true
## Vero: la nave parla solo quando rolla. Gemiti e scricchiolii cadono agli estremi del rollio, dalla parte dove si
## inclina, uno ogni 14-30 s, e tacciono quando il Regista lo vuole ([method nave]). Falso: i rumori a caso della 0.6.1.
var nave_al_rollio := true
## Se falso i volumi non vengono scritti su disco (test automatici).
var salva_su_disco := true
var percorso_impostazioni := "user://settings.cfg"

## Volumi 0..1: generale, musica, ambiente, effetti.
var volumi := {}
## Nodi collegati per tipo (per i test e per capire cosa ha trovato).
var collegati := {}
## Quante volte è partito ogni suono.
var conteggio := {}
var ultimo_suono := &""
var sott_acqua := false
## Il giocatore è scalzo (ScarpeInFila): passi di pelle, su ogni pavimento asciutto.
var scalzo := false

var _stream_cache := {}
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_ui: Array[AudioStreamPlayer] = []
var _fondi := {}                 # nome -> AudioLoop (non posizionale, continua anche in pausa)
var _da_esaminare: Array = []   # (senza tipo: tiene anche i nodi liberati prima dell'esame, passati al fotogramma dopo)
## Quanti millisecondi per fotogramma per esaminare i nodi arrivati (_da_esaminare).
const ESAMINA_MS := 3.0
var _attivi: Array = []          # oggetti con aggiorna(audio, delta) -> bool
var _scena: Node = null
var _tempo_scena := 0.0
var _tempesta: Node = null
var _giocatore: Node3D = null
var _morte := false
var _bagnato_scena := false
var _sigla: AudioStreamPlayer3D
var _musica: AudioStreamPlayer
var _stinger: AudioStreamPlayer
var _morso: Node
var _limite_tempo := {}          # chiave -> tempo dell'ultimo suono (per non ripeterli troppo)
var _orologio := 0.0
var _prossimo_evento := {}
var _salvataggio_pendente := -1.0
var _lpf: AudioEffectLowPassFilter
var _lpf_attuale := 20000.0
var _offset := {BUS_AMBIENTE: 0.0, BUS_EFFETTI: 0.0, BUS_MUSICA: 0.0}
var _ui_cursore_t := 0.0
# Il silenzio vero (vedi [method silenzio]): quanto manca, quanto deve scendere e quanto è sceso adesso (dB).
var _silenzio_t := 0.0
var _silenzio_db := 0.0
var _silenzio_ora := 0.0
const SILENZIO_ATTACCO := 0.15
# I suoni della nave che non partono in silenzio, neanche chiesti da altri (le gocce stanno sugli effetti).
const TACE_NEL_SILENZIO := [&"nave_gemito", &"nave_scricchiolio", &"nave_tic", &"nave_colpo_lontano", &"sirena_lontana",
	&"goccia_acqua", &"goccia_pavimento"]
# La nave che parla o tace (vedi [method nave]), e di quanto sono abbassati i fondi (dB): cambia piano.
var _nave_parla := true
var _fondi_db := 0.0
var _fondi_ora := 0.0
const FONDI_DB_AL_SECONDO := 2.0
## Il rollio è quello dell'autoload Nave (segnale estremo); con Nave spenta (nei test) ce n'è uno suo, uguale.
const ROLLIO_PERIODO := 11.0
var _rollio_t := 0.0
var _rollio_lato := 1.0
var _nave_viva: Node = null
const SILENZIO_RITORNO := 1.4
var _neon_vicini: SorgentiVicine
var _emergenza_vicine: SorgentiVicine
## Il canto di lei prima del tunnel (0.4.0): vedi [CantoPrima].
var canto_prima: CantoPrima
## Chi dirige i volumi, le stanze e il respiro della nave (docs/visione/reparti/audio.md, 1, 3 e 4). null con
## [member nuovo] falso: tutto come nella 0.6.1.
var nuovo := true
var missaggio: Missaggio
var stanze: Stanze
var respiro: RespiroNave
var nascosta: Nascosta
var acqua: VoceAcqua
var corpo: CorpoSuono
var copioni: Copione
var orchestra: OrchestraNave
var bimbi: VoceBimbi
## Gli scarichi della torre: Audio.corsa.va(metri_al_secondo) a ogni fotogramma (corsa_tubo.gd).
var corsa: CorsaTubo
var ascolto: StringName = &"cuffie"
var colpi_attenuati := false
var _loop: Array[AudioLoop] = []     # tutti i loop creati (per ferma_tutto)
var _ultimo_ascoltatore := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_args().has("--script"):
		salva_su_disco = false
	volumi = PREDEFINITI.duplicate()
	nuovo = not OS.get_cmdline_args().has("--audio-vecchio") and not OS.get_cmdline_user_args().has("--audio-vecchio")
	_crea_bus()
	if nuovo:
		missaggio = Missaggio.new()
		stanze = Stanze.new()
		respiro = RespiroNave.new()
		nascosta = Nascosta.new()
		acqua = VoceAcqua.new()
		corpo = CorpoSuono.new()
		copioni = Copione.new()
		orchestra = OrchestraNave.new()
		bimbi = VoceBimbi.new()
		corsa = CorsaTubo.new()
		for n: Array in [[missaggio, "Missaggio"], [stanze, "Stanze"], [respiro, "Respiro"], [nascosta, "Nascosta"],
				[acqua, "Acqua"], [corpo, "Corpo"], [copioni, "Copione"],
				[orchestra, "Orchestra"], [bimbi, "Bimbi"], [corsa, "Corsa"]]:
			(n[0] as Node).name = n[1]
			add_child(n[0])
			n[0].call(&"prepara", self)
	carica_impostazioni()
	_crea_pool()
	_crea_fondi()
	_neon_vicini = SorgentiVicine.new(self, &"neon_ronzio_loop", 4)
	_emergenza_vicine = SorgentiVicine.new(self, &"emergenza_ronzio_loop", 3)
	_attivi.append(_neon_vicini)
	_attivi.append(_emergenza_vicine)
	canto_prima = CantoPrima.new(self)
	_attivi.append(canto_prima)
	get_tree().node_added.connect(_su_nodo_aggiunto)
	_collega_autoload.call_deferred()
	_precarica_suoni.call_deferred()
	_esamina_albero.call_deferred(get_tree().root)


# =============================================================================================
# API
# =============================================================================================

## Suona un suono del catalogo. [param dove]: Vector3 (posizione nel mondo), Node3D (lo segue)
## o null (non posizionale). Restituisce il player usato, o null.
func suona(nome: StringName, dove: Variant = null, volume_db := 0.0, tono := 1.0) -> Node:
	nome = SINONIMI.get(nome, nome)
	var stream := stream_di(nome)
	if stream == null or (missaggio == null and in_silenzio() and nome in TACE_NEL_SILENZIO):
		return null
	var t := taratura(nome)
	var bus := bus_di(nome, t[0])
	var var_tono: float = t[4]
	var p_tono := tono * pow(2.0, randf_range(-var_tono, var_tono) / 12.0) if var_tono > 0.0 else tono
	var player: Node
	var in_3d: bool = float(t[2]) > 0.0 and dove != null
	if in_3d:
		var p3 := _prendi_3d(_priorita(bus))
		p3.unit_size = t[2]
		p3.max_distance = t[3]
		if dove is Node3D:
			p3.global_position = (dove as Node3D).global_position
			_attivi.append(Segui.new(p3, dove))
		else:
			p3.global_position = dove
		player = p3
	else:
		player = _prendi_2d(StringName(t[0]) == BUS_INTERFACCIA, _priorita(bus))
	player.stream = stream
	player.bus = bus
	player.volume_db = float(t[1]) + volume_db + (float(missaggio.dati["db_nome"].get(String(nome), 0.0)) if missaggio else 0.0)
	player.pitch_scale = clampf(p_tono, 0.05, 4.0)
	_avvia(player)
	# (i suoni che hanno già dentro la distanza, unit_size 40, danno solo la direzione: niente muri)
	if in_3d and stanze and float(t[2]) < 40.0:
		stanze.segui(player, t[2])
	conteggio[nome] = int(conteggio.get(nome, 0)) + 1
	ultimo_suono = nome
	suono_partito.emit(nome, dove if in_3d else null)
	return player


## Il bus di un suono: col missaggio nuovo dal nome e dalla cartella (missaggio.json), se no quello chiesto.
func bus_di(nome: StringName, chiesto: StringName) -> StringName:
	if missaggio == null:
		return chiesto
	var percorsi: Array = Catalogo.SUONI.get(nome, [])
	return missaggio.bus_di(nome, String(percorsi[0]).get_base_dir().get_file() if not percorsi.is_empty() else "", chiesto)


func _priorita(bus: StringName) -> int:
	return int(Missaggio.PRIORITA.get(bus, 1))


## Un quadro del missaggio (le righe di addons/audio/missaggio.json: ascolto, festa, fonendoscopio, anello, stazione...):
## acceso o lasciato in [param secondi].
func quadro(nome: StringName, secondi := 1.0, acceso := true) -> void:
	if missaggio:
		missaggio.quadro(nome, secondi, acceso)


## Un momento chiave al decimo di secondo (addons/audio/copioni.json): vedi copione.gd.
func copione(nome: StringName, posti := {}, da := 0.0) -> void:
	if copioni:
		copioni.comincia(nome, posti, da)


func ferma_copione(nome: StringName, dissolvenza := 0.4) -> void:
	if copioni:
		copioni.ferma(nome, dissolvenza)


## Un suono che corre lungo un percorso (un tubo sopra la testa) a [param velocita] metri al secondo; alla fine muore.
func viaggia(nome: StringName, percorso: PackedVector3Array, velocita: float, volume_db := 0.0, tono := 1.0) -> Node:
	if percorso.size() < 2:
		return null
	var p := suona(nome, percorso[0], volume_db, tono)
	if p is AudioStreamPlayer3D:
		_attivi.append(Viaggio.new(p, percorso, velocita))
	return p


## Come suona(), ma non più di una volta ogni [param intervallo] secondi per la stessa chiave.
func suona_limitato(chiave: String, intervallo: float, nome: StringName, dove: Variant = null,
		volume_db := 0.0, tono := 1.0) -> Node:
	if _orologio - float(_limite_tempo.get(chiave, -1000.0)) < intervallo:
		return null
	_limite_tempo[chiave] = _orologio
	return suona(nome, dove, volume_db, tono)


## La sigla rovinata dall'altoparlante del piedistallo. Se [param statua] ha una pulsazione
## (MedusaStatue: _t e pulse_rate), la partenza aspetta il picco, così battiti e luce coincidono.
func suona_sigla(sorgente: Node3D, statua: Node = null) -> void:
	if sigla_in_corso() or sorgente == null:
		return
	var ritardo := 0.0
	if statua:
		var t = statua.get(&"_t")
		var rate = statua.get(&"pulse_rate")
		if (t is float) and (rate is float) and rate > 0.0:
			var fase := fposmod(float(t) * float(rate), 1.0)
			var al_picco := fposmod(0.25 - fase, 1.0) / float(rate)
			ritardo = fposmod(al_picco - Catalogo.SIGLA_ROVINATA_PRIMO_BATTITO, 1.0 / float(rate))
	if is_instance_valid(_sigla):
		_sigla.queue_free()
	_sigla = AudioStreamPlayer3D.new()
	_sigla.name = "Sigla"
	_sigla.stream = stream_di(&"sigla_rovinata")
	_sigla.bus = BUS_MUSICA
	_sigla.unit_size = 12.0
	_sigla.max_distance = 90.0
	_sigla.attenuation_filter_cutoff_hz = 9000.0
	_sigla.attenuation_filter_db = -12.0
	sorgente.add_child(_sigla)
	conteggio[&"sigla_rovinata"] = int(conteggio.get(&"sigla_rovinata", 0)) + 1
	ultimo_suono = &"sigla_rovinata"
	if ritardo > 0.01:
		_sigla.set_meta(&"in_attesa", true)
		var p := _sigla
		get_tree().create_timer(ritardo, false).timeout.connect(func():
			if is_instance_valid(p):
				p.remove_meta(&"in_attesa")
				_avvia(p))
	else:
		_avvia(_sigla)


func sigla_in_corso() -> bool:
	return is_instance_valid(_sigla) and (_sigla.playing or _sigla.has_meta(&"in_attesa") or _finto(_sigla))


## Il silenzio vero: per [param secondi] pioggia, vento, mare e nave scendono di [param db] in 0,15 s, e i rumori a caso
## non partono; poi tornano in un secondo e mezzo. Restano i suoni del giocatore, degli oggetti e di lei. Chiamato di nuovo
## vale il più lungo e il più profondo. Fermo in pausa.
## Vuol dire sempre la stessa cosa, che qualcuno ascolta: si usa poco (AcquaDiLei prima che lei esca, il Regista).
## Il silenzio ha un padrone (missaggio nuovo): tace TUTTO in 0,12 s, meno i bus di [param salvo], il cuore e i menu. Se dura
## più di 1,2 s resta anche il tuo corpo, se no sembra un guasto. Il fondo torna in tre secondi, il resto subito: il colpo che
## lo rompe arriva intero ([method rompi_silenzio] lo finisce adesso).
func silenzio(secondi := 0.5, db := -60.0, salvo: Array = []) -> void:
	if missaggio:
		missaggio.silenzio(secondi, db, salvo)
		return
	_silenzio_db = minf(_silenzio_db, db) if _silenzio_t > 0.0 else db
	_silenzio_t = maxf(_silenzio_t, secondi)


func in_silenzio() -> bool:
	return missaggio.in_silenzio() if missaggio else _silenzio_t > 0.0


func rompi_silenzio() -> void:
	_silenzio_t = 0.0
	if missaggio:
		missaggio.rompi()


## Come ascolta chi gioca: &"cuffie", &"casse" o &"notte"; e i colpi attenuati.
func imposta_ascolto(modo: StringName, attenuati := colpi_attenuati) -> void:
	ascolto = modo if modo in ASCOLTI else &"cuffie"
	colpi_attenuati = attenuati
	if missaggio:
		missaggio.ascolto(ascolto, colpi_attenuati)
	volume_cambiato.emit("ascolto", 0.0)
	_salvataggio_pendente = 0.6


## Il Regista: la nave può scricchiolare? E quanto si abbassano pioggia, vento e mare ([param fondi_db], 0 = come sempre).
## Cambia piano, 2 dB al secondo: non ci si deve accorgere che smette, solo che ha smesso.
func nave(parla: bool, fondi_db := 0.0) -> void:
	_nave_parla = parla
	_fondi_db = fondi_db
	if missaggio:
		missaggio.fondi_voluti = fondi_db


func nave_parla() -> bool:
	return _nave_parla and not in_silenzio()


## Ferma tutti i suoni (pool, musica, sigla, stinger, fondi e loop sulle sorgenti).
func ferma_tutto() -> void:
	var tutti: Array[Node] = []
	tutti.append_array(_pool_3d)
	tutti.append_array(_pool_2d)
	tutti.append_array(_pool_ui)
	tutti.append_array([_musica, _sigla, _stinger])
	for p in tutti:
		if is_instance_valid(p):
			p.call(&"stop")
			p.remove_meta(&"finto_fino")
	if is_instance_valid(_musica):
		_musica.set_meta(&"ripeti", false)
	for l in _loop:
		if is_instance_valid(l):
			l.ferma()


## Fa partire un player. Senza un'uscita audio vera (driver Dummy) non lo avvia davvero:
## segna solo fino a quando "suonerebbe" (vedi AudioLoop.riproduzione_attiva()).
func _avvia(p: Node) -> void:
	if AudioLoop.riproduzione_attiva():
		p.play()
	else:
		var s: AudioStream = p.get(&"stream")
		p.set_meta(&"finto_fino", _orologio + durata(s))


## Quanto dura uno stream (di uno con le varianti, la più lunga).
static func durata(s: AudioStream) -> float:
	if s is AudioStreamRandomizer:
		var d := 0.0
		for i in (s as AudioStreamRandomizer).streams_count:
			d = maxf(d, durata((s as AudioStreamRandomizer).get_stream(i)))
		return d
	return s.get_length() if s else 0.0


func _finto(p: Node) -> bool:
	return p.has_meta(&"finto_fino") and _orologio < float(p.get_meta(&"finto_fino"))


## La sigla pulita per la schermata del titolo (non posizionale, bus Musica).
func musica_titolo(ripeti := true) -> void:
	_musica.stream = stream_di(&"sigla_pulita")
	_musica.set_meta(&"ripeti", ripeti)
	_musica.volume_db = 0.0
	_avvia(_musica)
	conteggio[&"sigla_pulita"] = int(conteggio.get(&"sigla_pulita", 0)) + 1


## Ferma la musica (titolo, sigla e stinger) con una dissolvenza.
func ferma_musica(dissolvenza := 1.0) -> void:
	for p in [_musica, _sigla, _stinger]:
		if is_instance_valid(p) and p.playing:
			var tw := create_tween()
			tw.tween_property(p, ^"volume_db", -60.0, maxf(dissolvenza, 0.01))
			tw.tween_callback(p.stop)
	if is_instance_valid(_musica):
		_musica.set_meta(&"ripeti", false)


## Abbassa e ferma un suono partito con suona() (per esempio un verso interrotto da quello dopo). Se
## intanto il player è stato ripreso per un altro suono (il pool), lo lascia stare.
func dissolvi(p: Node, secondi := 0.3) -> void:
	if is_instance_valid(p) and p.has_meta(&"finto_fino"):
		# (senza riproduzione, nei test senza schermo: il suono finto finisce subito)
		p.remove_meta(&"finto_fino")
	if not is_instance_valid(p) or not p.get(&"playing"):
		return
	var partito: float = p.get_meta(&"partito", 0.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(p) and float(p.get_meta(&"partito", 0.0)) == partito:
			p.set(&"volume_db", v), float(p.get(&"volume_db")), -60.0, maxf(secondi, 0.01))
	tw.tween_callback(func() -> void:
		if is_instance_valid(p) and float(p.get_meta(&"partito", 0.0)) == partito:
			p.call(&"stop"))


## Il canto di lei che si spegne da solo (regola dell'utente, 15 novembre: «Si ferma di colpo», il canto non si
## tronca mai): in [param secondi] la voce cala di tono fino a [param tono] della velocità e il volume muore (curva
## quadratica, fino a -60 dB), poi il lettore si ferma. Se intanto il lettore è stato ripreso per un altro suono, lo
## lascia stare. Senza riproduzione (i test senza schermo) il suono finto finisce alla fine dello spegnimento.
func spegni_voce(p: Node, secondi := 1.0, tono := 0.89) -> void:
	if not is_instance_valid(p):
		return
	var partito: float = p.get_meta(&"partito", 0.0)
	if p.has_meta(&"finto_fino"):
		p.set_meta(&"finto_fino", minf(float(p.get_meta(&"finto_fino")), _orologio + secondi))
	if not p.get(&"playing") and not p.has_meta(&"finto_fino"):
		return
	var tono0: float = float(p.get(&"pitch_scale"))
	var db0: float = float(p.get(&"volume_db"))
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(p) and float(p.get_meta(&"partito", 0.0)) == partito:
			p.set(&"pitch_scale", tono0 * lerpf(1.0, tono, u))
			p.set(&"volume_db", db0 + linear_to_db(maxf((1.0 - u) * (1.0 - u), 0.001))), 0.0, 1.0, maxf(secondi, 0.01))
	tw.tween_callback(func() -> void:
		if is_instance_valid(p) and float(p.get_meta(&"partito", 0.0)) == partito:
			p.call(&"stop")
			p.remove_meta(&"finto_fino"))


## Un suono di prova per il cursore di un volume (suona anche a gioco in pausa).
func prova_volume(chiave: String) -> void:
	var nome: StringName = {"generale": &"pulsante_premuto", "effetti": &"pulsante_premuto",
		"ambiente": &"nave_tic", "musica": &"sigla_pulita"}.get(chiave, &"ui_clic")
	if nome == &"sigla_pulita":
		if _musica.playing:
			return
		_musica.stream = stream_di(nome)
		_musica.set_meta(&"ripeti", false)
		_musica.volume_db = 0.0
		_avvia(_musica)
		var tw := create_tween()
		tw.tween_interval(2.5)
		tw.tween_property(_musica, ^"volume_db", -50.0, 0.8)
		tw.tween_callback(_musica.stop)
		return
	var p := _prendi_2d(true)
	p.stream = stream_di(nome)
	p.bus = taratura(nome)[0]
	p.volume_db = float(taratura(nome)[1])
	p.pitch_scale = 1.0
	_avvia(p)


func volume(chiave: String) -> float:
	return float(volumi.get(chiave, PREDEFINITI.get(chiave, 1.0)))


## Cambia un volume (0..1: generale, musica, ambiente, effetti), lo applica e lo salva.
func imposta_volume(chiave: String, valore: float) -> void:
	if not PREDEFINITI.has(chiave):
		push_warning("Audio: volume sconosciuto \"%s\"" % chiave)
		return
	valore = clampf(valore, 0.0, 1.0)
	if is_equal_approx(volume(chiave), valore):
		return
	volumi[chiave] = valore
	_applica_volumi()
	volume_cambiato.emit(chiave, valore)
	_salvataggio_pendente = 0.6


func ripristina_volumi() -> void:
	for k in PREDEFINITI:
		volumi[k] = PREDEFINITI[k]
		volume_cambiato.emit(k, PREDEFINITI[k])
	imposta_ascolto(&"cuffie", false)
	_applica_volumi()
	_salvataggio_pendente = 0.3


func carica_impostazioni() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(percorso_impostazioni) == OK:
		for k in PREDEFINITI:
			var v: Variant = cfg.get_value(SEZIONE, k, PREDEFINITI[k])
			if v is float or v is int:
				volumi[k] = clampf(float(v), 0.0, 1.0)
		imposta_ascolto(StringName(cfg.get_value(SEZIONE, "ascolto", "cuffie")), bool(cfg.get_value(SEZIONE, "colpi_attenuati", false)))
		_salvataggio_pendente = -1.0
		if int(cfg.get_value(SEZIONE, "versione", 1)) < VERSIONE_VOLUMI:
			volumi["generale"] = PREDEFINITI["generale"]
			_salvataggio_pendente = 0.3
	_applica_volumi()


func salva_impostazioni() -> void:
	_salvataggio_pendente = -1.0
	if not salva_su_disco:
		return
	var cfg := ConfigFile.new()
	cfg.load(percorso_impostazioni)  # tiene le altre sezioni (grafica...)
	for k in PREDEFINITI:
		cfg.set_value(SEZIONE, k, volume(k))
	cfg.set_value(SEZIONE, "versione", VERSIONE_VOLUMI)
	cfg.set_value(SEZIONE, "ascolto", String(ascolto))
	cfg.set_value(SEZIONE, "colpi_attenuati", colpi_attenuati)
	cfg.save(percorso_impostazioni)


## Tutti i suoni del Catalogo chiesti al thread all'avvio (250 file; misure di mascotte del 10 novembre: +45,7 MB al
## titolo, 353 contro 307 MB, e circa +8 MB in gioco, dove molti si caricavano comunque): stream_di li trova già caricati e
## non li carica sul thread principale mentre si gioca (sonda dei load del 9 novembre: 35 ogg al primo uso, piccoli a
## disco caldo ma da disco freddo possono fare uno scatto). Coi caricamenti del gioco (Game.carica_in_thread), così
## all'uscita si aspettano anche loro.
var _precaricati := {}


func _precarica_suoni() -> void:
	var game := get_tree().root.get_node_or_null(^"Game")
	if game == null or not game.has_method(&"carica_in_thread"):
		return
	for nome in Catalogo.SUONI:
		for p in Catalogo.SUONI[nome]:
			var percorso := String(p)
			# (anche quelli già in cache: se poi nessuno li tiene escono dalla cache, come i tuoni lontani)
			if _precaricati.has(percorso) or not ResourceLoader.exists(percorso):
				continue
			if game.call(&"carica_in_thread", percorso) == OK:
				_precaricati[percorso] = true


## Lo stream [param p]: dal thread se l'aveva chiesto [method _precarica_suoni] (se è ancora in corso aspetta, come
## farebbe load), se no load.
func _prendi(p: String) -> Resource:
	if _precaricati.has(p):
		_precaricati.erase(p)
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var r := ResourceLoader.load_threaded_get(p)
			if r:
				return r
	return load(p)


## Vero se i suoni chiesti all'avvio sono tutti caricati (per i test).
func suoni_pronti() -> bool:
	for p in _precaricati:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## Lo stream di un suono (con le varianti, se ce ne sono più di una). null se non esiste.
func stream_di(nome: StringName) -> AudioStream:
	if _stream_cache.has(nome):
		return _stream_cache[nome]
	var percorsi: Array = Catalogo.SUONI.get(nome, [])
	if percorsi.is_empty():
		push_warning("Audio: suono sconosciuto \"%s\"" % nome)
		_stream_cache[nome] = null
		return null
	var streams: Array[AudioStream] = []
	for p in percorsi:
		var s := _prendi(p) as AudioStream
		if s:
			if String(nome).ends_with("_loop") and s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			streams.append(s)
	var risultato: AudioStream = null
	if streams.size() == 1:
		risultato = streams[0]
	elif streams.size() > 1:
		var r := AudioStreamRandomizer.new()
		r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		r.random_pitch = 1.0
		r.random_volume_offset_db = 0.0
		for i in streams.size():
			r.add_stream(i, streams[i])
		risultato = r
	_stream_cache[nome] = risultato
	return risultato


## [bus, volume dB, unit_size, max_distance, variazione di tono] per un suono.
func taratura(nome: StringName) -> Array:
	if TARATURA.has(nome):
		return TARATURA[nome]
	var percorsi: Array = Catalogo.SUONI.get(nome, [])
	if not percorsi.is_empty():
		var cartella: String = String(percorsi[0]).get_base_dir().get_file()
		if PER_CARTELLA.has(cartella):
			return PER_CARTELLA[cartella]
	return [BUS_EFFETTI, 0.0, 0.0, 0.0, 0.0]


## Crea un loop 3D (figlio di [param su]) con la taratura di LOOP_3D.
func crea_loop(nome: StringName, su: Node, bus := BUS_EFFETTI) -> AudioLoop:
	var stream := stream_di(nome)
	if stream == null or su == null:
		return null
	var t: Array = LOOP_3D.get(nome, [0.0, 3.0, 30.0])
	var l := AudioLoop.new()
	l.prepara(stream, bus_di(nome, bus), true, t[1], t[2])
	l.volume_db_base = t[0]
	l.nome = nome
	if stanze:
		l.partito.connect(func() -> void: stanze.segui(l.player, t[1]))
	su.add_child(l)
	_tieni(l)
	return l


## Crea un loop non posizionale (suoni del giocatore), figlio di [param su].
func crea_loop_2d(nome: StringName, su: Node, volume_db := 0.0, bus := BUS_EFFETTI) -> AudioLoop:
	var stream := stream_di(nome)
	if stream == null or su == null:
		return null
	var l := AudioLoop.new()
	l.prepara(stream, bus_di(nome, bus), false)
	l.volume_db_base = volume_db
	su.add_child(l)
	_tieni(l)
	return l


func _tieni(l: AudioLoop) -> void:
	var i := 0
	while i < _loop.size():
		if is_instance_valid(_loop[i]):
			i += 1
		else:
			_loop.remove_at(i)
	_loop.append(l)


func ascoltatore() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.is_inside_tree():
		_ultimo_ascoltatore = cam.global_position
	elif is_instance_valid(_giocatore) and _giocatore.is_inside_tree():
		_ultimo_ascoltatore = _giocatore.global_position
	return _ultimo_ascoltatore


func registra(tipo: String) -> void:
	collegati[tipo] = int(collegati.get(tipo, 0)) + 1


# =============================================================================================
# Bus, pool, fondi
# =============================================================================================

func _crea_bus() -> void:
	_assicura_bus(BUS_MONDO, &"Master")
	_assicura_bus(BUS_MUSICA, BUS_MONDO)
	_assicura_bus(BUS_AMBIENTE, BUS_MONDO)
	_assicura_bus(BUS_EFFETTI, BUS_MONDO)
	_assicura_bus(BUS_INTERFACCIA, &"Master")
	# riverbero della sala piastrellata (lungo) sugli effetti
	var ie := AudioServer.get_bus_index(BUS_EFFETTI)
	if _effetto(ie, "AudioEffectReverb") == null:
		var r := AudioEffectReverb.new()
		r.room_size = 0.86
		r.damping = 0.35
		r.spread = 0.85
		r.hipass = 0.12
		r.dry = 1.0
		r.wet = 0.26
		r.predelay_msec = 45.0
		r.predelay_feedback = 0.3
		AudioServer.add_bus_effect(ie, r)
	# passa-basso per sott'acqua e pausa
	var im := AudioServer.get_bus_index(BUS_MONDO)
	_lpf = _effetto(im, "AudioEffectLowPassFilter") as AudioEffectLowPassFilter
	if _lpf == null:
		_lpf = AudioEffectLowPassFilter.new()
		_lpf.cutoff_hz = 20000.0
		_lpf.resonance = 0.5
		AudioServer.add_bus_effect(im, _lpf)
	AudioServer.set_bus_effect_enabled(im, _indice_effetto(im, _lpf), false)
	# limitatore sul generale: tanti suoni insieme non saturano
	if _effetto(0, "AudioEffectHardLimiter") == null and ClassDB.class_exists(&"AudioEffectHardLimiter"):
		var l: AudioEffect = ClassDB.instantiate(&"AudioEffectHardLimiter")
		l.set(&"ceiling_db", -0.5)
		AudioServer.add_bus_effect(0, l)


func _assicura_bus(nome: StringName, manda_a: StringName) -> void:
	var i := AudioServer.get_bus_index(nome)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nome)
		AudioServer.set_bus_send(i, manda_a)


func _effetto(bus: int, classe: String) -> AudioEffect:
	for k in AudioServer.get_bus_effect_count(bus):
		var e := AudioServer.get_bus_effect(bus, k)
		if e and e.is_class(classe):
			return e
	return null


func _indice_effetto(bus: int, e: AudioEffect) -> int:
	for k in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, k) == e:
			return k
	return -1


func _applica_volumi() -> void:
	for k in BUS_DEL_VOLUME:
		var i := AudioServer.get_bus_index(BUS_DEL_VOLUME[k])
		if i < 0:
			continue
		var v := volume(k)
		AudioServer.set_bus_mute(i, v <= 0.001)
		var db := linear_to_db(maxf(v, 0.001)) + float(_offset.get(BUS_DEL_VOLUME[k], 0.0))
		if k == "ambiente":
			db += minf(_silenzio_ora, _fondi_ora)
		if k == "generale":
			# (cursore quadratico: a metà corsa è a metà del volume che si sente)
			db += (ABBASSAMENTO_GENERALE_DB + linear_to_db(maxf(v, 0.001))) if missaggio or nuovo else ABBASSAMENTO_VECCHIO_DB
		AudioServer.set_bus_volume_db(i, db)
	var iu := AudioServer.get_bus_index(BUS_INTERFACCIA)
	if iu >= 0:
		AudioServer.set_bus_mute(iu, volume("effetti") <= 0.001)
		AudioServer.set_bus_volume_db(iu, linear_to_db(maxf(volume("effetti"), 0.001)))
	if missaggio:
		for b in Missaggio.COME_EFFETTI:
			var ib := AudioServer.get_bus_index(b)
			AudioServer.set_bus_mute(ib, volume("effetti") <= 0.001)
			AudioServer.set_bus_volume_db(ib, linear_to_db(maxf(volume("effetti"), 0.001)))


func _crea_pool() -> void:
	for i in LETTORI_3D:
		var p := AudioStreamPlayer3D.new()
		p.name = "Pool3D_%d" % i
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.max_db = 0.0
		p.attenuation_filter_cutoff_hz = 6000.0
		p.attenuation_filter_db = -20.0
		add_child(p)
		_pool_3d.append(p)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.name = "Pool2D_%d" % i
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_pool_2d.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "PoolUI_%d" % i
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_pool_ui.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.name = "Musica"
	_musica.bus = BUS_MUSICA
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	_musica.finished.connect(func():
		if _musica.get_meta(&"ripeti", false):
			_musica.play())
	add_child(_musica)
	_stinger = AudioStreamPlayer.new()
	_stinger.name = "Stinger"
	_stinger.bus = BUS_MUSICA
	_stinger.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stinger)


## Un lettore libero; se non ce ne sono, si ruba il meno prezioso (Missaggio.PRIORITA: lei, i bambini e il tuo corpo per
## ultimi), e fra quelli il più vecchio.
func _prendi_3d(priorita := 1) -> AudioStreamPlayer3D:
	var p := _libero(_pool_3d, priorita, true) as AudioStreamPlayer3D
	p.remove_meta(&"segue")
	return p


func _prendi_2d(ui: bool, priorita := 1) -> AudioStreamPlayer:
	return _libero(_pool_ui if ui else _pool_2d, priorita, false) as AudioStreamPlayer


func _libero(pool: Array, priorita: int, tre_d: bool) -> Node:
	var scelto: Node = null
	var peggio := INF
	for p: Node in pool:
		if not p.get(&"playing") and not _finto(p) and not (tre_d and p.has_meta(&"segue")):
			scelto = p
			break
		var voto := float(p.get_meta(&"priorita", 1)) * 1.0e6 + float(p.get_meta(&"partito", 0.0))
		if voto < peggio:
			peggio = voto
			scelto = p
	if scelto.get(&"playing"):
		scelto.call(&"stop")
	scelto.remove_meta(&"finto_fino")
	scelto.set_meta(&"partito", _orologio)
	scelto.set_meta(&"priorita", priorita)
	return scelto


func _crea_fondi() -> void:
	for nome in FONDI:
		var s := stream_di(nome)
		if s == null:
			continue
		if nascosta and nome == Nascosta.PIOGGIA:
			s = nascosta.pioggia_e_canto(s, stream_di(Nascosta.CANTO))
		var l := AudioLoop.new()
		l.prepara(s, bus_di(nome, BUS_AMBIENTE), false)
		l.name = "Fondo_" + String(nome)
		l.volume_db_base = FONDI[nome]
		l.dall_inizio = nascosta != null and nome == Nascosta.PIOGGIA
		l.rapidita_volume = 1.4 if nome == &"nave_loop" else 2.5
		add_child(l)
		_fondi[nome] = l
		_tieni(l)


# =============================================================================================
# Ciclo
# =============================================================================================

func _process(delta: float) -> void:
	_orologio += delta
	_tempo_scena += delta
	var scena := get_tree().current_scene
	if scena != _scena:
		_scena = scena
		_su_scena_cambiata()
	if not _da_esaminare.is_empty():
		var lista := _da_esaminare
		_da_esaminare = []
		# al più ESAMINA_MS per fotogramma: il resto al fotogramma dopo, nello stesso ordine (una zona appena entrata
		# porta 7.000 nodi insieme, 15-23 ms in un fotogramma, sonda del tunnel del 9 novembre)
		var t0 := Time.get_ticks_usec()
		var k := 0
		# (Variant: un nodo aggiunto e liberato nello stesso fotogramma, per esempio un menu aperto e chiuso subito, in una
		# variabile Node poteva dare «previously freed» e saltare il resto della lista e del fotogramma)
		while k < lista.size():
			var n: Variant = lista[k]
			k += 1
			if is_instance_valid(n) and (n as Node).is_inside_tree():
				_esamina(n)
			if k % 64 == 0 and Time.get_ticks_usec() - t0 > ESAMINA_MS * 1000.0:
				break
		if k < lista.size():
			var resto := lista.slice(k)
			resto.append_array(_da_esaminare)
			_da_esaminare = resto
	var i := 0
	while i < _attivi.size():
		var a = _attivi[i]
		if a.aggiorna(self, delta):
			i += 1
		else:
			_attivi.remove_at(i)
	if stanze:
		stanze.aggiorna(delta)
		nascosta.aggiorna(delta)
	_aggiorna_fondi()
	_aggiorna_bus(delta)
	if respiro and not get_tree().paused:
		respiro.aggiorna(delta)
		acqua.aggiorna(delta)
		corpo.aggiorna(delta)
		orchestra.aggiorna(delta)
		bimbi.aggiorna(delta)
		corsa.aggiorna(delta)
	_aggiorna_eventi(delta)
	_ui_cursore_t = maxf(0.0, _ui_cursore_t - delta)
	if _salvataggio_pendente > 0.0:
		_salvataggio_pendente -= delta
		if _salvataggio_pendente <= 0.0:
			salva_impostazioni()


func _su_scena_cambiata() -> void:
	_tempo_scena = 0.0
	if stanze and _scena:
		if _scena.scene_file_path.contains("menu_principale"):
			stanze.entra(&"menu")
		else:
			stanze.esci()
	_tempesta = null
	_bagnato_scena = false
	_prossimo_evento = {
		"gemito": randf_range(12.0, 25.0), "scricchiolio": randf_range(6.0, 14.0),
		"tic": randf_range(9.0, 20.0), "colpo": randf_range(40.0, 80.0),
		"sirena": randf_range(70.0, 120.0)}
	if is_instance_valid(_sigla) and not _sigla.is_inside_tree():
		_sigla = null


func _aggiorna_fondi() -> void:
	var c_e_giocatore := is_instance_valid(_giocatore) and _giocatore.is_inside_tree()
	var tempesta := is_instance_valid(_tempesta) and _tempesta.is_inside_tree()
	var v := {&"pioggia_cupola_loop": 0.0, &"vento_loop": 0.0, &"nave_loop": 0.0, &"sottacqua_loop": 0.0}
	if c_e_giocatore:
		v[&"nave_loop"] = 1.0
		v[&"pioggia_cupola_loop"] = 1.0 if tempesta else 0.22
		v[&"vento_loop"] = 1.0 if tempesta else 0.3
	if stanze and stanze.attive:
		# quanta tempesta arriva qui: piena sotto la cupola, un filo sotto la porta negli interni, niente sotto coperta
		var arriva := pow(stanze.cielo, 1.3) if tempesta or stanze.nome == &"menu" else 0.0
		arriva *= db_to_linear(float(stanze.stanza.get("pioggia", 0.0)))
		if not c_e_giocatore and stanze.nome != &"menu":
			arriva = 0.0
		v[&"pioggia_cupola_loop"] = arriva * db_to_linear(raffica(0.0)) if arriva > 0.002 else 0.0
		v[&"vento_loop"] = arriva * 0.8 * db_to_linear(raffica(2.5)) if arriva > 0.002 else 0.0
		v[&"nave_loop"] = db_to_linear(float(stanze.stanza.get("nave", 0.0))) if c_e_giocatore else 0.0
	if sott_acqua:
		v[&"sottacqua_loop"] = 1.0
		v[&"pioggia_cupola_loop"] *= 0.4
		v[&"vento_loop"] *= 0.3
	for k in v:
		if _fondi.has(k):
			(_fondi[k] as AudioLoop).volume = v[k]


## La tempesta respira con la nave: raffiche a ogni rollio (10,7 s) dentro onde più lunghe (53 s), con bonacce in cui si
## sente quanto è grande la sala. In dB, da -15 a 0; [param prima] secondi di anticipo (il vento arriva prima dell'acqua).
## Il canto nascosto sta nello stesso lettore della pioggia: sale e scende con lei, e resta coperto.
func raffica(prima: float) -> float:
	var nave := get_node_or_null(^"/root/Nave")
	if nave == null or not bool(nave.get(&"attiva")):
		return 0.0
	var t: float = float(nave.get(&"tempo")) + prima
	var lunga := 0.5 + 0.5 * sin(TAU * t / 53.0 - 0.9)
	var corta := 0.5 + 0.5 * sin(TAU * t / 10.7 - 0.6)
	var q := clampf(lunga * 0.62 + corta * 0.38, 0.0, 1.0)
	return lerpf(-15.0, 0.0, smoothstep(0.12, 0.88, q)) - lerpf(3.0, 0.0, clampf(float(nave.get(&"forza")) / 0.4, 0.0, 1.0))


func _aggiorna_bus(delta: float) -> void:
	var pausa := get_tree().paused
	var taglio := 20000.0
	var amb := 0.0
	var eff := 0.0
	if sott_acqua:
		taglio = 600.0
		amb -= 3.0
	if pausa:
		taglio = minf(taglio, 900.0)
		amb -= 5.0
	if _morte:
		amb -= 12.0
		eff -= 14.0
	if missaggio:
		taglio = minf(taglio, minf(missaggio.taglio(), copioni.taglio()))
	var k := 1.0 - exp(-4.0 * delta)
	_lpf_attuale = exp(lerpf(log(_lpf_attuale), log(taglio), 1.0 - exp(-(10.0 if pausa else (30.0 if copioni and copioni.taglio() < 19000.0 else 5.0)) * delta)))
	var im := AudioServer.get_bus_index(BUS_MONDO)
	if _lpf and im >= 0:
		_lpf.cutoff_hz = _lpf_attuale
		AudioServer.set_bus_effect_enabled(im, _indice_effetto(im, _lpf), _lpf_attuale < 19000.0)
	if missaggio:
		missaggio.quadro(&"sottacqua", 0.2, sott_acqua)
		missaggio.quadro(&"pausa", 0.15, pausa)
		missaggio.quadro(&"morte", 0.4, _morte)
		missaggio.aggiorna(delta, pausa)
		return
	var cambiato := false
	# il silenzio: giù in SILENZIO_ATTACCO secondi (la sfumatura qui sotto ce ne metterebbe più di mezzo), su piano
	if not pausa:
		_silenzio_t = maxf(0.0, _silenzio_t - delta)
	if not pausa and not is_equal_approx(_fondi_ora, _fondi_db):
		_fondi_ora = move_toward(_fondi_ora, _fondi_db, FONDI_DB_AL_SECONDO * delta)
		cambiato = true
	var meta := _silenzio_db if _silenzio_t > 0.0 else 0.0
	if not is_equal_approx(_silenzio_ora, meta):
		var fondo := maxf(absf(_silenzio_db), 1.0)
		_silenzio_ora = move_toward(_silenzio_ora, meta, fondo * delta / (SILENZIO_ATTACCO if meta < _silenzio_ora else SILENZIO_RITORNO))
		cambiato = true
	for bus in [[BUS_AMBIENTE, amb], [BUS_EFFETTI, eff]]:
		var vecchio: float = _offset[bus[0]]
		var nuovo := lerpf(vecchio, bus[1], k)
		if absf(nuovo - vecchio) > 0.01:
			_offset[bus[0]] = nuovo
			cambiato = true
	if cambiato:
		_applica_volumi()


func _aggiorna_eventi(delta: float) -> void:
	if in_silenzio() or (respiro and respiro.attivo):
		return
	if not eventi_casuali or _morte or not is_instance_valid(_giocatore) or get_tree().paused:
		return
	if nave_al_rollio:
		_nave_che_rolla(delta)
		return
	for chiave in _prossimo_evento.keys():
		_prossimo_evento[chiave] -= delta
		if _prossimo_evento[chiave] > 0.0:
			continue
		var centro := ascoltatore()
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		match chiave:
			"gemito":
				suona(&"nave_gemito", centro + dir * randf_range(12.0, 22.0) + Vector3.UP * randf_range(2.0, 9.0))
				_prossimo_evento[chiave] = randf_range(16.0, 34.0)
			"scricchiolio":
				suona(&"nave_scricchiolio", centro + dir * randf_range(8.0, 18.0) + Vector3.UP * randf_range(3.0, 10.0))
				_prossimo_evento[chiave] = randf_range(9.0, 22.0)
			"tic":
				suona(&"nave_tic", centro + dir * randf_range(6.0, 16.0) + Vector3.UP * randf_range(4.0, 11.0))
				_prossimo_evento[chiave] = randf_range(12.0, 30.0)
			"colpo":
				suona(&"nave_colpo_lontano", centro + dir * randf_range(25.0, 40.0) + Vector3.DOWN * 3.0)
				_prossimo_evento[chiave] = randf_range(55.0, 110.0)
			"sirena":
				suona(&"sirena_lontana")
				_prossimo_evento[chiave] = randf_range(110.0, 200.0)


## La nave parla quando ha un motivo: arrivata in fondo al rollio il metallo si carica da quella parte.
func _nave_che_rolla(delta: float) -> void:
	for k in ["gemito", "sirena"]:
		_prossimo_evento[k] = float(_prossimo_evento.get(k, 14.0)) - delta
	if _nave_viva == null:
		_nave_viva = get_node_or_null(^"/root/Nave")
		if _nave_viva and _nave_viva.has_signal(&"estremo"):
			_nave_viva.connect(&"estremo", func(lato: int, _u: float): if eventi_casuali and nave_al_rollio: _all_estremo(lato))
	if _nave_viva and bool(_nave_viva.get(&"attiva")):
		return
	_rollio_t += delta
	if _rollio_t >= ROLLIO_PERIODO * 0.5:
		_rollio_t = 0.0
		_rollio_lato = -_rollio_lato
		_all_estremo(_rollio_lato)


## In fondo al rollio: [param lato] è -1 o 1 (i fianchi della nave, l'asse X del mondo).
func _all_estremo(lato: float) -> void:
	if not eventi_casuali or not nave_al_rollio or _morte or not is_instance_valid(_giocatore) or get_tree().paused \
			or not nave_parla() or float(_prossimo_evento.get("gemito", 0.0)) > 0.0:
		return
	_prossimo_evento["gemito"] = randf_range(14.0, 30.0)
	if float(_prossimo_evento.get("sirena", 1.0)) <= 0.0:
		_prossimo_evento["sirena"] = randf_range(240.0, 420.0)
		suona(&"sirena_lontana")
		return
	var verso := Vector3(signf(lato), 0.0, randf_range(-0.7, 0.7)).normalized()
	var tiro := randf()
	if tiro < 0.45:
		suona(&"nave_scricchiolio", ascoltatore() + verso * randf_range(8.0, 18.0) + Vector3.UP * randf_range(3.0, 10.0))
	elif tiro < 0.8:
		suona(&"nave_gemito", ascoltatore() + verso * randf_range(12.0, 22.0) + Vector3.UP * randf_range(2.0, 9.0))
	elif tiro < 0.92:
		suona(&"nave_tic", ascoltatore() + verso * randf_range(6.0, 16.0) + Vector3.UP * randf_range(4.0, 11.0))
	else:
		suona(&"nave_colpo_lontano", ascoltatore() + verso * randf_range(25.0, 40.0) + Vector3.DOWN * 3.0)


# =============================================================================================
# Collegamenti con la scena
# =============================================================================================

func _su_nodo_aggiunto(n: Node) -> void:
	_da_esaminare.append(n)


func _esamina_albero(radice: Node) -> void:
	_esamina(radice)
	for c in radice.get_children():
		_esamina_albero(c)


func _collega_autoload() -> void:
	var gs := get_node_or_null(^"/root/GameState")
	if gs:
		if gs.has_signal(&"player_died") and not gs.is_connected(&"player_died", _su_morte):
			gs.connect(&"player_died", _su_morte)
		if gs.has_signal(&"player_respawned") and not gs.is_connected(&"player_respawned", _su_ripartenza):
			gs.connect(&"player_respawned", _su_ripartenza)
		registra("GameState")
	var g := get_node_or_null(^"/root/Game")
	if g and g.has_signal(&"paused_changed") and not g.is_connected(&"paused_changed", _su_pausa):
		g.connect(&"paused_changed", _su_pausa)
		registra("Game")


## Il nome della classe (class_name) del nodo o della prima classe base che lo ha.
static func classe_di(n: Node) -> String:
	var s: Script = n.get_script()
	while s:
		var g := String(s.get_global_name())
		if g != "":
			return g
		s = s.get_base_script()
	return ""


func _esamina(n: Node) -> void:
	if n == self or n.has_meta(&"_audio"):
		return
	var classe := classe_di(n)
	var fatto := true
	match classe:
		"Tempesta": _collega_tempesta(n)
		"Neon": _collega_neon(n)
		"LuceEmergenza": _collega_emergenza(n)
		"Gocce": _collega_gocce(n)
		"Torcia": _collega_torcia(n)
		"UnderwaterEffect": _collega_sottacqua(n)
		"WaterDripEmitter": _attivi.append(Gocciolatoio.new(self, n))
		"WaterInlet": _attivi.append(Bocchetta.new(self, n))
		"SlideWater": _attivi.append(Scivolo.new(self, n))
		"WetSurfaceConverter": _bagnato_scena = true
		"Player": _collega_giocatore(n)
		"WaterPack": _attivi.append(Zaino.new(self, n))
		"WaterButton": _collega_pulsante(n)
		"Turbine": _attivi.append(Turbina.new(self, n))
		"PoweredDoor": _attivi.append(Porta.new(self, n))
		"HingedHatch": _collega_portello(n)
		"PiscinaOnde": _attivi.append(AudioPiscina.new(self, n))
		"Medusine": _attivi.append(AudioMedusine.new(self, n))
		"PortoneTorre": _collega_portone_torre(n)
		"WaterTank": _attivi.append(Vasca.new(self, n))
		"FlickerLight": _attivi.append(Lampada.new(self, n))
		"MedusaStatue", "MedusaAffacciata":
			_attivi.append(Statua.new(self, n))
			if acqua and n is Node3D:
				acqua.aggiungi_statua(n)
		"KidSighting": _collega_bambini(n)
		"Bambino": _collega_passi_bambino(n)
		"PackPickup": _collega_zaino_raccolto(n)
		"PolaroidPhoto", "Collectible": _collega_collezionabile(n)
		"DeathSequence": _collega_sequenza_morte(n)
		"MenuOpzioni": _inietta_menu(n)
		"MonitorCrt": _attivi.append(AudioMonitor.new(self, n))
		"Paratia": _attivi.append(AudioParatia.new(self, n))
		"LeiSbuca": _attivi.append(AudioLei.new(self, n))
		"ObloLei": canto_prima.obli.append(n)
		_:
			fatto = _esamina_senza_classe(n)
	if fatto:
		n.set_meta(&"_audio", true)
		if classe != "":
			registra(classe)


func _esamina_senza_classe(n: Node) -> bool:
	# la scena della sala: il pulsante della sigla e la statua
	if n == get_tree().current_scene and (&"jingle_button" in n):
		var b = n.get(&"jingle_button")
		if b is Node and (b as Node).has_signal(&"pressed"):
			var statua = n.get(&"statue")
			(b as Node).connect(&"pressed", func():
				if is_instance_valid(b):
					suona_sigla(b, statua if is_instance_valid(statua) else null))
			registra("sigla")
			return true
	# luci importate dal GLB della sala
	if n is SpotLight3D and String(n.name).begins_with("luce_neon"):
		_neon_vicini.aggiungi(n)
		registra("luci_neon")
		return true
	if n is OmniLight3D and String(n.name).begins_with("luce_emergenza"):
		_emergenza_vicine.aggiungi(n)
		registra("luci_emergenza")
		return true
	# il visore delle Polaroid (senza class_name)
	var s: Script = n.get_script()
	if s and s.resource_path.ends_with("photo_viewer.gd"):
		n.tree_exiting.connect(func(): suona(&"polaroid_chiudi"))
		registra("visore_polaroid")
		return true
	if suoni_interfaccia and n is Control:
		return _collega_controllo(n)
	return false


func _collega_controllo(n: Control) -> bool:
	if n.has_meta(&"suono_suo"):       # (le voci del titolo suonano d'acqua, MenuScena.goccia)
		return true
	if n is OptionButton:
		(n as OptionButton).item_selected.connect(func(_i): suona(&"ui_scatto"))
		(n as OptionButton).pressed.connect(func(): suona(&"ui_clic"))
		return true
	if n is BaseButton:
		var b := n as BaseButton
		if b.toggle_mode:
			b.toggled.connect(func(_v): suona(&"ui_scatto"))
		else:
			b.pressed.connect(func(): suona(&"ui_clic"))
		return true
	if n is Slider:
		(n as Slider).value_changed.connect(func(_v):
			if _ui_cursore_t <= 0.0 and (n as Slider).is_visible_in_tree():
				_ui_cursore_t = 0.05
				suona(&"ui_cursore"))
		return true
	return false


# --- addon grafica --------------------------------------------------------------------------

func _collega_tempesta(n: Node) -> void:
	_tempesta = n
	n.connect(&"tuono", func(intensita: float, distanza_km: float):
		_tuona(intensita, distanza_km))


## Il tuono pesa quanto cielo c'è: sotto la cupola è intero, sotto coperta solo un colpo nello scafo.
func _tuona(intensita: float, distanza_km: float) -> void:
	var nome := &"tuono_vicino" if distanza_km < 1.3 else &"tuono_lontano"
	var db := linear_to_db(clampf(intensita, 0.12, 1.4))
	if stanze and stanze.attive and stanze.nome != &"":
		var c: float = stanze.cielo
		if c < 0.3:
			var osso := respiro._scegli_osso()
			if osso != Vector3.INF and distanza_km < 2.5:
				suona(&"nave_colpo_lontano", osso, db - 6.0)
			if c < 0.02:
				return
		db += linear_to_db(clampf(c, 0.03, 1.0)) * 0.7
	suona(nome, null, db)


func _collega_neon(n: Node) -> void:
	var l := crea_loop(&"neon_ronzio_loop", n)
	n.connect(&"acceso_cambiato", func(_acceso: bool):
		suona_limitato("neon%d" % n.get_instance_id(), 0.12, &"neon_clic", n.global_position))
	n.connect(&"scintilla", func(): suona(&"neon_scintilla", (n as Node3D).global_position))
	_attivi.append(Funzione.new(n, func(_d: float):
		if l:
			l.volume = clampf(float(n.get(&"livello")), 0.0, 1.0), [l]))


func _collega_emergenza(n: Node) -> void:
	var ronzio := crea_loop(&"emergenza_ronzio_loop", n)
	var giro := crea_loop(&"emergenza_rotante_loop", n)
	var omni: OmniLight3D = null
	for c in n.get_children():
		if c is OmniLight3D:
			omni = c
	var energia := float(n.get(&"energia"))
	_attivi.append(Funzione.new(n, func(_d: float):
		var modo := int(n.get(&"modalita"))
		var acceso := modo != 3  # SPENTA
		var liv := 1.0
		if modo == 1 and omni and energia > 0.0:   # PULSANTE: segue la luce
			liv = clampf(omni.light_energy / energia, 0.0, 1.0)
		if ronzio:
			ronzio.volume = (0.35 + 0.65 * liv) if acceso else 0.0
		if giro:
			giro.volume = 1.0 if modo == 2 else 0.0, [omni, ronzio, giro]))


func _collega_gocce(n: Node) -> void:
	n.connect(&"goccia_caduta", func(pos: Vector3):
		if acqua == null or not acqua.goccia(pos):
			suona(_nome_goccia(pos), pos))


func _nome_goccia(pos: Vector3) -> StringName:
	var wm := get_node_or_null(^"/root/WaterManager")
	if wm and wm.has_method(&"get_body_at"):
		var b = wm.call(&"get_body_at", pos, 0.05)
		if b and not b.call(&"is_empty") and float(b.get(&"level")) >= pos.y - 0.1:
			return &"goccia_acqua"
	if pavimento_bagnato or _bagnato_scena:
		return &"goccia_acqua" if randf() < 0.55 else &"goccia_pavimento"
	return &"goccia_pavimento"


func _collega_torcia(n: Node) -> void:
	n.connect(&"accesa_cambiata", func(accesa: bool): suona(&"torcia_accesa" if accesa else &"torcia_spenta"))


# --- addon acqua -----------------------------------------------------------------------------

func _collega_sottacqua(n: Node) -> void:
	n.connect(&"entered_water", func():
		sott_acqua = true
		suona(&"tuffo"))
	n.connect(&"exited_water", func():
		sott_acqua = false
		suona(&"riemersione"))
	_attivi.append(Funzione.new(n, func(_d: float):
		sott_acqua = bool(n.get(&"is_underwater"))))


# --- giocatore e meccanismi ----------------------------------------------------------------

func _collega_giocatore(n: Node) -> void:
	_giocatore = n as Node3D
	_morte = false
	n.connect(&"footstep", func(superficie: StringName, bagnato: bool, intensita: float):
		var v := clampf(0.35 + 0.5 * intensita, 0.3, 1.25)
		if corpo:
			corpo.passo(superficie, bagnato, v)
		else:
			suona(_nome_passo(superficie, bagnato), null, linear_to_db(v)))
	n.connect(&"landed", func(superficie: StringName, bagnato: bool, velocita: float):
		var nome := String(corpo.base_di(superficie, bagnato) if corpo else _nome_passo(superficie, bagnato)).replace("passo_", "atterraggio_")
		if nome == "atterraggio_scala":
			nome = "atterraggio_metallo"
		if superficie == &"scivolo":
			nome = "atterraggio_scivolo"   # (la suola nuova dice «bagnato»: il tonfo sulla plastica è suo)
		suona(StringName(nome), null, linear_to_db(clampf(velocita / 8.0, 0.35, 1.2)))
		_sciabordio(clampf(velocita / 6.0, 0.3, 1.0)))
	n.connect(&"jumped", func():
		suona(&"salto")
		_sciabordio(0.5))
	# Sullo scivolo (sala della torre): il fruscio dell'acqua sotto di te, più forte e più acuto
	# quanto più vai veloce.
	if n.has_signal(&"slide_changed"):
		var scivolo := crea_loop_2d(&"scivolo_loop", n, 0.0)
		if scivolo:
			scivolo.rapidita_volume = 10.0
			_attivi.append(Funzione.new(n, func(_d: float):
				var v: float = n.call(&"get_slide_speed")
				scivolo.volume = clampf(0.25 + v / 14.0, 0.0, 1.1) if bool(n.get(&"is_sliding")) else 0.0
				scivolo.tono = clampf(0.8 + v * 0.025, 0.8, 1.35), [scivolo]))


func _nome_passo(superficie: StringName, bagnato: bool) -> StringName:
	if scalzo and superficie not in [&"acqua", &"scala", &"scivolo"]:
		return &"passo_scalzo"
	match superficie:
		&"acqua":
			return &"passo_acqua"
		&"scala":
			return &"passo_scala"
		&"metallo", &"lamiera", &"grata":
			return &"passo_metallo"
		&"scivolo":
			return &"passo_scivolo"
	if bagnato or pavimento_bagnato or _bagnato_scena:
		return &"passo_bagnato"
	return &"passo_piastrelle"


## Lo sciabordio dell'acqua nel serbatoio dello zaino (più forte se è mezzo pieno).
func _sciabordio(forza: float) -> void:
	if not is_instance_valid(_giocatore):
		return
	var pack = _giocatore.get(&"water_pack")
	if pack == null or not bool(pack.get(&"equipped")):
		return
	var cap := maxf(float(pack.get(&"tank_capacity")), 0.001)
	var pieno := float(pack.get(&"tank_amount")) / cap
	if pieno < 0.05:
		return
	var v := forza * (1.0 - absf(pieno - 0.5) * 0.8)
	suona_limitato("sciabordio", 0.35, &"zaino_sciabordio", null, linear_to_db(clampf(v, 0.05, 1.0)))


func _collega_pulsante(n: Node) -> void:
	n.connect(&"pressed", func(): suona(&"pulsante_premuto", (n as Node3D).global_position))
	n.connect(&"released", func(): suona(&"pulsante_rilasciato", (n as Node3D).global_position))


## Il portone scorrevole della sala della torre (PortoneTorre), suono scelto dall'utente il 16
## ottobre: su "apertura_iniziata" la serratura, il motore, il portone che scorre sui rulli e sbatte
## a fine corsa, tutto in un suono (portone_torre_apre, 8,5 s), 2 m sopra l'anta (la proprietà
## "anta" del portone, il perno al centro della base) o, se non c'è, sopra il nodo.
## L'animazione segue il suono: vedi PORTONE_PARTE e PORTONE_ARRIVA.
func _collega_portone_torre(n: Node) -> void:
	if not n.has_signal(&"apertura_iniziata"):
		push_warning("Audio: PortoneTorre senza il segnale apertura_iniziata")
		return
	n.connect(&"apertura_iniziata", func():
		if not is_instance_valid(n):
			return
		var anta = n.get(&"anta")
		var dove: Node3D = anta if anta is Node3D else (n as Node3D)
		if dove:
			suona(&"portone_torre_apre", dove.global_position + Vector3.UP * 2.0))
	# in attesa della sala dietro (su un PC lento): il motore delle porte che lavora, finché non si apre
	if n.has_signal(&"attesa_iniziata"):
		var motore: Array[AudioLoop] = [null]
		n.connect(&"attesa_iniziata", func():
			if not is_instance_valid(n) or motore[0]:
				return
			var anta = n.get(&"anta")
			motore[0] = crea_loop(&"porta_motore_loop", anta if anta is Node3D else n)
			if motore[0]:
				motore[0].position = Vector3.UP * 2.0
				motore[0].volume = 1.0)
		n.connect(&"attesa_finita", func():
			if motore[0] and is_instance_valid(motore[0]):
				motore[0].queue_free()
			motore[0] = null)


func _collega_portello(n: Node) -> void:
	var bersaglio: Node3D = null
	var path = n.get(&"target_path")
	if path is NodePath and not (path as NodePath).is_empty():
		bersaglio = n.get_node_or_null(path) as Node3D
	n.connect(&"opened", func():
		var dove: Node3D = bersaglio if is_instance_valid(bersaglio) else n as Node3D
		suona(&"portello_apre", dove.global_position))


func _collega_bambini(n: Node) -> void:
	# (visto da lontano, in silenzio: un'attesa e non un colpo. Lo dice chi lo mette, col meta «senza_colpo»; scaletta 0.8.0)
	n.connect(&"seen", func():
		if not n.has_meta(&"senza_colpo") and not n.get_parent().has_meta(&"senza_colpo"):
			suona(&"stinger_bambini"))


func _collega_zaino_raccolto(n: Node) -> void:
	n.connect(&"interacted", func(_by): suona(&"zaino_preso"))


## I passi di corsa dei bambini (0.3.21): a ogni piede che tocca terra, dal piede.
func _collega_passi_bambino(n: Node) -> void:
	n.connect(&"passo", func(dove: Vector3):
		var nome: StringName = n.get(&"suono_passi")
		if nome != &"":
			suona(nome, dove, randf_range(-1.5, 0.0)))


func _collega_collezionabile(n: Node) -> void:
	n.connect(&"interacted", func(_by): suona(&"polaroid_raccolta"))


# --- morte, pausa, menu ----------------------------------------------------------------------

func _su_morte(causa: StringName) -> void:
	_morte = true
	if is_instance_valid(_sigla) and _sigla.playing:
		var tw := create_tween()
		tw.tween_property(_sigla, ^"volume_db", -60.0, 0.8)
		tw.tween_callback(_sigla.stop)
	if GameState.presa_dolce():
		return      # dalla terza volta di fila non urla e non morde: canta (DeathSequence)
	var mente := get_node_or_null(^"/root/Lei")
	if causa == &"medusa" and mente and mente.call(&"presa_dolce"):
		return      # (le prese che dicono l'errore, MorteLei: i loro suoni li fanno loro)
	if causa == &"medusa":
		# Ti prende lei: lo scatto, la pelle che si strappa, e lo stinger quando la fauce si chiude.
		_morso = suona(&"morso")
		get_tree().create_timer(MORSO_COLPO, false).timeout.connect(func():
			if _morte:
				_suona_stinger())
	elif causa != &"caduta" and causa != &"medusa_sotto":     # (chi cade sente l'acqua: DeathSequence; «La visita» ha la sua traccia)
		_suona_stinger()


func _suona_stinger() -> void:
	_stinger.stream = stream_di(&"stinger_morte")
	_stinger.volume_db = 0.0
	_avvia(_stinger)
	conteggio[&"stinger_morte"] = int(conteggio.get(&"stinger_morte", 0)) + 1
	ultimo_suono = &"stinger_morte"


func _su_ripartenza() -> void:
	_morte = false


func _collega_sequenza_morte(n: Node) -> void:
	n.connect(&"finished", func(saltata: bool):
		if saltata and _stinger.playing:
			var tw := create_tween()
			tw.tween_property(_stinger, ^"volume_db", -50.0, 0.35)
			tw.tween_callback(_stinger.stop)
		if saltata and is_instance_valid(_morso) and _morso.get(&"stream") == stream_di(&"morso"):
			_morso.call(&"stop"))


func _su_pausa(in_pausa: bool) -> void:
	suona(&"ui_pausa" if in_pausa else &"ui_chiudi")


func _inietta_menu(menu: Node) -> void:
	if not inietta_nel_menu:
		return
	var tabs := menu.find_children("*", "TabContainer", true, false)
	if tabs.is_empty():
		return
	var tc := tabs[0] as TabContainer
	if tc.has_node(^"Audio"):
		return
	var sc := ScrollContainer.new()
	sc.name = "Audio"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var p := PannelloAudio.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(p)
	tc.add_child(sc)
	registra("menu_audio")


# =============================================================================================
# Oggetti seguiti a ogni fotogramma (aggiorna() -> false quando non servono più)
# =============================================================================================

## Un suono del pool che segue un nodo che si muove.
class Segui:
	var p: AudioStreamPlayer3D
	var n: Node3D
	var gettone := 0.0

	func _init(player: AudioStreamPlayer3D, nodo: Node3D) -> void:
		p = player
		n = nodo
		gettone = p.get_meta(&"partito", 0.0)
		p.set_meta(&"segue", true)

	func aggiorna(_a, _d: float) -> bool:
		if float(p.get_meta(&"partito", -1.0)) != gettone:
			return false          # il player è stato riusato per un altro suono
		if not is_instance_valid(n) or not n.is_inside_tree() or not p.playing:
			p.remove_meta(&"segue")
			return false
		p.global_position = n.global_position
		return true


## Un suono del pool che corre lungo un percorso.
class Viaggio:
	var p: AudioStreamPlayer3D
	var punti: PackedVector3Array
	var v := 1.0
	var fatto := 0.0
	var gettone := 0.0
	var morente := false

	func _init(player: AudioStreamPlayer3D, percorso: PackedVector3Array, velocita: float) -> void:
		p = player
		punti = percorso
		v = velocita
		gettone = p.get_meta(&"partito", 0.0)

	func aggiorna(a, d: float) -> bool:
		if not is_instance_valid(p) or float(p.get_meta(&"partito", -1.0)) != gettone or not (p.playing or a._finto(p)):
			return false
		fatto += v * d
		var resto := fatto
		for i in punti.size() - 1:
			var l := punti[i].distance_to(punti[i + 1])
			if resto <= l or i == punti.size() - 2:
				p.global_position = punti[i].lerp(punti[i + 1], clampf(resto / maxf(l, 0.01), 0.0, 1.0))
				if resto > l and not morente:
					morente = true
					a.spegni_voce(p, 1.0, 0.95)
				break
			resto -= l
		return true


## Una funzione chiamata a ogni fotogramma finché il nodo esiste, e finché esistono gli oggetti che la funzione cattura
## ([param usa]: i loop e le luci figli del nodo). Quando una scena si libera dalle foglie (AccensioneAPezzi.libera,
## all'uscita dalla sala e alla chiusura) i figli spariscono prima del nodo, che resta nell'albero ancora qualche
## fotogramma: chiamare la funzione allora dava "Lambda capture at index 4 was freed" (difetto di mascotte, 29 ottobre).
class Funzione:
	var n: Node
	var f: Callable
	var usa: Array = []

	func _init(nodo: Node, funzione: Callable, oggetti: Array = []) -> void:
		n = nodo
		f = funzione
		usa = oggetti.filter(func(o): return o != null)

	func aggiorna(_a, d: float) -> bool:
		if not is_instance_valid(n) or not n.is_inside_tree():
			return false
		for o in usa:
			if not is_instance_valid(o):
				return false
		f.call(d)
		return true


## Tante sorgenti uguali (le luci della sala): i loop vanno solo sulle K più vicine.
class SorgentiVicine:
	var audio
	var nome: StringName
	var sorgenti: Array[Node3D] = []
	var loop: Array[AudioLoop] = []
	var assegnate: Array = []
	var visibili := {}
	var massimi := {}      # energia massima vista per ogni luce (le pulsanti seguono la luce)
	var t := 0.0

	func _init(a, nome_loop: StringName, quante: int) -> void:
		audio = a
		nome = nome_loop
		var holder := Node3D.new()
		holder.name = "Vicine_" + String(nome_loop)
		holder.process_mode = Node.PROCESS_MODE_PAUSABLE
		a.add_child(holder)
		for i in quante:
			var l: AudioLoop = a.crea_loop(nome_loop, holder)
			if l:
				l.rapidita_volume = 30.0
				loop.append(l)
				assegnate.append(null)

	func aggiungi(n: Node3D) -> void:
		sorgenti.append(n)

	func aggiorna(a, delta: float) -> bool:
		var i := 0
		while i < sorgenti.size():
			if is_instance_valid(sorgenti[i]):
				i += 1
			else:
				sorgenti.remove_at(i)
		t -= delta
		var centro: Vector3 = a.ascoltatore()
		if t <= 0.0:
			t = 0.3
			var ordinate := sorgenti.filter(func(x: Node3D): return x.is_inside_tree())
			ordinate.sort_custom(func(x: Node3D, y: Node3D):
				return x.global_position.distance_squared_to(centro) < y.global_position.distance_squared_to(centro))
			for k in loop.size():
				var s: Node3D = ordinate[k] if k < ordinate.size() else null
				if s != assegnate[k]:
					assegnate[k] = s
					loop[k].salta(0.0)
					if s and loop[k].is_inside_tree():
						loop[k].global_position = s.global_position
		for k in loop.size():
			var s = assegnate[k]
			if not is_instance_valid(s) or not s.is_inside_tree():
				loop[k].volume = 0.0
				continue
			var energia: float = (s as Light3D).light_energy
			var acceso: bool = s.is_visible_in_tree() and energia > 0.01
			var id: int = s.get_instance_id()
			massimi[id] = maxf(float(massimi.get(id, 0.0)), energia)
			loop[k].volume = clampf(energia / maxf(massimi[id], 0.001), 0.3, 1.0) if acceso else 0.0
			# sfarfallio: un clic quando la luce vicina si accende o si spegne
			if visibili.has(id) and visibili[id] != acceso and s.global_position.distance_to(centro) < 9.0:
				if acceso and randf() < 0.12:
					a.suona_limitato("scintilla%d" % id, 1.5, &"neon_scintilla", s.global_position, -4.0)
				else:
					a.suona_limitato("sfarfallio%d" % id, 0.25, &"neon_clic", s.global_position, -4.0)
			visibili[id] = acceso
		return true


## Lo zaino-pompa: getto, aspirazione, ricarica, impatto del getto, serbatoio.
class Zaino:
	var audio
	var pack: Node
	var getto: AudioLoop
	var aspira: AudioLoop
	var ricarica: AudioLoop
	var impatto: AudioLoop
	var impatto_acqua: AudioLoop
	var ultimo_serbatoio := -1.0
	var ricarica_t := 0.0
	var inizio_aspira := 0.0

	func _init(a, n: Node) -> void:
		audio = a
		pack = n
		getto = a.crea_loop_2d(&"zaino_getto_loop", n, 0.0)
		aspira = a.crea_loop_2d(&"zaino_aspira_loop", n, -1.0)
		ricarica = a.crea_loop_2d(&"zaino_ricarica_loop", n, -4.0)
		var holder := Node3D.new()
		holder.name = "ImpattoGetto"
		holder.top_level = true
		n.add_child(holder)
		impatto = a.crea_loop(&"zaino_impatto_loop", holder)
		impatto_acqua = a.crea_loop(&"zaino_impatto_acqua_loop", holder)
		for l in [getto, aspira]:
			if l:
				l.rapidita_volume = 14.0
		n.connect(&"spray_started", func(): a.suona(&"zaino_getto_inizio"))
		n.connect(&"spray_stopped", func(): a.suona(&"zaino_getto_fine"))
		n.connect(&"suck_started", func():
			inizio_aspira = float(n.get(&"tank_amount"))
			a.suona(&"zaino_aspira_inizio"))
		n.connect(&"suck_stopped", func():
			a.suona(&"zaino_aspira_fine")
			# dopo una bella sorsata la pompa mette in pressione il serbatoio
			if float(n.get(&"tank_amount")) - inizio_aspira > 3.0:
				a.get_tree().create_timer(0.45, false).timeout.connect(func(): a.suona(&"zaino_pompata")))
		n.connect(&"tank_full", func(): a.suona_limitato("pieno", 1.0, &"zaino_pieno"))
		n.connect(&"tank_empty", func(): a.suona_limitato("vuoto", 0.5, &"zaino_vuoto"))
		n.connect(&"jet_hit", _su_colpo)

	func _su_colpo(collider: Object, punto: Vector3, _normale: Vector3) -> void:
		var nodo := collider as Node
		for i in 4:
			if nodo == null:
				return
			if (&"jammed" in nodo) and bool(nodo.get(&"jammed")):
				audio.suona_limitato("turbina_bloccata", 0.4, &"turbina_bloccata", punto)
				return
			nodo = nodo.get_parent()

	func aggiorna(_a, delta: float) -> bool:
		if not is_instance_valid(pack):
			return false
		if not pack.is_inside_tree():
			return true
		var spruzza := bool(pack.get(&"is_spraying"))
		var flusso := float(pack.get(&"flow"))
		var aspirando := bool(pack.get(&"is_sucking"))
		if getto:
			getto.volume = clampf(flusso, 0.0, 1.0) if spruzza else 0.0
			getto.tono = 0.94 + 0.06 * flusso
		if aspira:
			aspira.volume = 1.0 if aspirando else 0.0
		# dove il getto colpisce
		var colpisce := spruzza and bool(pack.get(&"has_hit"))
		var in_acqua := false
		if colpisce:
			var c = pack.get(&"hit_collider")
			in_acqua = c is Node and (c as Node).is_in_group(&"water_catchers")
			var holder: Node3D = impatto.get_parent() if impatto else null
			if holder:
				var p: Vector3 = pack.get(&"hit_point")
				holder.global_position = p if not impatto.is_suonando() else holder.global_position.lerp(p, 1.0 - exp(-20.0 * delta))
		if impatto:
			impatto.volume = flusso if colpisce and not in_acqua else 0.0
		if impatto_acqua:
			impatto_acqua.volume = flusso if colpisce and in_acqua else 0.0
		# ricarica nell'acqua che scorre: il serbatoio sale senza aspirare
		var livello := float(pack.get(&"tank_amount"))
		if ultimo_serbatoio >= 0.0 and livello > ultimo_serbatoio + 0.0001 and not aspirando:
			ricarica_t = 0.25
		ultimo_serbatoio = livello
		ricarica_t = maxf(0.0, ricarica_t - delta)
		if ricarica:
			ricarica.volume = 1.0 if ricarica_t > 0.0 else 0.0
			var cap := maxf(float(pack.get(&"tank_capacity")), 0.001)
			ricarica.tono = 0.85 + 0.35 * livello / cap
		return true


## Turbina: il loop segue l'energia (volume) e la velocità (tono).
class Turbina:
	var n: Node
	var l: AudioLoop

	func _init(a, nodo: Node) -> void:
		n = nodo
		l = a.crea_loop(&"turbina_loop", nodo)

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		var e := clampf(float(n.get(&"energy")), 0.0, 1.0)
		if l:
			l.volume = smoothstep(0.0, 0.25, e) * (0.5 + 0.5 * e)
			l.tono = 0.35 + 0.8 * e
		return true


## Porta alimentata: motore mentre si muove, colpo a fine corsa. Se sale in verticale è una saracinesca.
class Porta:
	var n: Node
	var l: AudioLoop
	var serranda := false
	var prima := -1.0

	func _init(a, nodo: Node) -> void:
		n = nodo
		var off = nodo.get(&"open_offset")
		if off is Vector3:
			var o: Vector3 = off
			serranda = absf(o.y) > maxf(absf(o.x), absf(o.z))
		l = a.crea_loop(&"saracinesca_loop" if serranda else &"porta_motore_loop", nodo)
		if l:
			l.position = Vector3(0, 1.2, 0)
		var fine := &"saracinesca_fine" if serranda else &"porta_aperta"
		nodo.connect(&"opened", func(): a.suona(fine, (nodo as Node3D).global_position + Vector3.UP * 1.2))
		nodo.connect(&"closed", func():
			a.suona(&"saracinesca_fine" if serranda else &"porta_chiusa", (nodo as Node3D).global_position + Vector3.UP * 1.2))

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		var ora := float(n.get(&"open_amount"))
		var muove := prima >= 0.0 and absf(ora - prima) > 0.00001
		prima = ora
		if l:
			l.volume = 1.0 if muove else 0.0
		return true


## Vasca: gorgoglio dello scarico mentre si svuota, scroscio mentre si riempie da sola; quando si
## svuota (dallo scarico o aspirata con lo zaino) il suono della vasca svuotata.
class Vasca:
	var audio
	var n: Node
	var scarico: AudioLoop
	var riempie: AudioLoop
	var cercato := false
	var prima := -1.0
	var svuotava := 0.0

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo
		# (la vasca della piscina a onde ha il suo: piscina_vuota, in AudioPiscina)
		nodo.connect(&"emptied", func():
			if svuotava > 0.0 and scarico and not nodo.has_meta(&"_audio_piscina"):
				a.suona(&"vasca_svuotata", scarico.global_position))

	func _prepara() -> void:
		cercato = true
		# lo scarico: il gorgo (DrainVortex) collegato a questa vasca, se c'è
		var dove: Node3D = n as Node3D
		var scena: Node = n.get_tree().current_scene
		if scena:
			# (i gorghi stanno nel loro gruppo, DrainVortex.GRUPPO: non si scorrono tutte le mesh della scena)
			for g in n.get_tree().get_nodes_in_group(&"gorghi"):
				if g is Node3D and g.get(&"tank") == n and scena.is_ancestor_of(g):
					dove = g
					break
		var holder := Node3D.new()
		holder.name = "AudioScarico"
		dove.add_child(holder)
		scarico = audio.crea_loop(&"scarico_loop", holder)
		riempie = audio.crea_loop(&"riempie_loop", n)

	func aggiorna(_a, delta: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		if not cercato:
			_prepara()
		var fill := float(n.get(&"fill"))
		var drena := bool(n.call(&"is_draining")) and fill > 0.001
		var forza := float(n.call(&"get_drain_strength")) if drena else 0.0
		# Anche aspirata con lo zaino si sta svuotando (per il suono di quando è vuota).
		var aspirata := prima >= 0.0 and fill < prima - 0.00001
		svuotava = 1.0 if drena or aspirata else maxf(0.0, svuotava - delta * 0.25)
		if scarico:
			scarico.volume = (0.4 + 0.6 * forza) if drena else 0.0
		var sorgenti = n.get(&"fill_sources")
		var da_sola := false
		if sorgenti is Array:
			for s in sorgenti:
				if is_instance_valid(s) and bool(s.get(&"powered")):
					da_sola = true
		if riempie:
			riempie.volume = 1.0 if da_sola and fill < float(n.get(&"max_fill")) - 0.002 else 0.0
		prima = fill
		return true


## Lampada che sfarfalla (FlickerLight): colpo all'accensione e ronzio che segue la luce.
class Lampada:
	var audio
	var n: Node
	var l: AudioLoop
	var era_accesa := true

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo
		era_accesa = bool(nodo.get(&"is_on"))

	func aggiorna(a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		var luce = n.get(&"light")
		if not (luce is Light3D) or not is_instance_valid(luce):
			return true
		if l == null:
			l = a.crea_loop(&"faro_ronzio_loop", luce)
		var accesa := bool(n.get(&"is_on"))
		if accesa and not era_accesa:
			a.suona(&"faro_acceso", (luce as Light3D).global_position)
		era_accesa = accesa
		var base := maxf(float(n.get(&"base_energy")), 0.001)
		if l:
			l.volume = clampf((luce as Light3D).light_energy / base, 0.0, 1.0) if accesa else 0.0
		return true


## La statua della medusa: un respiro umido appena udibile da vicino; il risveglio.
class Statua:
	## La voce di lei nell'inseguimento (22 ottobre), sulle animazioni "inseguimento/<nome>" di
	## MedusaAffacciata (animazioni_inseguimento): animazione -> suono.
	const VOCE_INSEGUIMENTO := {
		&"inseguimento/sale_dall_acqua": &"lei_insegue_sale",
		&"inseguimento/sale_dall_acqua_veloce": &"lei_insegue_sale",
		&"inseguimento/sale_puntata": &"lei_insegue_sale",
		&"inseguimento/sale_mano": &"lei_insegue_sale",
		&"inseguimento/presa": &"lei_insegue_presa",
		&"inseguimento/respinta": &"lei_insegue_respinta",
		&"inseguimento/affacciata_sb1": &"lei_insegue_sb1",
		# il tunnel del viaggio sottomarino (24 ottobre): gli stessi versi nei momenti uguali
		&"inseguimento/riemerge": &"lei_insegue_sale",
		&"inseguimento/ritrae": &"lei_insegue_respinta",
		&"inseguimento/schianto": &"lei_insegue_grata",
	}
	## Nel tunnel, mentre insegue: il fiato roco in ciclo e un verso ogni VERSO_OGNI secondi (scelta 10A). Partono
	## solo quando i suoni sono nel catalogo (dopo l'ok dell'utente).
	const TUNNEL_CORSA := [&"inseguimento/insegue_aperta", &"inseguimento/insegue_morde"]
	const FIATO := &"lei_tunnel_fiato_loop"
	const VERSO := &"lei_tunnel_verso"
	const VERSO_OGNI := Vector2(4.0, 6.0)
	## Il canto mentre insegue (richiesta dell'utente del 25 ottobre: il canto di sirena, scelta A, con il fiato a x0,3, il
	## canto a x1,3 e senza i versi; dal 15 novembre, scelta B, la sigla lenta e storpiata con la stessa gola e agli
	## stessi livelli: genera_canto_sigla.py tunnel scrive le frasi lei_tunnel_canto_NN, quelle del 25 ottobre sono in
	## assets_src/audio/scartati/canto_tunnel_25_ottobre): una frase di 4-10 s ogni 8-15 s, mai la stessa due volte di fila,
	## dalla sua bocca (più forte quando si avvicina); quando si ritrae, sbatte sul portello o sparisce si spegne da solo
	## in [constant SPEGNI] s (mai troncato, 15 novembre), quando prende tace subito. Parte solo quando le frasi sono nel
	## catalogo. (Variabile: i test la cambiano.)
	static var canto_nome := &"lei_tunnel_canto"
	const CANTO_PRIMA := Vector2(1.5, 4.0)
	const CANTO_PAUSA := Vector2(3.0, 7.0)
	## Quanto ci mette il canto a spegnersi quando smette d'inseguire (s): mai troncato (15 novembre).
	const SPEGNI := 1.0
	## Il cuore del giocatore e il ritmo d'inseguimento nel tunnel (proposte del 25 ottobre sera, da far sentire all'utente
	## prima di entrare nel gioco: assets_src/audio/genera_inseguimento.py). Partono quando lei comincia a inseguire e
	## restano mentre si ritrae dal getto (più lenti e radi); tacciono quando prende, sbatte sul portello o sparisce. Ogni
	## battito e ogni colpo parte da solo, a un tempo che segue la distanza di lei (da [constant LEI_LONTANA] a
	## [constant LEI_VICINA] m): niente cicli. [member cuore_attivo] e [member ritmo_attivo] per la scelta dell'utente.
	static var cuore_attivo := true
	static var ritmo_attivo := true
	## Il ritmo sono le sue mani sulle pareti, in 3D ([DueRitmi]); falso: il tamburo scelto il 28 ottobre.
	static var ritmo_mani := true
	const CUORE := &"cuore_battito"
	const RITMO := &"inseguimento_colpo"
	const CUORE_BPM := Vector2(72.0, 128.0)
	const CUORE_DB := Vector2(-9.0, 0.0)
	## Il cuore cambia tempo piano (battiti al minuto al secondo); mentre lei si ritrae rallenta al [constant SOLLIEVO].
	const CUORE_SEGUE := 8.0
	const SOLLIEVO := 0.88
	const RITMO_OGNI := Vector2(1.5, 0.55)
	const RITMO_DB := Vector2(-9.0, 0.0)
	const LEI_LONTANA := 18.0
	const LEI_VICINA := 8.0
	## Nelle condotte lei sale a pochi metri: lì il battito va da piano a [constant CONDOTTE_LONTANA] m a forte a
	## [constant CONDOTTE_VICINA] m.
	const CONDOTTE_LONTANA := 12.0
	const CONDOTTE_VICINA := 3.0
	## colpo_grata: un verso per ogni colpo, quando il palmo tocca la grata (0,25 s di ogni ciclo di 0,5 s).
	const GRATA := &"inseguimento/colpo_grata"
	const GRATA_CICLO := 0.5
	const GRATA_COLPO := 0.25
	## Quanto più presto parte il verso rispetto al colpo (l'attacco del verso).
	const GRATA_ANTICIPO := 0.06

	var audio
	var n: Node
	var l: AudioLoop
	var sveglia := false
	var ap: AnimationPlayer
	var cerca_t := 0.0
	var inseguimento := false
	var bocca: Node3D
	var voce: Node
	var grata_prima := -1.0
	var fiato: AudioLoop
	var verso_t := -2.0
	var canto: Node
	var canto_partito := -1.0
	var canto_t := -1.0
	var bpm := 72.0
	var cuore_t := -1.0
	var ritmo_t := -1.0
	var doppio_t := -1.0
	var doppio_db := 0.0
	var mani: DueRitmi

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo
		var holder := Node3D.new()
		holder.name = "AudioMedusa"
		holder.position = Vector3(0, 1.6, 0)
		nodo.add_child(holder)
		l = a.crea_loop(&"medusa_presenza_loop", holder)
		if l:
			l.volume = 1.0
		# la statua del menu (MedusaStatue) la proprietà non ce l'ha: get() dà null
		inseguimento = nodo.get(&"animazioni_inseguimento") == true
		if inseguimento:
			# la voce viene dalla testa: in alto quando incombe (la presa arriva a 3,85 m sopra l'origine)
			bocca = Node3D.new()
			bocca.name = "VoceLei"
			bocca.position = Vector3(0, 3.6, 0)
			nodo.add_child(bocca)

	func aggiorna(a, delta: float) -> bool:
		if not is_instance_valid(n):
			# (la scena del tunnel che si scarica: il canto non resta a metà frase)
			if canta():
				a.dissolvi(canto, 0.3)
			return false
		if not n.is_inside_tree():
			if canta():
				a.dissolvi(canto, 0.3)
			return true
		if inseguimento:
			return _inseguimento(a)
		if not sveglia:
			if not is_instance_valid(ap):
				cerca_t -= delta
				if cerca_t > 0.0:
					return true
				cerca_t = 2.0
				ap = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if ap == null:
					return true
			if ap.is_playing() and ap.current_animation == &"sveglia":
				sveglia = true
				a.suona(&"medusa_risveglio", (n as Node3D).global_position + Vector3.UP * 2.0)
				if l:
					l.volume = 0.0
		return true


	## Nell'inseguimento: cerca l'AnimationPlayer a ogni fotogramma finché c'è (la prima salita può partire
	## subito), poi segue le animazioni.
	func _inseguimento(a) -> bool:
		if not is_instance_valid(ap):
			ap = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap == null:
				return true
			ap.animation_started.connect(_su_animazione)
			if ap.is_playing():
				_su_animazione(ap.current_animation)
		_tunnel(a)
		if ap.is_playing() and ap.current_animation == GRATA:
			var pos := fposmod(ap.current_animation_position, GRATA_CICLO)
			var soglia := GRATA_COLPO - GRATA_ANTICIPO
			if grata_prima >= 0.0 and ((grata_prima < soglia and pos >= soglia) or (pos < grata_prima and pos >= soglia)):
				_voce(a, &"lei_insegue_grata")
			grata_prima = pos
		else:
			grata_prima = -1.0
		return true

	## Il fiato e i versi della corsa nel tunnel: il fiato pieno mentre insegue, basso mentre si ritrae o prende,
	## spento quando non si vede.
	func _tunnel(a) -> void:
		var corsa := ap.is_playing() and ap.current_animation in TUNNEL_CORSA
		if fiato == null and corsa and Catalogo.SUONI.has(FIATO):
			fiato = a.crea_loop(FIATO, bocca)
		if fiato:
			var vis := (n as Node3D).is_visible_in_tree()
			fiato.volume = 0.0 if not vis else (1.0 if corsa else 0.3)
		# (col canto di sirena niente versi: il loro ringhio raschiato ogni 4-6 s era il "grattamento" che l'utente ha
		# chiesto di togliere, 25 ottobre sera)
		if corsa and Catalogo.SUONI.has(VERSO) and not Catalogo.SUONI.has(canto_nome):
			verso_t -= n.get_process_delta_time()
			if verso_t <= 0.0:
				if verso_t > -1.0:     # (non al primo giro: il primo verso dopo 4-6 s)
					_voce(a, VERSO)
				verso_t = randf_range(VERSO_OGNI.x, VERSO_OGNI.y)
		else:
			verso_t = -2.0
		# (anche premuta sul portello chiuso, nel finale: lì il canto si spegne quando si stacca; LeiTunnel.CANTO_DIETRO)
		_canto(a, (corsa or n.has_meta(&"canto_dietro")) and (n as Node3D).is_visible_in_tree() and not n.has_meta(&"canto_zitto"))
		if n.has_meta(&"cuore_condotte"):
			# (nelle condotte solo il battito, mentre lei è su: lo segnala SalaInseguimento)
			_cuore_condotte(a, int(n.get_meta(&"cuore_condotte")))
			return
		var ritrae := ap.is_playing() and ap.current_animation == &"inseguimento/ritrae"
		_insegue(a, (corsa or ritrae) and (n as Node3D).is_visible_in_tree(), ritrae)

	## Vero se la frase del canto partita da qui suona ancora (il lettore torna nella riserva e può suonare altro).
	func canta() -> bool:
		return is_instance_valid(canto) and (canto.get(&"playing") or audio._finto(canto)) \
				and float(canto.get_meta(&"partito", -2.0)) == canto_partito

	func _canto(a, corsa: bool) -> void:
		if not corsa or not Catalogo.SUONI.has(canto_nome):
			if canta():
				# (il canto non si tronca mai: si spegne da solo in 1 s, regola dell'utente del 15 novembre; solo
				# quando prende tace subito)
				if ap and ap.is_playing() and ap.current_animation == &"inseguimento/presa":
					a.dissolvi(canto, 0.06)
				else:
					a.spegni_voce(canto, SPEGNI)
			canto = null
			canto_t = -1.0
			return
		if canta():
			return
		if canto_t < 0.0:
			canto_t = randf_range(CANTO_PRIMA.x, CANTO_PRIMA.y)
		canto_t -= n.get_process_delta_time()
		if canto_t <= 0.0:
			canto = a.suona(canto_nome, bocca)
			canto_partito = float(canto.get_meta(&"partito", 0.0)) if canto else -1.0
			canto_t = randf_range(CANTO_PAUSA.x, CANTO_PAUSA.y)

	## Quanto è vicina lei al giocatore: 0 a [constant LEI_LONTANA] m o più, 1 a [constant LEI_VICINA] m o meno.
	func vicinanza() -> float:
		var p := GameState.player
		if p == null or not is_instance_valid(p) or not p.is_inside_tree():
			return 0.0
		var d := (n as Node3D).global_position.distance_to(p.global_position)
		return clampf((LEI_LONTANA - d) / (LEI_LONTANA - LEI_VICINA), 0.0, 1.0)

	## Il cuore nelle condotte (scelta A del 4 novembre): parte quando lei sale in una vasca o in uno scolo
	## ([param m] 1), più veloce più è vicina (da [constant CONDOTTE_LONTANA] a [constant CONDOTTE_VICINA] m); quando la
	## ricacci o torna sotto da sola ([param m] 2) rallenta; tace quando non c'è più o ti prende ([param m] 0). Senza i
	## colpi bassi, che restano solo nel tunnel.
	func _cuore_condotte(a, m: int) -> void:
		if m == 0 or not cuore_attivo or not Catalogo.SUONI.has(CUORE):
			cuore_t = -1.0
			bpm = CUORE_BPM.x
			return
		var v := 0.0
		var p := GameState.player
		if p and is_instance_valid(p) and p.is_inside_tree():
			var d := (n as Node3D).global_position.distance_to(p.global_position)
			v = clampf((CONDOTTE_LONTANA - d) / (CONDOTTE_LONTANA - CONDOTTE_VICINA), 0.0, 1.0)
		var dt := n.get_process_delta_time()
		var voluto := lerpf(CUORE_BPM.x, CUORE_BPM.y, v) if m == 1 else CUORE_BPM.x * SOLLIEVO
		bpm = move_toward(bpm, voluto, CUORE_SEGUE * dt)
		if cuore_t < 0.0:
			cuore_t = 0.35
		cuore_t -= dt
		if cuore_t <= 0.0:
			a.suona(CUORE, null, lerpf(CUORE_DB.x, CUORE_DB.y, v) - (3.0 if m == 2 else 0.0) + randf_range(-0.8, 0.0))
			cuore_t = 60.0 / bpm

	## Il cuore e il ritmo, un battito e un colpo alla volta.
	func _insegue(a, attivo: bool, ritrae: bool) -> void:
		if not attivo:
			cuore_t = -1.0
			ritmo_t = -1.0
			doppio_t = -1.0
			bpm = CUORE_BPM.x
			return
		var v := vicinanza()
		var dt := n.get_process_delta_time()
		if cuore_attivo and Catalogo.SUONI.has(CUORE):
			bpm = move_toward(bpm, lerpf(CUORE_BPM.x, CUORE_BPM.y, v) * (SOLLIEVO if ritrae else 1.0), CUORE_SEGUE * dt)
			if cuore_t < 0.0:
				cuore_t = 0.6
			cuore_t -= dt
			if cuore_t <= 0.0:
				a.suona(CUORE, null, lerpf(CUORE_DB.x, CUORE_DB.y, v) + randf_range(-0.8, 0.0))
				cuore_t = 60.0 / bpm
		if ritmo_attivo and ritmo_mani and a.missaggio:
			var pl := GameState.player
			if pl and is_instance_valid(pl) and pl.is_inside_tree():
				if mani == null:
					mani = DueRitmi.new()
					pl.connect(&"footstep", _tuo_passo)
				mani.aggiorna(a, dt, (n as Node3D).global_position, pl.global_position)
		elif ritmo_attivo and Catalogo.SUONI.has(RITMO):
			if ritmo_t < 0.0:
				ritmo_t = 0.4
			ritmo_t -= dt
			if ritmo_t <= 0.0:
				var db := lerpf(RITMO_DB.x, RITMO_DB.y, v) - (3.0 if ritrae else 0.0)
				a.suona(RITMO, null, db)
				# a volte doppio (più piano, subito dopo): così non si sente un giro
				if not ritrae and randf() < 0.2:
					doppio_t = randf_range(0.16, 0.22)
					doppio_db = db - 5.2
				ritmo_t = lerpf(RITMO_OGNI.x, RITMO_OGNI.y, v) * randf_range(0.8, 1.25) * (1.6 if ritrae else 1.0)
			if doppio_t >= 0.0:
				doppio_t -= dt
				if doppio_t < 0.0:
					a.suona(RITMO, null, doppio_db)

	func _tuo_passo(_s: StringName, _b: bool, _i: float) -> void:
		if mani and is_instance_valid(n) and n.is_inside_tree() and cuore_t >= 0.0:
			mani.tuo_passo(audio, (n as Node3D).global_position, -(n as Node3D).global_basis.z)

	func _su_animazione(nome: StringName) -> void:
		if VOCE_INSEGUIMENTO.has(nome):
			_voce(audio, VOCE_INSEGUIMENTO[nome])
		elif nome == &"inseguimento/scende" and is_instance_valid(voce) and voce.get(&"stream") \
				== audio.stream_di(&"lei_insegue_sale"):
			# torna sotto da sola: il ringhio della salita si spegne con lei
			audio.dissolvi(voce, 0.6)
		if nome == GRATA:
			# il primo ciclo comincia ora: il primo colpo va contato anche se la posizione parte da 0
			grata_prima = 0.0

	## Un verso alla volta: il nuovo taglia quello prima (la presa e la respinta interrompono il ringhio).
	func _voce(a, nome: StringName) -> void:
		if is_instance_valid(voce) and voce.get(&"playing") and nome != &"lei_insegue_grata":
			a.dissolvi(voce, 0.12)
		voce = a.suona(nome, bocca)


## Gocciolatoio dell'addon acqua: niente segnale, si guarda quando una goccia sparisce.
## Il canto di lei prima del tunnel (0.4.0, «L'acqua è sua», scelta A del 15 novembre): da quando si riaccendono le
## pompe, ogni volta che lei è nell'acqua vicina, la sigla lenta e storpiata con la sua gola
## (assets_src/audio/genera_canto_sigla.py). Lei la comanda il motore della regola di mascotte (AcquaDiLei): i nodi del
## gruppo [constant GRUPPO] con [code]fase_canto[/code] (StringName: ferma, lontana, arriva, spegne, silenzio, fuori,
## respinta, va_via; senza, dall'enum [code]fase[/code] letto per nome), [code]vicinanza[/code] (0-1),
## [code]punto_luce[/code], [code]punti_uscita[/code] e [code]in_giro()[/code] (la luce che passa senza che lei esca,
## AcquaDiLei.percorri: la lezione nella sala pompe). Il canto:
## - «lontana», col giocatore entro [constant RAGGIO_TUBI] m da un punto d'uscita o con la luce in giro: lontano, nei tubi;
## - «arriva»: sfuma dal lontano al vicino (dalla luce rosa) con la vicinanza (piena a 0,9, a 0,8 nel giro); se non sta
##   cantando parte subito, così quando lei sta per uscire c'è sempre una nota che si spegne;
## - «spegne» (1 s prima del silenzio): la nota che suona cala di tono e muore ([method spegni_voce]): il canto non si
##   tronca mai (nota dell'utente del 15 novembre, «Si ferma di colpo»); «silenzio», «fuori», «respinta» e «ferma»:
##   niente (se resta qualcosa, piano); solo alla presa (fase PRESA) tace subito;
## - «va_via»: di nuovo lontano;
## - agli oblò (ObloLei, lei dietro il vetro) si sente appena: solo lontano, [constant VETRO_DB] dB sotto.
## Si segue una lei sola: quella che è in un'acqua adesso, poi un'acqua vicina al giocatore, poi gli oblò. Ogni frase è
## una coppia di file con lo stesso numero (lei_canto_prima_lontano_NN, lei_canto_prima_vicino_NN), mai la stessa due
## volte di fila. Nel tunnel canta la voce di lei (Statua), con la sigla da tunnel.
class CantoPrima:
	const GRUPPO := &"lei_nell_acqua"
	const LONTANO := &"lei_canto_prima_lontano"
	const VICINO := &"lei_canto_prima_vicino"
	## Le fasi in cui canta.
	const FASI_CANTO := [&"lontana", &"arriva", &"va_via"]
	## Le fasi in cui lei è in quell'acqua adesso (vince sulle altre).
	const FASI_QUI := [&"arriva", &"spegne", &"silenzio", &"fuori", &"respinta", &"va_via", &"presa"]
	## Dall'enum Fase di AcquaDiLei, quando manca fase_canto.
	const DA_ENUM := {"LONTANA": &"lontana", "ARRIVA": &"arriva", "SPEGNE": &"spegne", "SILENZIO": &"silenzio",
		"ESCE": &"fuori", "SU": &"fuori", "PRESA": &"presa", "SCENDE": &"va_via", "CALMA": &"ferma"}
	## In «lontana» si sente nei tubi col giocatore entro questi metri (in pianta) da un punto d'uscita, e sullo stesso
	## piano: entro [constant DISLIVELLO_TUBI] m di quota. I piani del parco si sovrappongono (l'infermeria e i corridoi
	## della risalita sopra o sotto la sala e le pozze): l'infermeria è una pausa asciutta, senza canto.
	const RAGGIO_TUBI := 15.0
	## Il gruppo delle lei che una scena sta usando (AcquaDiLei.LEI_IN_SCENA; l'addon non nomina la classe).
	const LEI_IN_SCENA := &"lei_in_scena"
	const DISLIVELLO_TUBI := 5.0
	## La vicinanza a cui il canto è tutto vicino: mentre arriva (AcquaDiLei: fino a 0,9) e nel giro della luce (0,8).
	const VICINANZA_PIENA := 0.9
	const VICINANZA_PIENA_GIRO := 0.8
	## Prima frase dopo che lei arriva nell'acqua vicina e pausa fra una frase e l'altra (s); mentre «arriva», nessuna
	## pausa.
	const PRIMA := Vector2(0.5, 2.0)
	const PAUSA := Vector2(2.0, 5.0)
	## Dietro il vetro di un oblò: solo la frase lontana, così più bassa (dB).
	const VETRO_DB := -12.0
	## Quanto in fretta il canto segue la vicinanza (per secondo).
	const SEGUE := 3.0
	## Lo spegnimento (fase «spegne»): in quanti secondi e fino a che tono; alla presa, il taglio (s).
	const SPEGNI := 1.0
	const SPEGNI_TONO := 0.89
	const TAGLIO := 0.06
	## Il vicino dalla luce rosa: unit_size e max_distance (m).
	const UNIT := 4.0
	const MAX_DIST := 35.0
	## ObloLei.Stato: PRONTA e VISTA, lei dietro il vetro.
	const OBLO_STATI := [1, 2]
	## Per i test, finché le frasi vere non sono nel catalogo: [lontane, vicine], percorsi di file che ci sono.
	static var prova: Array = []
	## Per i test: il nodo che fa da giocatore (senza, GameState.player).
	static var giocatore_prova: Node3D = null

	var audio
	var lon: AudioStreamPlayer
	var vic: AudioStreamPlayer3D
	var partito := -1.0
	var t := -1.0
	var ultima := -1
	var mix := 0.0
	## La frase che suona sta morendo (fase «spegne»).
	var morente := false
	## Gli oblò con lei (ObloLei), segnati da _esamina.
	var obli: Array = []
	## La lei che si segue adesso (un nodo del gruppo o un ObloLei) e la sua fase (per i test).
	var lei: Node
	var fase: StringName = &""

	func _init(a) -> void:
		audio = a

	## Le frasi nel catalogo: [lontane, vicine], della stessa lunghezza (vuote se mancano).
	static func frasi() -> Array:
		if not prova.is_empty():
			return prova
		var l: Array = Catalogo.SUONI.get(LONTANO, [])
		var v: Array = Catalogo.SUONI.get(VICINO, [])
		if l.is_empty() or l.size() != v.size():
			return [[], []]
		return [l, v]

	## Il nome dell'enum [code]fase[/code] di [param n] (il suo script letto per nome, o già un nome), in maiuscolo.
	static func nome_fase(n: Node) -> String:
		var f: Variant = n.get(&"fase")
		if f is int:
			var s: Script = n.get_script()
			var mappa: Dictionary = s.get_script_constant_map().get("Fase", {}) if s else {}
			for k in mappa:
				if int(mappa[k]) == int(f):
					return String(k)
			return ""
		return String(f).to_upper() if f != null else ""

	## La fase del canto di [param n]: fase_canto, o dall'enum; alla presa sempre «presa» (lì tace subito).
	static func fase_canto(n: Node) -> StringName:
		var nome := nome_fase(n)
		if nome == "PRESA":
			return &"presa"
		var fc: Variant = n.get(&"fase_canto")
		if fc is StringName or fc is String:
			return StringName(fc)
		return DA_ENUM.get(nome, &"ferma")

	## Vero se la luce di [param n] sta facendo un giro senza che lei esca (AcquaDiLei.percorri).
	static func in_giro(n: Node) -> bool:
		return n.has_method(&"in_giro") and bool(n.call(&"in_giro"))

	## Vero se una frase partita da qui suona ancora (i lettori sono della riserva e si riprendono).
	func canta() -> bool:
		for p: Node in [lon, vic]:
			if is_instance_valid(p) and float(p.get_meta(&"partito", -2.0)) == partito \
					and (p.get(&"playing") or audio._finto(p)):
				return true
		return false

	func _zitto(secondi: float) -> void:
		if canta():
			for p: Node in [lon, vic]:
				if is_instance_valid(p) and float(p.get_meta(&"partito", -2.0)) == partito:
					audio.dissolvi(p, secondi)
		lon = null
		vic = null
		partito = -1.0
		morente = false

	## Il giocatore vicino (in pianta, entro [constant RAGGIO_TUBI] m, e sullo stesso piano) a un punto d'uscita di
	## [param n].
	static func _vicino_ai_punti(n: Node, g: Node3D) -> bool:
		if g == null:
			return false
		var punti: Variant = n.get(&"punti_uscita")
		for q in (punti if punti is Array else []):
			if q is Node3D and is_instance_valid(q):
				var d: Vector3 = (q as Node3D).global_position - g.global_position
				if Vector2(d.x, d.z).length() <= RAGGIO_TUBI and absf(d.y) <= DISLIVELLO_TUBI:
					return true
		return false

	## Il giocatore vicino alla luce rosa di [param n] come a un punto d'uscita (entro [constant RAGGIO_TUBI] m in pianta
	## e [constant DISLIVELLO_TUBI] m di quota). La quota della luce si conta dal pelo dell'acqua, se c'è: la luce sta
	## sott'acqua, il giocatore sul bordo.
	static func _vicino_alla_luce(n: Node, g: Node3D) -> bool:
		if g == null:
			return false
		var lv: Variant = n.get(&"punto_luce")
		if not lv is Vector3:
			return false
		var luce: Vector3 = lv
		var pv: Variant = n.get(&"pelo")
		if pv is float and not is_nan(pv):
			luce.y = maxf(luce.y, pv)
		var d: Vector3 = luce - g.global_position
		return Vector2(d.x, d.z).length() <= RAGGIO_TUBI and absf(d.y) <= DISLIVELLO_TUBI

	## Vero se una scena sta usando lei adesso (un nodo visibile del gruppo lei_in_scena, AcquaDiLei.LEI_IN_SCENA).
	func _lei_in_scena() -> bool:
		for n in audio.get_tree().get_nodes_in_group(LEI_IN_SCENA):
			if n is Node3D and is_instance_valid(n) and (n as Node3D).is_visible_in_tree():
				return true
		return false

	## La lei da seguire: [nodo, fase del canto]. Prima quella che è in un'acqua adesso (arriva, si spegne, è fuori, va
	## via, o la sua luce fa un giro col giocatore vicino), poi un'acqua vicina al giocatore dove lei è nei tubi, poi un oblò con lei dietro il
	## vetro (fase &"oblo").
	func _scegli() -> Array:
		var g: Node = audio.get_node_or_null(^"/root/GameState")
		var pv: Variant = giocatore_prova if is_instance_valid(giocatore_prova) else (g.get(&"player") if g else null)
		var giocatore: Node3D = pv as Node3D if is_instance_valid(pv) else null
		var vicina: Node = null
		for n in audio.get_tree().get_nodes_in_group(GRUPPO):
			if not is_instance_valid(n) or not n.is_inside_tree():
				continue
			var f := fase_canto(n)
			if f in FASI_QUI:
				return [n, f]
			# (la luce che gira si sente solo dal giocatore vicino, come nei tubi: a tre piani di distanza no)
			if in_giro(n):
				if _vicino_alla_luce(n, giocatore) or _vicino_ai_punti(n, giocatore):
					return [n, f]
				continue
			if f == &"lontana" and vicina == null and _vicino_ai_punti(n, giocatore):
				vicina = n
		if vicina:
			return [vicina, &"lontana"]
		# (lei di persona in una scena, la fossa, le condotte, il tunnel: niente canto piano da un oblò)
		if _lei_in_scena():
			return [null, &""]
		var i := 0
		while i < obli.size():
			var o: Variant = obli[i]
			if not is_instance_valid(o):
				obli.remove_at(i)
				continue
			i += 1
			var on := o as Node3D
			if on.is_inside_tree() and int(on.get(&"stato")) in OBLO_STATI and giocatore \
					and bool(on.call(&"_dentro", giocatore.global_position)):
				return [on, &"oblo"]
		return [null, &""]

	func aggiorna(a, delta: float) -> bool:
		var f := frasi()
		# (da quando si riaccendono le pompe: GameState.luci non più PRIMA_DEL_RISVEGLIO, che è 0; l'addon non usa gli
		# autoload per nome)
		var gs: Node = audio.get_node_or_null(^"/root/GameState")
		var scelta: Array = _scegli() if gs and int(gs.get(&"luci")) != 0 else [null, &""]
		lei = scelta[0]
		fase = scelta[1]
		if a.acqua and (a.acqua.canta_la_firma() or a.nascosta.scoperta()):
			# (la firma: una bocca sola)
			if canta():
				_zitto(0.25)
			t = -1.0
			return true
		if fase == &"spegne":
			# la nota che suona cala e muore da sola; non ne parte un'altra
			if canta() and not morente:
				morente = true
				for p: Node in [lon, vic]:
					if is_instance_valid(p) and float(p.get_meta(&"partito", -2.0)) == partito:
						a.spegni_voce(p, SPEGNI, SPEGNI_TONO)
			t = -1.0
			return true
		if (f[0] as Array).is_empty() or lei == null or not (fase in FASI_CANTO or fase == &"oblo"):
			# alla presa di colpo; altrimenti (se resta qualcosa) piano: il canto si è già spento in «spegne»
			if not morente:
				_zitto(TAGLIO if fase == &"presa" else 0.5)
			elif fase == &"presa":
				_zitto(TAGLIO)
			t = -1.0
			return true
		if morente and not canta():
			morente = false
		if morente:
			return true
		var vetro: bool = fase == &"oblo" or lei.get(&"dietro_vetro") == true
		var obiettivo := 0.0
		if fase == &"arriva" and not vetro:
			var piena := VICINANZA_PIENA_GIRO if in_giro(lei) else VICINANZA_PIENA
			obiettivo = clampf(float(lei.get(&"vicinanza")) / piena, 0.0, 1.0)
		mix = move_toward(mix, obiettivo, SEGUE * delta)
		if canta():
			_volumi(vetro)
			return true
		if fase == &"arriva" and not vetro:
			# mentre arriva nessuna pausa: quando si spegnerà, ci sarà una nota da far morire
			t = 0.0
		elif t < 0.0:
			t = randf_range(PRIMA.x, PRIMA.y)
		t -= delta
		if t > 0.0:
			return true
		# (la nave è una culla: il canto lontano parte quando il rollio passa da zero)
		var nave: Node = audio.get_node_or_null(^"/root/Nave")
		if fase == &"lontana" and nave and bool(nave.get(&"attiva")) \
				and float(nave.call(&"angolo")) * float(nave.call(&"fra", -maxf(delta, 0.02))) > 0.0:
			return true
		t = randf_range(PAUSA.x, PAUSA.y)
		var k := randi() % (f[0] as Array).size()
		if k == ultima and (f[0] as Array).size() > 1:
			k = (k + 1) % (f[0] as Array).size()
		ultima = k
		_parti(a, f[0][k], f[1][k])
		_volumi(vetro)
		return true

	func _punto() -> Vector3:
		var p: Variant = lei.get(&"punto_luce") if lei else null
		if p is Vector3:
			return p
		return (lei as Node3D).global_position if lei is Node3D else Vector3.ZERO

	func _parti(a, file_lontano: String, file_vicino: String) -> void:
		lon = a._prendi_2d(false, 3)
		lon.stream = a._prendi(file_lontano) as AudioStream
		lon.bus = a.bus_di(LONTANO, BUS_EFFETTI)
		lon.pitch_scale = 1.0
		vic = a._prendi_3d(3)
		vic.stream = a._prendi(file_vicino) as AudioStream
		vic.bus = a.bus_di(VICINO, BUS_EFFETTI)
		vic.pitch_scale = 1.0
		vic.unit_size = UNIT
		vic.max_distance = MAX_DIST
		vic.global_position = _punto()
		# (le due metà della stessa frase partono insieme, con lo stesso segno nella riserva)
		partito = float(lon.get_meta(&"partito", 0.0))
		vic.set_meta(&"partito", partito)
		lon.volume_db = -80.0
		vic.volume_db = -80.0
		a._avvia(lon)
		a._avvia(vic)
		if a.stanze:
			a.stanze.segui(vic, UNIT)
		a.suono_partito.emit(VICINO, vic.global_position)
		a.conteggio[LONTANO] = int(a.conteggio.get(LONTANO, 0)) + 1

	func _volumi(vetro: bool) -> void:
		if is_instance_valid(lon) and float(lon.get_meta(&"partito", -2.0)) == partito:
			lon.volume_db = linear_to_db(maxf(1.0 - mix, 0.001)) + (VETRO_DB if vetro else 0.0)
		if is_instance_valid(vic) and float(vic.get_meta(&"partito", -2.0)) == partito:
			vic.volume_db = linear_to_db(maxf(mix, 0.001))
			vic.global_position = _punto()


class Gocciolatoio:
	var audio
	var n: Node
	var visibili := {}

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo

	func aggiorna(a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		for c in n.get_children():
			if c is MeshInstance3D:
				var id: int = c.get_instance_id()
				var vis: bool = c.visible
				if visibili.get(id, false) and not vis:
					var p: Vector3 = (c as MeshInstance3D).global_position
					a.suona(a._nome_goccia(p), p)
				visibili[id] = vis
		return true


## Bocchetta dell'addon acqua: scroscio quando versa.
class Bocchetta:
	var n: Node
	var l: AudioLoop

	func _init(a, nodo: Node) -> void:
		n = nodo
		l = a.crea_loop(&"riempie_loop", nodo)

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		var versa := false
		for c in n.get_children():
			if c is GPUParticles3D:
				versa = (c as GPUParticles3D).emitting
				break
		if l:
			l.volume = 1.0 if versa else 0.0
		return true


## Acqua negli scivoli: il loop sta nel punto del tubo più vicino a chi ascolta.
class Scivolo:
	var n: Node3D
	var l: AudioLoop
	var t := 0.0

	func _init(a, nodo: Node) -> void:
		n = nodo
		var holder := Node3D.new()
		holder.name = "AudioScivolo"
		holder.top_level = true
		nodo.add_child(holder)
		l = a.crea_loop(&"scivolo_loop", holder)
		if l:
			l.volume = 1.0

	func aggiorna(a, delta: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		t -= delta
		if t > 0.0 or l == null:
			return true
		t = 0.2
		var curva = n.get(&"curve")
		if curva is Curve3D and (curva as Curve3D).point_count > 1:
			var locale := n.to_local(a.ascoltatore())
			l.get_parent().global_position = n.to_global((curva as Curve3D).get_closest_point(locale))
		return true


## Il monitor a tubo della sala pompe (MonitorCrt): la neve frusciante quando non c'è più segnale.
class AudioMonitor:
	var n: Node
	var l: AudioLoop

	func _init(a, nodo: Node) -> void:
		n = nodo
		var dove: Node = null
		for prop in [&"schermo_path", &"luce_path"]:
			var path = nodo.get(prop)
			if path is NodePath and not (path as NodePath).is_empty():
				dove = nodo.get_node_or_null(path)
				if dove is Node3D:
					break
		if dove is Node3D and nodo.has_method(&"mostra_neve_attiva"):
			l = a.crea_loop(&"crt_neve_loop", dove)

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		if l:
			l.volume = 1.0 if bool(n.call(&"mostra_neve_attiva")) else 0.0
		return true


## Le paratie della camera delle onde (Paratia): motore e catene mentre scende, colpo in fondo.
class AudioParatia:
	var n: Node
	var l: AudioLoop
	var pannello: Node3D

	func _init(a, nodo: Node) -> void:
		n = nodo
		var path = nodo.get(&"pannello_path")
		if path is NodePath and not (path as NodePath).is_empty():
			pannello = nodo.get_node_or_null(path) as Node3D
		if pannello:
			l = a.crea_loop(&"paratia_scende_loop", pannello)
		if nodo.has_signal(&"chiusa"):
			nodo.connect(&"chiusa", func():
				if is_instance_valid(pannello) and pannello.is_inside_tree():
					# il colpo in fondo: più grave e forte di una porta (si sente fino alla sala pompe)
					a.suona(&"porta_chiusa", pannello.global_position, 6.0, 0.7))

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		if l:
			l.volume = 1.0 if bool(n.get(&"in_movimento")) else 0.0
		return true


## La tappa 8 (LeiSbuca): la fossa che ribolle mentre l'acqua risale nelle vasche basse; tace
## quando lei scivola sotto. Lei che sbuca e che scivola sotto li suona lo script della scena.
## Se resta affacciata più a lungo di lei_sbuca (aspetta che la guardi bene), riparte piano il
## suo respiro col rantolo: il pezzo finale di lei_sbuca, ripetuto in dissolvenza incrociata
## (nessun suono nuovo), finché non scivola sotto.
class AudioLei:
	## Il pezzo di lei_sbuca col rantolo e l'ultimo respiro (s), la dissolvenza tra un giro e
	## l'altro, da quando sbuca a quando comincia (lei_sbuca dura 7,6 s) e quanto più piano.
	const RESPIRO_DA := 3.6
	const RESPIRO_A := 6.9
	const RESPIRO_DISSOLVENZA := 0.7
	const RESPIRO_DOPO := 6.8
	const RESPIRO_DB := -5.0

	var n: Node
	var l: AudioLoop
	var prima := -1.0
	var sale_t := 0.0
	var sotto: Array = []
	var fase_sbuca = null
	var fase_guarda = null
	var fase_prima = null
	var affacciata_t := 0.0
	## I due player del respiro (si passano il testimone), il loro volume (0..1), dove sono arrivati.
	var respiro: Array[AudioStreamPlayer3D] = []
	var gain := [0.0, 0.0]
	var meta := [0.0, 0.0]
	var testina := [0.0, 0.0]
	var di_turno := -1
	var base_db := 0.0

	func _init(a, nodo: Node) -> void:
		n = nodo
		var punto := nodo.get(&"punto_sbuca") as Node3D
		var holder := Node3D.new()
		holder.name = "AudioFossa"
		if punto:
			# la fossa è davanti al punto in cui sbuca (+Z locale): lì risalgono le bolle
			holder.position = Vector3(0.0, 0.0, 1.0)
			punto.add_child(holder)
		else:
			nodo.add_child(holder)
		l = a.crea_loop(&"fossa_ribolle_loop", holder)
		if l:
			l.rapidita_volume = 1.5
		var s: Script = nodo.get_script()
		var fasi: Dictionary = s.get_script_constant_map().get("Fase", {}) if s else {}
		for k in ["SCIVOLA", "FUGA", "FINITA", "PRESA"]:
			if fasi.has(k):
				sotto.append(fasi[k])
		fase_sbuca = fasi.get("SBUCA")
		fase_guarda = fasi.get("GUARDA")
		# Il respiro viene dalla sua testa, sopra il bordo (come lei_sbuca, dal punto in cui sbuca).
		var t: Array = a.taratura(&"lei_sbuca")
		base_db = float(t[1])
		var testa := Node3D.new()
		testa.name = "AudioRespiro"
		if punto:
			testa.position = Vector3(0.0, 1.6, 1.8)
			punto.add_child(testa)
		else:
			nodo.add_child(testa)
		for i in 2:
			var p := AudioStreamPlayer3D.new()
			p.name = "Respiro%d" % i
			p.stream = a.stream_di(&"lei_sbuca")
			p.bus = t[0]
			p.unit_size = float(t[2]) if float(t[2]) > 0.0 else 3.0
			p.max_distance = float(t[3]) if float(t[3]) > 0.0 else 40.0
			testa.add_child(p)
			respiro.append(p)

	func aggiorna(a, delta: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		var tot := 0.0
		var vasche = n.get(&"vasche")
		if vasche is Array:
			for v in vasche:
				if is_instance_valid(v):
					tot += float(v.get(&"fill"))
		sale_t = 0.4 if prima >= 0.0 and tot > prima + 1e-7 else maxf(0.0, sale_t - delta)
		prima = tot
		var fase = n.get(&"fase")
		if l:
			var acceso: bool = sale_t > 0.0 and bool(n.get(&"abilitata")) and not (fase in sotto)
			l.volume = 1.0 if acceso else 0.0
		# Da quando è sbucata (o da quando è affacciata, se non l'abbiamo vista sbucare).
		if fase != fase_prima and (fase == fase_sbuca or (fase == fase_guarda and fase_prima != fase_sbuca)):
			affacciata_t = 0.0
		fase_prima = fase
		if fase == fase_sbuca or fase == fase_guarda:
			affacciata_t += delta
		_respiro(a, delta, fase == fase_guarda and fase_guarda != null and affacciata_t >= RESPIRO_DOPO)
		return true

	## Il respiro col rantolo mentre aspetta: un giro di RESPIRO_DA..RESPIRO_A di lei_sbuca, il giro
	## dopo che entra mentre il primo sfuma.
	func _respiro(a, delta: float, vuole: bool) -> void:
		var vero := AudioLoop.riproduzione_attiva()
		if vuole:
			if di_turno < 0 or testina[di_turno] >= RESPIRO_A - RESPIRO_DISSOLVENZA:
				var j := 1 if di_turno == 0 else 0
				var da := RESPIRO_DA + randf_range(-0.15, 0.15)
				testina[j] = da
				gain[j] = 0.0
				meta[j] = 1.0
				if di_turno >= 0:
					meta[di_turno] = 0.0
				di_turno = j
				respiro[j].volume_db = -80.0
				if vero:
					respiro[j].play(da)
				a.conteggio[&"lei_respiro"] = int(a.conteggio.get(&"lei_respiro", 0)) + 1
		elif di_turno >= 0:
			meta[0] = 0.0
			meta[1] = 0.0
			di_turno = -1
		for i in 2:
			if gain[i] <= 0.0 and meta[i] <= 0.0:
				continue
			# entra in RESPIRO_DISSOLVENZA; quando lei va sotto sfuma in fretta
			var rapidita := 1.0 / RESPIRO_DISSOLVENZA if (meta[i] > gain[i] or vuole) else 2.5
			gain[i] = move_toward(gain[i], meta[i], delta * rapidita)
			testina[i] += delta
			if gain[i] <= 0.0:
				respiro[i].stop()
			else:
				respiro[i].volume_db = base_db + RESPIRO_DB + linear_to_db(gain[i])


## La piscina a onde (tappa 5, PiscinaOnde), suoni scelti dall'utente il 16 ottobre:
##  - il gorgo (piscina_svuota_loop) dove aspira lo zaino (WaterPack.suck_point), finché il livello
##    della vasca scende; il tono sale un po' quando l'acqua è poca;
##  - piscina_vuota quando la vasca si svuota ("emptied"), se l'acqua stava scendendo (non quando
##    si riparte con la piscina già vuota);
##  - il pulsante della botola: su "pulsante_attivato" lo scatto e il jingle
##    (pulsante_botola_attiva) e il lampeggiante che prende giri (tono da TONO_FERMO a 1); il bi-bu a
##    ogni lampo (pulsante_botola_bibu) è spento dalla v0.3.2 (BIBU): col segnale "lampeggio" se c'è, se no ogni
##    PERIODO_LAMPO secondi; il lampo che arriva insieme al jingle non fa il bi-bu (il primo è al
##    lampo dopo). attivo e premuto() si rileggono a ogni fotogramma: quando il pulsante è premuto
##    il lampeggiante si ferma; ripartendo da un checkpoint gira (o tace) da solo.
class AudioPiscina:
	const TONO_PIENA := 1.0
	const TONO_VUOTA := 1.12
	const PERIODO_LAMPO := 1.6
	const TONO_FERMO := 0.35
	## piscina_vuota solo se l'acqua scendeva da meno di tanti secondi.
	const SCESA_DA_POCO := 3.0
	## Dopo lo scatto e il jingle, per tanti secondi niente bi-bu (si sovrapporrebbe al jingle).
	const DOPO_JINGLE := 1.2
	## Il bi-bu a ogni lampo (tolto dopo la prova della v0.3.2).
	const BIBU := false

	var audio
	var n: Node
	var vasca: Node
	var gorgo: AudioLoop
	var gorgo_punto: Node3D
	var lampeggiante: AudioLoop
	var pulsante: Node3D
	var prima := -1.0
	var piena := 0.0
	var scende_t := 0.0
	var da_quando_scende := 1000.0
	var gira := false
	var con_lampi := false
	var lampo_t := 0.0
	var da_attivazione := 1000.0

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo
		var v = nodo.get(&"vasca")
		if v is Node:
			vasca = v
			vasca.set_meta(&"_audio_piscina", true)
			if vasca.has_signal(&"emptied"):
				vasca.connect(&"emptied", _su_vuota)
		gorgo_punto = Node3D.new()
		gorgo_punto.name = "AudioGorgo"
		gorgo_punto.top_level = true
		nodo.add_child(gorgo_punto)
		if vasca is Node3D:
			gorgo_punto.global_position = (vasca as Node3D).global_position
		gorgo = a.crea_loop(&"piscina_svuota_loop", gorgo_punto)
		var p = nodo.get(&"pulsante")
		pulsante = (p as Node3D) if p is Node3D else (nodo as Node3D)
		var luce := nodo.get_node_or_null(^"SegnalePulsante") as Node3D
		lampeggiante = a.crea_loop(&"pulsante_botola_lampeggiante_loop", luce if luce else pulsante)
		if lampeggiante:
			lampeggiante.rapidita_tono = 2.5
		if nodo.has_signal(&"pulsante_attivato"):
			nodo.connect(&"pulsante_attivato", _su_attivato)
		if nodo.has_signal(&"lampeggio"):
			con_lampi = true
			nodo.connect(&"lampeggio", _su_lampo)

	func _premuto() -> bool:
		return n.has_method(&"premuto") and bool(n.call(&"premuto"))

	func _su_attivato() -> void:
		if is_instance_valid(pulsante):
			audio.suona(&"pulsante_botola_attiva", pulsante.global_position)
		_gira(true)
		lampo_t = 0.0
		da_attivazione = 0.0

	func _su_lampo() -> void:
		# Prova della v0.3.2: il bi-bu ripetuto a ogni lampo era una "musichetta in loop che dà molto
		# fastidio". Resta solo il jingle dell'attivazione, una volta; il bi-bu si riaccende con BIBU.
		if BIBU and gira and da_attivazione >= DOPO_JINGLE and is_instance_valid(pulsante):
			audio.suona(&"pulsante_botola_bibu", pulsante.global_position)

	func _su_vuota() -> void:
		if da_quando_scende < SCESA_DA_POCO and is_instance_valid(gorgo_punto):
			audio.suona(&"piscina_vuota", gorgo_punto.global_position)

	## Il lampeggiante si accende: da fermo prende giri (il tono sale), se no gira già.
	func _gira(da_fermo: bool) -> void:
		gira = true
		if lampeggiante:
			if da_fermo:
				lampeggiante.salta(0.001, TONO_FERMO)
			lampeggiante.volume = 1.0
			lampeggiante.tono = 1.0

	## Il pulsante è stato colpito: il motorino si ferma (cala di tono mentre sfuma).
	func _ferma() -> void:
		gira = false
		if lampeggiante:
			lampeggiante.volume = 0.0
			lampeggiante.tono = TONO_FERMO

	func aggiorna(_a, delta: float) -> bool:
		if not is_instance_valid(n):
			return false
		if not n.is_inside_tree():
			return true
		da_attivazione += delta
		if is_instance_valid(vasca):
			var fill := float(vasca.get(&"fill"))
			piena = maxf(piena, fill)
			var scende := prima >= 0.0 and fill < prima - 0.000001
			prima = fill
			if scende:
				scende_t = 0.3
				da_quando_scende = 0.0
			else:
				scende_t = maxf(0.0, scende_t - delta)
				da_quando_scende += delta
			if gorgo:
				gorgo.volume = 1.0 if scende_t > 0.0 else 0.0
				gorgo.tono = lerpf(TONO_VUOTA, TONO_PIENA, clampf(fill / maxf(piena, 0.0001), 0.0, 1.0))
				var g = audio._giocatore
				var pack = g.get(&"water_pack") if is_instance_valid(g) else null
				if pack is Node and bool(pack.get(&"is_sucking")):
					gorgo_punto.global_position = pack.get(&"suck_point")
		var deve := bool(n.get(&"attivo")) and not _premuto()
		if deve and not gira:
			_gira(false)
		elif gira and not deve:
			_ferma()
		if gira and not con_lampi:
			lampo_t += delta
			if lampo_t >= PERIODO_LAMPO:
				lampo_t -= PERIODO_LAMPO
				_su_lampo()
		return true


## Le micro medusine luminose della piscina a onde (tappa 5, Medusine), suoni scelti dall'utente
## il 16 ottobre, appena percettibili: un grappolo di tintinnii di vetro quando una entra
## nell'ugello (medusina_aspirata) e la cascata quando escono col getto (medusine_sparate, al
## massimo una ogni INTERVALLO_SPARATE secondi anche se ne escono tante insieme). Usa i segnali
## "aspirata" e "sparata" (posizione) se ci sono; se no legge stati() e posizioni(): il passaggio a
## NELLO_ZAINO è un'aspirata, quello da NELLO_ZAINO a IN_VOLO una sparata.
class AudioMedusine:
	const INTERVALLO_ASPIRATA := 0.07
	const INTERVALLO_SPARATE := 1.2

	var audio
	var n: Node
	var con_segnali := false
	var nello_zaino := -1
	var in_volo := -1
	var prima := PackedInt32Array()

	func _init(a, nodo: Node) -> void:
		audio = a
		n = nodo
		if nodo.has_signal(&"aspirata") and nodo.has_signal(&"sparata"):
			con_segnali = true
			nodo.connect(&"aspirata", func(pos: Vector3): _aspirata(pos))
			nodo.connect(&"sparata", func(pos: Vector3): _sparata(pos))
		var s: Script = nodo.get_script()
		var stato = s.get_script_constant_map().get("Stato", {}) if s else {}
		if stato is Dictionary:
			nello_zaino = int(stato.get("NELLO_ZAINO", -1))
			in_volo = int(stato.get("IN_VOLO", -1))

	func _aspirata(pos: Vector3) -> void:
		audio.suona_limitato("medusina_aspirata", INTERVALLO_ASPIRATA, &"medusina_aspirata", pos)

	func _sparata(pos: Vector3) -> void:
		audio.suona_limitato("medusine_sparate", INTERVALLO_SPARATE, &"medusine_sparate", pos)

	func aggiorna(_a, _d: float) -> bool:
		if not is_instance_valid(n):
			return false
		if con_segnali or not n.is_inside_tree() or not n.has_method(&"stati"):
			return true
		var ora: PackedInt32Array = n.call(&"stati")
		if ora.size() == prima.size():
			var pos := PackedVector3Array()
			for i in ora.size():
				if ora[i] == prima[i]:
					continue
				var dentro: bool = ora[i] == nello_zaino
				var fuori: bool = ora[i] == in_volo and prima[i] == nello_zaino
				if not dentro and not fuori:
					continue
				if pos.is_empty():
					pos = n.call(&"posizioni")
				if i < pos.size():
					if dentro:
						_aspirata(pos[i])
					else:
						_sparata(pos[i])
		prima = ora
		return true
