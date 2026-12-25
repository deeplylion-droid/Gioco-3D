class_name ZonaLuce
extends Node3D
## Dove vale una scheda di luce. La camera dentro la zona accende la scheda dello stato di adesso; RegiaLuce sfuma fra le
## zone. La forma sono le CollisionShape3D figlie (scatole), oppure [member scatole] se non ce ne sono. Niente fisica:
## si guarda la geometria, così dopo un checkpoint è giusta dal primo fotogramma (come ZonaNebbiaViola).
##
## Da codice, in due righe:
##   var z := ZonaLuce.nuova(&"infermeria", AABB(Vector3(-4, 0, -6), Vector3(8, 3, 12)))
##   add_child(z)          # le schede: res://scripts/luce/schede/infermeria_viva.tres, _morta.tres... quelle che ci sono

const GRUPPO := &"zone_luce"
const CARTELLA := "res://scripts/luce/schede/"
const STATI: Array[StringName] = [&"viva", &"festa", &"nera", &"morta", &"lei"]

## Il nome della zona (come nella tavola: sala, tecnici, tunnel...).
@export var zona: StringName = &""
## Fra due zone sovrapposte vince la più alta; a pari, la più piccola.
@export var priorita := 0
## Le schede per stato (&"viva", &"festa", &"nera", &"morta", &"lei"). Quelle che mancano si cercano in [constant CARTELLA],
## poi vale la "viva". "lei" non è uno stato a sé: si mescola a quella di adesso con LuceDiLei.vicinanza.
@export var schede: Dictionary[StringName, SchedaLuce] = {}
## La forma, nello spazio di questo nodo, se non ci sono CollisionShape3D.
@export var scatole: Array[AABB] = []

var _volume := -1.0


static func nuova(nome: StringName, scatola: AABB, prio := 0) -> ZonaLuce:
	var z := ZonaLuce.new()
	z.name = "ZonaLuce_%s" % nome
	z.zona = nome
	z.scatole = [scatola]
	z.priorita = prio
	return z


func _enter_tree() -> void:
	add_to_group(GRUPPO)


func _ready() -> void:
	for s in STATI:
		var via := "%s%s_%s.tres" % [CARTELLA, zona, s]
		if not schede.has(s) and zona != &"" and ResourceLoader.exists(via):
			schede[s] = load(via) as SchedaLuce


## La scheda per lo stato [param stato] (o la "viva"; null se la zona non ne ha).
func scheda(stato: StringName) -> SchedaLuce:
	var s: SchedaLuce = schede.get(stato)
	return s if s or stato == &"lei" else schede.get(&"viva")


## Vero se [param p] (nel mondo) è dentro.
func contiene(p: Vector3) -> bool:
	if not is_visible_in_tree():
		return false
	var con_forme := false
	for c in get_children():
		var cs := c as CollisionShape3D
		if cs == null or not (cs.shape is BoxShape3D) or cs.disabled:
			continue
		con_forme = true
		var h := (cs.shape as BoxShape3D).size * 0.5
		if AABB(-h, h * 2.0).has_point(cs.global_transform.affine_inverse() * p):
			return true
	if not con_forme:
		var loc := global_transform.affine_inverse() * p
		for b in scatole:
			if b.has_point(loc):
				return true
	return false


## I metri cubi (per scegliere la più piccola fra due sovrapposte).
func volume() -> float:
	if _volume < 0.0:
		_volume = 0.0
		for c in get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var s := ((c as CollisionShape3D).shape as BoxShape3D).size
				_volume += s.x * s.y * s.z
		if _volume == 0.0:
			for b in scatole:
				_volume += b.get_volume()
	return _volume
