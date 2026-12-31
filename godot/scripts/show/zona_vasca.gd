class_name ZonaVasca
extends Node3D
## Chi carica la vasca dello show: sta nell'origine della sala (lo mette RisalitaGioco, con le quinte). La chiede al thread
## quando nel teatro d'ombre si arriva in fondo, la costruisce un pezzo per fotogramma, e la toglie quando il giocatore è
## nel corridoio d'uscita con la saracinesca chiusa alle spalle. Finché non è pronta il vano sopra la tribuna resta buio.

const SCENA := "res://scenes/show/vasca_show.tscn"
const SALA := "res://assets/ambiente/sala/sala_architettura_"
const MATTONI := "res://addons/acqua/textures/superfici/piastrelle_pavimento"
const RISORSE := ["res://assets/show/medusa_show.res", "res://assets/show/cartone.jpg", "res://assets/show/fondale.jpg",
	"res://assets/show/assi_col.jpg", "res://assets/show/assi_nrm.jpg", "res://assets/show/assi_orm.jpg", "res://assets/fiume_lento/ciabatta.glb",
	"res://assets/fiume_lento/altoparlante.glb", "res://assets/fiume_lento/salvagente.glb", "res://assets/show/velluto_col.jpg", "res://assets/show/velluto_nrm.jpg",
	"res://assets/models/medusa/medusa_spot.res", "res://assets/models/medusa/medusa_tentacoli_bagnata.tres",
	SALA + "cemento_col.jpg", SALA + "cemento_nrm.jpg", SALA + "cemento_orm.jpg", SALA + "metallo_col.jpg", SALA + "metallo_verniciato_nrm.jpg",
	SALA + "metallo_verniciato_orm.jpg", MATTONI + "_albedo.jpg", MATTONI + "_normal.jpg", MATTONI + "_orh.jpg"]
const ZONA := &"vasca_show"
## Dal secondo segno del teatro d'ombre in poi.
const ORDINE_DA := 154
const ORDINE_A := 160
## Il volume della zona nel mondo (tribuna, vasca, palco, galleria).
const VOLUME := AABB(Vector3(-64.4, -7.0, -27.0), Vector3(28.8, 19.0, 48.6))

## Gli ordini delle tappe dello show, e dove sta la vasca nel mondo.
const ORDINI := {&"tribuna": 156, &"bordo": 157, &"isola": 158, &"palco": 159}
const POSTO_NEL_MONDO := Vector3(-48, 0, -5)

## (VascaShow, che qui non si nomina: si porta dietro tutto lo show, e la sala lo compilerebbe prima di aprirsi)
var vasca: Node3D
var uscita: UscitaShow
var _buio: StaticBody3D
var _gola: StaticBody3D
var _chiesta := false
var _nasce := false
var _tenute: Array[Resource] = []


func _ready() -> void:
	AttesaZone.non_pronta(ZONA)
	_fai_buio()
	uscita = UscitaShow.new()
	uscita.name = "Uscita"
	add_child(uscita)
	if GameState.is_restoring():
		if _oltre():
			uscita.chiudi(true)
		elif _ordine() >= ORDINI[&"tribuna"] and _ordine() < ORDINE_A:
			_subito()


func _ordine() -> int:
	return int(GameState.snapshot.get("order", -1))


## Lo show è finito: si riparte dal corridoio d'uscita, o da più avanti.
func _oltre() -> bool:
	return _ordine() >= ORDINE_A or String(GameState.snapshot.get("checkpoint", "")) == "show_uscita"


## Il vano è chiuso finché la vasca non c'è: qui solo la barriera, quello che si vede è la quinta di show-quinte. La gola fra i
## due muri compare con la vasca (prima non avrebbe niente a cui stare attaccata).
func _fai_buio() -> void:
	_buio = StaticBody3D.new()
	_buio.name = "BuioVasca"
	_buio.collision_layer = Layers.WORLD
	_buio.collision_mask = 0
	add_child(_buio)
	var q := Vector3(-48.0, 3.75, 21.2)
	Graybox.box_shape(_buio, Vector3(1.2, 2.3, 0.04), q)
	# la gola fra il muro del teatro (fino a z 21,5) e quello della vasca (da z 21,4): soglia, fianchi e architrave
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.09, 0.075, 0.07)
	legno.roughness = 0.8
	var gola := StaticBody3D.new()
	_gola = gola
	gola.visible = false
	gola.name = "Gola"
	gola.collision_layer = Layers.WORLD
	gola.collision_mask = 0
	add_child(gola)
	for v: Array in [["Soglia", Vector3(1.5, 0.2, 0.3), Vector3(-48.0, 2.502, 21.45)], ["Fianco1", Vector3(0.12, 2.3, 0.3), Vector3(-48.655, 3.75, 21.45)],
			["Fianco2", Vector3(0.12, 2.3, 0.3), Vector3(-47.345, 3.75, 21.45)], ["Architrave", Vector3(1.5, 0.12, 0.3), Vector3(-48.0, 4.83, 21.45)]]:
		PezziVasca.box(gola, v[1], v[2], legno, v[0])
		Graybox.box_shape(gola, v[1], v[2])


