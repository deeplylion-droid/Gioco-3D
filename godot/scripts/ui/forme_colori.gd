class_name FormeColori
extends RefCounted
## Le forme sui colori (build 0.6.0, «Le finiture»; GDD: «Aiuto per chi confonde i colori: sì. Un'opzione spenta
## all'inizio; i cerchi dei giocattoli tengono i loro colori»). Con l'opzione «Forme sui colori» (Grafica, scheda
## Immagine) accanto a ogni colore di un enigma compare la sua forma, sempre la stessa in tutto il gioco: un segno a
## pastello della mano del bambino col cubo (assets_src/forme_colori/genera_forme.py), col filo di luce propria dei
## suoi disegni, così si legge anche al buio. Spenta, il gioco è identico a prima: le forme ci sono ma sono nascoste.
##
## Nel mondo la forma è un Decal sulla superficie vera accanto alla cosa colorata (il bordo della pozza, la base
## dell'acquario...): niente di sospeso. Chi la mette chiama [method metti]; le forme stanno nel gruppo [constant GRUPPO]
## e si accendono e spengono da sole quando cambia l'opzione.

const GRUPPO := &"forme_colori"
const OPZIONE := "forme_colori"
## Colore (il nome usato dagli enigmi, come i pigmenti di WaterMix) -> forma.
const FORME := {
	# gli acquari, i giocattoli, le turbine (proposta approvata dal coordinatore)
	"giallo": "sole",
	"blu": "goccia",
	"rosso": "cuore",
	"verde": "foglia",
	# la stanza delle pozze e il suo cartello
	"arancione": "stella",
	"rosa": "fiore",
	"viola": "luna",
	"turchese": "pesce",
	"bianco_latte": "nuvola",
	# l'acqua torbida degli acquari (il miscuglio sbagliato)
	"torbida": "triangolo",
}
## Quanto brilla la forma da sola (come i disegni del bambino: si legge anche dove non arriva luce).
const LUCE := 0.35
const DIR := "res://assets/forme_colori/"


## Vero se l'opzione è accesa.
static func accese() -> bool:
	return bool(Grafica.valore(OPZIONE))


## La forma del colore [param colore] (nome come nei pigmenti, per esempio "giallo"), o "" se non ne ha.
static func forma_di(colore: String) -> String:
	return String(FORME.get(colore, ""))


static func texture_di(colore: String) -> Texture2D:
	var p := DIR + "forma_%s.png" % colore
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Mette la forma del colore [param colore] come Decal figlio di [param padre], con la trasformazione [param dove]
## (locale a padre: l'asse -Y del Decal è la direzione in cui proietta, verso la superficie; la cima della forma va
## verso -Z) e larga [param misura] m; proietta sulle mesh degli strati [param strati].
## Ritorna il Decal (null se il colore non ha forma).
static func metti(padre: Node3D, dove: Transform3D, colore: String, misura: float, spessore := 0.12, strati := 1) -> Decal:
	var t := texture_di(colore)
	if t == null:
		return null
	var d := Decal.new()
	d.name = "Forma_%s" % colore
	d.texture_albedo = t
	d.texture_emission = t
	d.emission_energy = LUCE
	d.size = Vector3(misura, spessore, misura)
	d.cull_mask = strati
	d.transform = dove
	d.set_meta(&"colore", colore)
	d.set_meta(&"forma", forma_di(colore))
	d.add_to_group(GRUPPO)
	d.visible = accese()
	padre.add_child(d)
	return d


## Accende o spegne tutte le forme dell'albero secondo l'opzione (Grafica la chiama quando l'opzione cambia).
static func aggiorna(albero: SceneTree) -> void:
	if albero == null:
		return
	var si := accese()
	for n in albero.get_nodes_in_group(GRUPPO):
		if n is Node3D or n is CanvasItem:
			n.visible = si
