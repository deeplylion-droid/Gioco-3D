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
## Sotto questa misura (m) la forma usa la versione «netta», col bordo bianco largo e pieno (i quadratini del cartello
## delle pozze, i disegni dei bambini: richiesta del coordinatore del 17 dicembre, «fai il contorno bianco più spesso e
## più netto»).
const NETTA_SOTTO := 0.15
## Lo strato delle superfici su cui una forma deve proiettare da sola ([method metti_su_uv]): un foglio sul vetro, il
## mosaico sotto un giocattolo, lo schema sul muro. La forma prende solo le mesh con questo strato, così non finisce
## sul vetro, sull'acqua o sul giocattolo che ci passa sopra. Le mesh lo hanno in più dei loro strati (Strati.metti).
const STRATO := 1 << 11


## Vero se l'opzione è accesa.
static func accese() -> bool:
	return bool(Grafica.valore(OPZIONE))


## La forma del colore [param colore] (nome come nei pigmenti, per esempio "giallo"), o "" se non ne ha.
static func forma_di(colore: String) -> String:
	return String(FORME.get(colore, ""))


static func texture_di(colore: String, netta := false) -> Texture2D:
	var p := DIR + ("forma_%s_netta.png" if netta else "forma_%s.png") % colore
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Mette la forma del colore [param colore] come Decal figlio di [param padre], con la trasformazione [param dove]
## (locale a padre: l'asse -Y del Decal è la direzione in cui proietta, verso la superficie; la cima della forma va
## verso -Z) e larga [param misura] m; proietta sulle mesh degli strati [param strati].
## Sotto [constant NETTA_SOTTO], o con [param netta], usa la versione netta. Ritorna il Decal (null se il colore non ha
## forma).
static func metti(padre: Node3D, dove: Transform3D, colore: String, misura: float, spessore := 0.12, strati := 1,
		netta := false) -> Decal:
	var t := texture_di(colore, netta or misura < NETTA_SOTTO)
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


## La rotazione di una forma su una superficie che guarda verso [param fuori] (l'asse Y del Decal), con la cima verso
## [param su]: X è la destra di chi la guarda.
static func girata(fuori: Vector3, su := Vector3.UP) -> Basis:
	var y := fuori.normalized()
	var cima := (su - y * y.dot(su)).normalized()
	return Basis(y.cross(-cima), y, -cima)


## Accende o spegne tutte le forme dell'albero secondo l'opzione (Grafica la chiama quando l'opzione cambia). Le forme
## che il gioco tiene spente ([method mostra], per esempio il risultato del miscuglio non ancora deciso) restano spente.
static func aggiorna(albero: SceneTree) -> void:
	if albero == null:
		return
	var si := accese()
	for n in albero.get_nodes_in_group(GRUPPO):
		if n is Node3D or n is CanvasItem:
			n.visible = si and bool(n.get_meta(&"in_gioco", true))


## Per le forme che dipendono da come sta l'enigma (il risultato del miscuglio, la spia della piscina): [param si] dice
## se adesso la forma c'è; si vede se c'è e l'opzione è accesa.
static func mostra(forma: Node, si: bool) -> void:
	if forma == null:
		return
	forma.set_meta(&"in_gioco", si)
	if forma is Node3D or forma is CanvasItem:
		forma.visible = si and accese()


## La forma che c'è adesso nel gioco: l'opzione non conta (per i test).
static func in_gioco(forma: Node) -> bool:
	return forma != null and bool(forma.get_meta(&"in_gioco", true))


## Dove sta il punto [param uv] della texture sulla mesh [param mi] (prima superficie), come trasformazione per una forma
## ([method metti]), nel sistema di [param mi]: l'origine sul punto, l'asse Y lungo la normale (fuori dalla superficie),
## -Z verso la cima della texture (v che cala), X verso destra (u che cresce). null se [param uv] non è sulla mesh.
static func punto_uv(mi: MeshInstance3D, uv: Vector2) -> Variant:
	if mi == null or mi.mesh == null:
		return null
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var t: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var nn = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var n_tri := (idx as PackedInt32Array).size() / 3 if idx != null else v.size() / 3
	for k in n_tri:
		var i0: int = idx[k * 3] if idx != null else k * 3
		var i1: int = idx[k * 3 + 1] if idx != null else k * 3 + 1
		var i2: int = idx[k * 3 + 2] if idx != null else k * 3 + 2
		var a := t[i0]
		var e1 := t[i1] - a
		var e2 := t[i2] - a
		var det := e1.x * e2.y - e1.y * e2.x
		if absf(det) < 1e-12:
			continue
		var q := uv - a
		var b1 := (q.x * e2.y - q.y * e2.x) / det
		var b2 := (e1.x * q.y - e1.y * q.x) / det
		if b1 < -1e-5 or b2 < -1e-5 or b1 + b2 > 1.0 + 1e-5:
			continue
		var p := v[i0] + (v[i1] - v[i0]) * b1 + (v[i2] - v[i0]) * b2
		# le derivate della posizione lungo u e v nel triangolo
		var d1 := v[i1] - v[i0]
		var d2 := v[i2] - v[i0]
		var dpdu := (d1 * e2.y - d2 * e1.y) / det
		var dpdv := (d2 * e1.x - d1 * e2.x) / det
		var normale := d1.cross(d2).normalized()
		if nn != null and (nn as PackedVector3Array).size() == v.size():
			var nv := ((nn[i0] as Vector3) * (1.0 - b1 - b2) + (nn[i1] as Vector3) * b1 + (nn[i2] as Vector3) * b2).normalized()
			normale = nv
		elif normale.dot(dpdu.cross(-dpdv)) < 0.0:
			normale = -normale
		# (X è la destra di chi guarda la superficie dal lato della normale: la forma non è mai specchiata)
		var su := (-dpdv - normale * normale.dot(-dpdv)).normalized()
		var dx := normale.cross(-su)
		return Transform3D(Basis(dx, normale, -su).orthonormalized(), p)
	return null


## Mette la forma del colore [param colore] sul punto [param uv] della texture della mesh [param mi] (un disegno, lo
## schema delle pompe, il mosaico di un cerchio), larga [param misura] m e diritta come la texture. È figlia di
## [param mi] (si muove con lei) ma senza la sua scala; proietta solo su [param mi], che prende lo strato
## [constant STRATO]. [param mi] deve essere già nella scena. [param netta]: la versione netta anche sopra
## [constant NETTA_SOTTO]. Ritorna il Decal (null se uv non è sulla mesh).
static func metti_su_uv(mi: MeshInstance3D, uv: Vector2, colore: String, misura: float, spessore := 0.04,
		netta := false) -> Decal:
	var xf = punto_uv(mi, uv)
	if xf == null:
		push_warning("FormeColori: uv %s fuori da %s" % [uv, mi.name if mi else "null"])
		return null
	Strati.metti(mi, mi.layers | STRATO)
	var d := metti(mi, Transform3D.IDENTITY, colore, misura, spessore, STRATO, netta)
	if d:
		var g := mi.global_transform * (xf as Transform3D)
		d.global_transform = Transform3D(g.basis.orthonormalized(), g.origin)
	return d
