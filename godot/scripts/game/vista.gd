class_name Vista
extends RefCounted
## Un solo «lo sta vedendo?» per tutto il gioco (reparto regista). Due domande diverse, da non confondere:
##
##   Vista.vede(nodo)          POTREBBE vederlo? Prudente: basta un pezzetto vicino all'inquadratura. È quella per
##                             spostare, far comparire o sparire qualcosa: si fa solo quando risponde falso.
##   Vista.guarda(punto, 12)   lo sta GUARDANDO? Il punto è vicino al centro dello sguardo e niente lo copre. È quella
##                             per far reagire qualcuno a chi lo fissa.
##
## Per «non lo vede da almeno 8 secondi» serve chi conta il tempo:
##   var _attesa := Vista.FuoriVista.new(sedia)
##   if _attesa.passo(delta) >= 8.0: ...                  # si azzera appena la sedia torna in vista
##
## Coprono la vista i corpi del livello «mondo». NON la coprono (si guarda attraverso) quelli che stanno nel gruppo
## [constant GRUPPO_TRASPARENTE], loro o un antenato, e quelli col nome da vetro, griglia, ringhiera o rete: se la vostra
## zona ha un corpo pieno davanti a qualcosa che si vede, mettetelo nel gruppo.
## Specchi e monitor non contano: chi mette uno specchio controlla da sé.

const GRUPPO_TRASPARENTE := &"si_vede_attraverso"
const NOMI_TRASPARENTI := ["vetro", "glass", "grigl", "grata", "ringhier", "parapett", "rete", "mancorrent", "corrimano", "cancell"]
## Gradi in più attorno all'inquadratura: quello che entra girandosi appena.
const MARGINE := 8.0
## Quanto vicino al punto cercato può fermarsi il raggio (la superficie dell'oggetto stesso).
const TOLLERANZA := 0.35
const RAGGI_MASSIMI := 6


## Vero se il giocatore potrebbe vedere [param nodo] adesso: un pezzo del suo ingombro è nell'inquadratura (più
## [param margine] gradi) e almeno un raggio ci arriva. Con [param muri] falso i muri non contano: solo l'inquadratura.
## Senza giocatore o camera nel livello: falso.
static func vede(nodo: Node3D, margine := MARGINE, muri := true) -> bool:
	if nodo == null or not is_instance_valid(nodo) or not nodo.is_inside_tree():
		return false
	return vede_scatola(ingombro(nodo), nodo, margine, muri)


## Come [method vede], per una posa che non c'è ancora: l'ingombro [param scatola] nel mondo. [param di] è l'oggetto (i
## suoi corpi non coprono la vista), o null.
static func vede_scatola(scatola: AABB, di: Node3D = null, margine := MARGINE, muri := true) -> bool:
	var cam := camera()
	if cam == null or not scatola_inquadrata(cam, scatola, margine):
		return false
	if not muri:
		return true
	var da := cam.global_position
	if scatola.grow(0.3).has_point(da):
		return true
	var centro := scatola.get_center()
	if libero(da, centro, di):
		return true
	# (gli angoli, appena dentro: di una cosa grande può spuntare un pezzo solo)
	for i in 8:
		if libero(da, centro.lerp(scatola.get_endpoint(i), 0.92), di):
			return true
	return false


## Un punto solo (un'impronta, una goccia), con lo stesso margine.
static func vede_punto(punto: Vector3, margine := MARGINE, muri := true) -> bool:
	return vede_scatola(AABB(punto - Vector3.ONE * 0.05, Vector3.ONE * 0.1), null, margine, muri)


## Vero se il giocatore sta guardando [param punto]: entro [param gradi] dal centro dello sguardo, entro
## [param lontano] metri e senza muri in mezzo.
static func guarda(punto: Vector3, gradi := 12.0, lontano := 40.0, di: Node3D = null) -> bool:
	var cam := camera()
	if cam == null:
		return false
	var verso := punto - cam.global_position
	if verso.length() > lontano or verso.length() < 0.01:
		return false
	return rad_to_deg((-cam.global_basis.z).angle_to(verso)) <= gradi and libero(cam.global_position, punto, di)


## La camera del giocatore, o null (nel menu, nei caricamenti).
static func camera() -> Camera3D:
	var albero := Engine.get_main_loop() as SceneTree
	if albero == null:
		return null
	var c := albero.root.get_camera_3d()
	return c if c and c.is_inside_tree() else null


