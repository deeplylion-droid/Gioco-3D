import os
R='/home/user/Gioco-3D/'
vive={
1:"Premi e in 33 ms l'acqua è fuori: quasi 3 litri in 0,18 s, la lancia scatta, la lamiera a 12 m fa gong. Colpisci dove guardi, anche al buio e correndo. In 1,6 s l'ago fa tic: colpo pronto.",
2:"Dopo il blackout bevi la sua acqua rosa: è l'unica luce. Batte più forte quando lei si avvicina e si spegne da sola 1,5 s prima che esca. La copri con la mano, il rosa filtra fra le dita.",
3:"Acqua chiara in faccia: va sotto. La sua acqua: chiude l'occhio, beve, canticchia, hai 3 secondi. Niente luce né rumore: ti cerca e ti perde, e il suo occhio te lo dice.",
4:"Accovacciato e immobile trattieni il fiato da solo: il mondo si ovatta, restano il cuore e le gocce. Lei ti sfiora, raddrizza una ciabatta. Se hai corso, il fiato ti scappa prima.",
5:"Nel tunnel tieni premuto e in 0,24 s guardi dietro mentre le gambe corrono avanti: lei è a 8 metri, un colpo in faccia, lasci, il gommone è a 2 metri. Il joypad batte con la sua luce.",
6:"Dal primo litro il bersaglio trema, la nota sale, la corona del mirino si chiude, il sole di pastello sorride; 60 ms di silenzio e clac. Niente più scritte sul serbatoio.",
7:"Apri a strisce, col getto, un vetro nero di alghe: prima una luce, poi un corridoio, poi, dove hai appena pulito, un occhio.",
8:"Ogni enigma risponde subito: la piscina cambia la stanza a ogni zainata, le turbine suonano la sigla, gli acquari cantano quando la tinta è giusta, le rotelle girano nei due sensi.",
9:"Sei fermo da due minuti: alle tue spalle rotola un pastello turchese e sul vetro compaiono quattro piccole impronte, una per puntino. Prima non c'erano.",
10:"Una cosa nuova ogni 8-10 minuti, e ogni verbo torna tre volte: al sicuro, con lei vicina, scelto da te. Alla fine posi la lancia e l'ultima luce rimasta è la sua.",
11:"Via subito la scritta «scena di morte provvisoria»; cadere costa 1,2 s, non 5. Tasti rimappabili, didascalie dei suoni, giroscopio, tre difficoltà, ripartenza sul posto in 1,5 s.",
12:"Non lo vede, ma lo sente: un giocatore finto coi limiti veri gioca da solo e dice dove ci si annoia, dove il joypad perde e quante cariche si respingono alla prima.",
}
for k,t in vive.items(): print(k,len(t),"OK" if len(t)<=200 else "TROPPO LUNGO")
f="""godot/scripts/player/water_pack.gd godot/scripts/player/water_stream.gd godot/addons/grafica/getto_potente.gd godot/addons/grafica/getto_nucleo.gdshader godot/assets/ambiente/ambiente_post_import.gd
godot/scripts/water/water_mix.gd godot/scripts/player/reservoir_gauge.gd godot/scripts/player/lance_rig.gd godot/addons/grafica/bava_rosa.gd godot/scripts/creature/acqua_di_lei.gd godot/scripts/environment/medusa_affacciata.gd
godot/scripts/water/water_hitbox.gd godot/scripts/player/player.gd godot/scripts/player/vibrazione.gd godot/scripts/player/interactor.gd godot/project.godot godot/tests/test_tunnel_carica.gd godot/scripts/mechanisms/water_button.gd
godot/scripts/ui/hud.gd godot/scripts/game/sala_inseguimento.gd godot/scripts/game/enigma_giocattoli.gd godot/scripts/game/piscina_onde.gd godot/scripts/mechanisms/cassaforte_rotelle.gd godot/scripts/game/enigma_pozze.gd
godot/scripts/game/enigma_acquari.gd godot/scripts/creature/bambino_sfuggita.gd godot/scripts/ui/death_sequence.gd godot/addons/grafica/menu_opzioni.gd godot/scripts/game/game_state.gd godot/tests/test_joypad.gd
godot/tests/camminatore.gd godot/scripts/creature/tuffo_lei.gd godot/addons/audio/audio.gd""".split()
import subprocess
albero=set(subprocess.run(["git","-C",R,"ls-tree","-r","--name-only","origin/main"],capture_output=True,text=True).stdout.split("\n"))
for x in f:
    if x not in albero or not os.path.exists(R+x): print("main:", x in albero, " cartella:", os.path.exists(R+x), x)
for n in ("risveglio_sala_pompe","tuffo_lei","piscina_onde","cassaforte"):
    print(n,[x for x in albero if n in x and x.endswith(".gd")][:3])
