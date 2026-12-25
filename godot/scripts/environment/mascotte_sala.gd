class_name MascotteSala
extends Node3D
## Le statue-mascotte e il nome di Jilly Jubilee nella sala principale (scelte dell'utente del 19
## ottobre, docs/riscontri/2026-10-19_scelte.md; GDD, "Nuove mascotte" e "Il suo nome è Jilly Jubilee").
## - Statue di vetroresina: lo squalo A in S2, sul bordo est della piscina a onde accanto alla sedia del
##   bagnino; il polpo A in A3, all'ingresso dell'area bimbi; il polpo B in B1, nell'area bimbi contro il
##   muro ovest accanto al fungo. Hanno una collisione che segue la forma della statua.
## - Stile B, molto invecchiato (assets_src/mascotte/jilly_gioco.py): la targa sul lato ovest della vasca
##   di Jilly, il manifesto dello spettacolo sul muro ovest vicino all'ingresso, l'insegna in alto sul muro
##   ovest sopra la vasca d'arrivo con le sue due lampade a collo d'oca (luce calda e debole solo sul
##   pannello; al blackout si spengono come le altre luci della sala).
## Posizioni: quelle degli scatti approvati (docs/proposte/mascotte/), con il pavimento e le pareti
## trovati da proposte/mascotte/sonda_posti.gd.

const STATUE := [
	{nome = &"StatuaSqualo", modello = "res://assets/models/mascotte/statua_squalo_A.glb",
		pos = Vector3(10.0, 0.0, 1.5), gradi = -90.0},
	{nome = &"StatuaPolpoA", modello = "res://assets/models/mascotte/statua_polpo_A.glb",
		pos = Vector3(-5.5, 0.0, -18.0), gradi = -12.0},
	{nome = &"StatuaPolpoB", modello = "res://assets/models/mascotte/statua_polpo_B.glb",
		pos = Vector3(-18.3, 0.0, -8.0), gradi = 90.0},
]
## Oggetti da parete: il retro (z = 0 del modello) sulla parete, il davanti verso [code]normale[/code]; la posizione è
## quella di partenza, poi Posa.fissa_al_muro li mette a filo del muro vero (il manifesto stava 3 cm staccato: il
## muro visibile lì è dove c'è la collisione). Posa si appoggia alla superficie che si vede, anche dove la collisione
## sporge (la vasca centrale: 3 cm oltre le piastrelle); [code]affondo[/code] (di quanto spingere ancora dentro il
## muro) non serve più.
const JILLY := [
	{nome = &"TargaJilly", modello = "res://assets/models/mascotte/jilly/targa.glb",
		pos = Vector3(-2.97, 0.62, 10.0), normale = Vector3(-1, 0, 0)},
	{nome = &"ManifestoJilly", modello = "res://assets/models/mascotte/jilly/manifesto_rovinato.glb",
		pos = Vector3(-20.0, 1.4, 13.95), normale = Vector3(1, 0, 0)},
	{nome = &"InsegnaJilly", modello = "res://assets/models/mascotte/jilly/insegna.glb",
		pos = Vector3(-19.997, 4.7, 5.35), normale = Vector3(1, 0, 0)},
]

## Fin dove (m) sotto le statue non si passa (lo spazio di chi cammina arriva a 2 m).
const ALTEZZA_SGOMBRA := 2.0

## Energia delle due lampade dell'insegna (come negli scatti approvati).
@export var energia_lampade := 1.4

var _lampade: Array[SpotLight3D] = []
var _lampadine: Array[MeshInstance3D] = []
var _lampadina_spenta: StandardMaterial3D


func _ready() -> void:
	for s in STATUE:
		CodaSala.fai(self, _metti_statua.bind(s))
	for j in JILLY:
		CodaSala.fai(self, _metti_jilly.bind(j))
	CodaSala.fai(self, _tifo)


func _tifo() -> void:
	GameState.luci_cambiate.connect(func(_f): _aggiorna_lampade())
	# (visione «bambini e squalo», 7: al buio il pollice in giù, e si voltano verso di lei)
	var tifo := StatueTifo.new()
	tifo.name = "Tifo"
	add_child(tifo)
	_aggiorna_lampade()