## Vero se la scatola tocca la piramide dell'inquadratura allargata di [param margine] gradi. Esatto dal lato prudente:
## falso solo se la scatola sta tutta fuori da uno dei lati.
static func scatola_inquadrata(cam: Camera3D, scatola: AABB, margine := MARGINE) -> bool:
	var dim := cam.get_viewport().get_visible_rect().size
	var aspetto := dim.x / maxf(dim.y, 1.0)
	var mezzo := deg_to_rad(cam.fov) * 0.5
	var v: float
	var o: float
	if cam.keep_aspect == Camera3D.KEEP_HEIGHT:
		v = mezzo
		o = atan(tan(mezzo) * aspetto)
	else:
		o = mezzo
		v = atan(tan(mezzo) / maxf(aspetto, 0.01))
	v = minf(v + deg_to_rad(margine), PI * 0.5)
	o = minf(o + deg_to_rad(margine), PI * 0.5)
	# le normali verso dentro dei quattro lati, nello spazio della camera (che guarda verso -Z)
	var lati := [Vector3(cos(o), 0, -sin(o)), Vector3(-cos(o), 0, -sin(o)), Vector3(0, cos(v), -sin(v)), Vector3(0, -cos(v), -sin(v))]
	var inv := cam.global_transform.orthonormalized().affine_inverse()
	var angoli: Array[Vector3] = []
	for i in 8:
		angoli.append(inv * scatola.get_endpoint(i))
	# (tutta alle spalle: una scatola larga e vicina passerebbe i quattro lati anche da dietro)
	if angoli.all(func(a: Vector3): return a.z >= 0.0):
		return false
	for n: Vector3 in lati:
		if angoli.all(func(a: Vector3): return n.dot(a) < 0.0):
			return false
	return angoli.any(func(a: Vector3): return -a.z < cam.far)


## Niente di opaco fra [param da] e [param a] (i corpi di [param di] non contano).
static func libero(da: Vector3, a: Vector3, di: Node3D = null) -> bool:
	var albero := Engine.get_main_loop() as SceneTree
	var spazio := albero.root.world_3d.direct_space_state if albero and albero.root.world_3d else null
	if spazio == null or da.is_equal_approx(a):
		return true
	var q := PhysicsRayQueryParameters3D.create(da, a, Layers.WORLD)
	var fuori: Array[RID] = []
	for i in RAGGI_MASSIMI:
		q.exclude = fuori
		var urto := spazio.intersect_ray(q)
		if urto.is_empty() or (urto.position as Vector3).distance_to(a) < TOLLERANZA:
			return true
		var c := urto.collider as Node
		if not (trasparente(c) or (di != null and c != null and (c == di or di.is_ancestor_of(c)))):
			return false
		fuori.append(urto.rid)
	return true


static func trasparente(corpo: Node) -> bool:
	var n := corpo
	# (il corpo, il suo oggetto e il gruppo dell'oggetto: più su i nomi sono delle zone, non delle cose)
	for i in 3:
		if n == null:
			return false
		if n.is_in_group(GRUPPO_TRASPARENTE):
			return true
		var nome := String(n.name).to_lower()
		for t: String in NOMI_TRASPARENTI:
			if nome.contains(t):
				return true
		n = n.get_parent()
	return false


## L'ingombro nel mondo di quello che si disegna in [param nodo] e nei suoi figli; senza niente da disegnare, 20 cm
## attorno al nodo.
static func ingombro(nodo: Node3D) -> AABB:
	var somma := AABB()
	var c_e := false
	var pila: Array[Node] = [nodo]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is GeometryInstance3D:
			var b := (n as GeometryInstance3D).global_transform * (n as GeometryInstance3D).get_aabb()
			somma = somma.merge(b) if c_e else b
			c_e = true
		pila.append_array(n.get_children())
	return somma if c_e else AABB(nodo.global_position - Vector3.ONE * 0.1, Vector3.ONE * 0.2)


## Conta da quanto un oggetto non è in vista.
class FuoriVista extends RefCounted:
	var nodo: Node3D
	var secondi := 0.0

	func _init(di: Node3D) -> void:
		nodo = di

	## Da chiamare a ogni passo: i secondi di fila fuori vista (0 mentre si vede).
	func passo(delta: float) -> float:
		secondi = 0.0 if not is_instance_valid(nodo) or Vista.vede(nodo) else secondi + delta
		return secondi