func _pronta(si: bool) -> void:
	_gola.visible = si
	_buio.process_mode = Node.PROCESS_MODE_DISABLED if si else Node.PROCESS_MODE_INHERIT
	if si:
		AttesaZone.pronta(ZONA)
	else:
		AttesaZone.non_pronta(ZONA)


## Tutta insieme, dietro lo schermo nero della ripartenza.
func _subito() -> void:
	var z := (load(SCENA) as PackedScene).instantiate() as Node3D
	z.name = "VascaShow"
	z.aspetta_giocatore = true
	z.position = POSTO_NEL_MONDO
	add_child(z)
	_entra(z)


func _entra(z: Node3D) -> void:
	vasca = z
	z.uscito.connect(_su_uscito)
	uscita.collega(z)
	CodaSala.dopo(self, GameState.ripristina.bind(z))
	_pronta(true)


func _process(_delta: float) -> void:
	var p: Node3D = GameState.player if GameState.player and is_instance_valid(GameState.player) else null
	if p == null or Game.uscendo or GameState.is_dying:
		return
	var d := p.global_position.distance_to(p.global_position.clamp(VOLUME.position, VOLUME.end))
	if vasca == null:
		if not _nasce and not uscita.chiusa and _ordine() >= ORDINE_DA and _ordine() < ORDINE_A and d < 30.0:
			_chiedi()
	elif uscita.chiusa and p.global_position.z > UscitaShow.Z_SARACINESCA + 1.0:
		_togli()
	else:
		var si := d < 14.0
		if vasca.visible != si:
			vasca.visible = si


func _chiedi() -> void:
	if not _chiesta:
		_chiesta = true
		for r: String in [SCENA] + RISORSE:
			var st := Game.stato_thread(r)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS and st != ResourceLoader.THREAD_LOAD_LOADED:
				Game.carica_in_thread(r)
		return
	for r: String in [SCENA] + RISORSE:
		if Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_nasce = true
	_chiesta = false
	var scena: PackedScene
	for r: String in [SCENA] + RISORSE:
		var q: Resource = ResourceLoader.load_threaded_get(r) if Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_LOADED else load(r)
		if r == SCENA:
			scena = q as PackedScene
		else:
			_tenute.append(q)
	var z := scena.instantiate() as Node3D
	z.name = "VascaShow"
	z.costruzione_a_pezzi = true
	z.aspetta_giocatore = true
	z.position = POSTO_NEL_MONDO
	z.visible = false
	z.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.in_costruzione(z)
	add_child(z)
	await z.costruisci_a_pezzi()
	if not _viva(z):
		return
	await RiscaldamentoShader.disegna_fuori_vista(z, get_viewport(), 4)
	if not _viva(z):
		return
	z.process_mode = Node.PROCESS_MODE_INHERIT
	z.visible = true
	_nasce = false
	_tenute.clear()
	_entra(z)


func _viva(z: Node) -> bool:
	if is_instance_valid(self) and is_instance_valid(z) and z.is_inside_tree():
		return true
	_nasce = false
	return false


func _togli() -> void:
	GameState.parcheggia(vasca)
	remove_child(vasca)
	vasca.queue_free()
	vasca = null
	_pronta(false)


func _su_uscito() -> void:
	uscita.chiudi(false)


## Per la ripartenza e l'uscita (SalaPrincipale.lavori_in_corso, attraverso RisalitaGioco).
func lavori_in_corso() -> bool:
	return _nasce


## Vero quando il giocatore è già nella vasca: le quinte si possono togliere.
static func quinte_finite() -> bool:
	return int(GameState.snapshot.get("order", -1)) >= ORDINI[&"bordo"]