func _metti_jilly(j: Dictionary) -> void:
	var ob := (load(j.modello) as PackedScene).instantiate() as Node3D
	ob.name = j.nome
	add_child(ob)
	ob.transform = Transform3D(Basis.looking_at(-j.normale, Vector3.UP), j.pos)
	Posa.fissa_al_muro(ob, j.normale, -float(j.get("affondo", 0.0)))
	_accendi_lampade(ob)


func _metti_statua(s: Dictionary) -> void:
	var st := (load(s.modello) as PackedScene).instantiate() as Node3D
	st.name = s.nome
	add_child(st)
	st.position = s.pos
	st.rotation.y = deg_to_rad(s.gradi)
	# Collisione con la forma vera della statua (mondo: ferma il giocatore e il getto).
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	st.add_child(corpo)
	for mi in st.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var cs := CollisionShape3D.new()
		cs.shape = FormeTenute.leggera(String(mi.name), m)   # (semplificata, e tenuta fra una ripartenza e l'altra)
		corpo.add_child(cs)
		cs.global_transform = (mi as MeshInstance3D).global_transform
	# Sotto le braccia alzate non si passa: un cilindro largo quanto la parte che sporge di più fino a 2 m
	# (il polpo A apre i tentacoli a 1,5-2 m d'altezza 29 cm oltre la base: senza, la testa del giocatore ci
	# finiva dentro; controllo di posizionamento del 22 ottobre notte, ingombro alla testa).
	var r := _raggio_sotto(st, ALTEZZA_SGOMBRA)
	if r > 0.0:
		var cil := CollisionShape3D.new()
		cil.name = "SottoLeBraccia"
		var forma := CylinderShape3D.new()
		forma.radius = r + 0.02
		forma.height = ALTEZZA_SGOMBRA
		cil.shape = forma
		corpo.add_child(cil)
		cil.position = Vector3(0.0, ALTEZZA_SGOMBRA * 0.5, 0.0)


## Quanto si allarga la statua dal suo asse (in pianta) fino a [param altezza] metri.
func _raggio_sotto(st: Node3D, altezza: float) -> float:
	var r := 0.0
	for mi in st.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var t := st.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		for sfc in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(sfc)[Mesh.ARRAY_VERTEX]:
				var q := t * v
				if q.y < altezza:
					r = maxf(r, Vector2(q.x, q.z).length())
	return r


## Le lampade a collo d'oca dell'insegna: gli empty luce_* del modello diventano faretti caldi e deboli
## puntati al pannello.
func _accendi_lampade(ob: Node3D) -> void:
	for e in ob.find_children("luce_*", "Node3D", true, false):
		var l := SpotLight3D.new()
		l.name = "Faretto"
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = energia_lampade
		l.spot_range = 2.0
		l.spot_angle = 40.0
		l.spot_attenuation = 1.2
		l.shadow_enabled = true
		l.light_volumetric_fog_energy = 0.3
		(e as Node3D).add_child(l)
		var loc := ob.to_local((e as Node3D).global_position)
		l.look_at(ob.to_global(Vector3(loc.x * 0.4, -0.05, 0.15)), ob.global_basis.y)
		_lampade.append(l)
	for mi in ob.find_children("*lampadina*", "MeshInstance3D", true, false):
		_lampadine.append(mi as MeshInstance3D)


func _aggiorna_lampade() -> void:
	var accese := GameState.luci != GameState.Luci.BLACKOUT
	for l in _lampade:
		l.visible = accese
	if _lampadina_spenta == null:
		_lampadina_spenta = StandardMaterial3D.new()
		_lampadina_spenta.albedo_color = Color(0.35, 0.3, 0.24)
		_lampadina_spenta.roughness = 0.3
	for mi in _lampadine:
		mi.material_override = null if accese else _lampadina_spenta


## Le lampade accese (per i test).
func lampade_accese() -> int:
	return _lampade.filter(func(l: SpotLight3D): return l.visible).size()
