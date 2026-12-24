class_name CorpoOmbra
extends Node3D
## Il giocatore visto da fuori: giacca cerata arancione col cappuccio alzato, zaino-pompa, stivali. Senza volto: sotto il
## cappuccio c'è solo buio. Uno per tutti: l'ombra del giocatore, i monitor, il teatro d'ombre, la foto.
##
## Come ombra del giocatore ci pensa Corpo (opzione [member Corpo.ombra_corpo]). Per gli altri:
##   var o := CorpoOmbra.new(); add_child(o); o.solo_ombra = false
##   o.posa(&"cammina", fase, 1.0)      # &"fermo" &"cammina" &"corre" &"chino" &"seduto" &"mira" &"mano_alzata"
## Origine a terra, guarda verso -Z, alto 1,74 m. 6.000 triangoli, un materiale solo.

const MODELLO := "res://assets/models/corpo/corpo_giocatore.glb"

## Vero: si vede solo la sua ombra.
var solo_ombra := true:
	set(v):
		solo_ombra = v
		_aggiorna_ombra()
## Segue il giocatore (per la sua ombra): posizione, imbardata, passo, chinarsi, braccia.
var segue: Player

var _skel: Skeleton3D
var _mi: MeshInstance3D
var _rest := {}
var _osso := {}
var _g := {}
var _abbassa := 0.0
var _mira := 0.0
var _alza := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := (load(MODELLO) as PackedScene).instantiate() as Node3D
	# il modello di Blender guarda verso -Y, cioè +Z qui: si gira
	m.rotation.y = PI
	add_child(m)
	_skel = m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_mi = m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	for i in _skel.get_bone_count():
		var n := _skel.get_bone_name(i)
		_osso[n] = i
		_rest[n] = _skel.get_bone_rest(i)
		_g[n] = _skel.get_bone_global_rest(i).basis
	_mi.material_override = materiale()
	_aggiorna_ombra()


## Un materiale solo: i colori sono nei vertici.
static func materiale() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.42
	m.metallic_specular = 0.4
	return m


func _aggiorna_ombra() -> void:
	if _mi:
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if solo_ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Gira un osso attorno agli assi del corpo (x a destra, y in alto, z indietro), in gradi.
func _ruota(nome: String, gradi: Vector3) -> void:
	# (il modello è girato di 180 gradi: x e z del corpo sono opposti a quelli dello scheletro)
	var e := Basis.from_euler(Vector3(deg_to_rad(-gradi.x), deg_to_rad(gradi.y), deg_to_rad(-gradi.z)))
	var g: Basis = _g[nome]
	var r: Transform3D = _rest[nome]
	_skel.set_bone_pose_rotation(_osso[nome], (r.basis * (g.inverse() * e * g)).get_rotation_quaternion())


## [param fase] del passo (1 = un passo), [param forza] 0-1.
func posa(nome: StringName, fase := 0.0, forza := 1.0) -> void:
	var s := sin(PI * fase) * forza
	var passo := 0.0
	var ginocchio := 0.0
	var braccia := Vector2(8.0, 14.0)
	var busto := 0.0
	var giu := 0.0
	var cosce := Vector2.ZERO
	var stinchi := Vector2.ZERO
	match nome:
		&"cammina":
			passo = 24.0
			ginocchio = 26.0
			busto = 3.0
		&"corre":
			passo = 42.0
			ginocchio = 62.0
			busto = 14.0
			braccia = Vector2(20.0, 70.0)
		&"chino":
			busto = 34.0
			giu = 0.42
			cosce = Vector2(78.0, 52.0)
			stinchi = Vector2(98.0, 98.0)
			passo = 14.0
			ginocchio = 12.0
		&"seduto":
			giu = 0.62
			cosce = Vector2(84.0, 80.0)
			stinchi = Vector2(14.0, 20.0)
			busto = -12.0
	_applica(passo * s, ginocchio * forza, fase, braccia, busto, giu, cosce, stinchi, 1.0 if nome == &"mira" else 0.0, 1.0 if nome == &"mano_alzata" else 0.0)


func _applica(passo: float, ginocchio: float, fase: float, braccia: Vector2, busto: float, giu: float, cosce: Vector2, stinchi: Vector2, mira: float, alza: float) -> void:
	var c := cos(PI * fase)
	_ruota("coscia_S", Vector3(cosce.x + passo, 0.0, 0.0))
	_ruota("coscia_D", Vector3(cosce.y - passo, 0.0, 0.0))
	_ruota("gamba_S", Vector3(-stinchi.x - ginocchio * maxf(0.0, c), 0.0, 0.0))
	_ruota("gamba_D", Vector3(-stinchi.y - ginocchio * maxf(0.0, -c), 0.0, 0.0))
	_ruota("bacino", Vector3(0.0, passo * 0.12, 0.0))
	_ruota("schiena", Vector3(-busto * 0.5, 0.0, 0.0))
	_ruota("petto", Vector3(-busto * 0.5, -passo * 0.22, 0.0))
	_ruota("testa", Vector3(busto * 0.7, 0.0, 0.0))
	# le braccia del modello stanno larghe: si chiudono lungo i fianchi, poi oscillano al contrario delle gambe
	_ruota("braccio_S", Vector3(lerpf(braccia.x - passo * 0.8, 150.0, alza), 0.0, lerpf(20.0, -8.0, alza)))
	_ruota("avambraccio_S", Vector3(lerpf(braccia.y, 22.0, alza), 0.0, 6.0))
	_ruota("braccio_D", Vector3(lerpf(braccia.x + passo * 0.35, 42.0, mira) , 0.0, -20.0))
	_ruota("avambraccio_D", Vector3(lerpf(52.0, 46.0, mira), 0.0, -6.0))
	_skel.set_bone_pose_position(_osso["bacino"], (_rest["bacino"] as Transform3D).origin - Vector3(0.0, giu, 0.0))


func _process(dt: float) -> void:
	if segue == null or not is_instance_valid(segue):
		return
	var p := segue
	global_transform = Transform3D(Basis(Vector3.UP, p.yaw_corpo), p.get_global_transform_interpolated().origin)
	var v := p.get_slide_speed() if p.is_sliding else Vector2(p.velocity.x, p.velocity.z).length()
	var k := clampf(v / 3.4, 0.0, 1.0)
	var corre := clampf((v - 3.6) / 2.0, 0.0, 1.0)
	_abbassa = lerpf(_abbassa, 1.0 if p.is_crouching else 0.0, 1.0 - exp(-9.0 * dt))
	var c := Corpo.di(p)
	_mira = lerpf(_mira, 1.0 if c and c.stato_lancia == Corpo.Lancia.MIRA else 0.0, 1.0 - exp(-10.0 * dt))
	_alza = lerpf(_alza, 1.0 if c and not c.mano(Corpo.SINISTRA).libera() else 0.0, 1.0 - exp(-7.0 * dt))
	if p.is_sliding or p.seduto:
		posa(&"seduto")
		return
	var s := sin(PI * p._step_phase) * k
	var a := _abbassa
	_applica(lerpf(24.0, 42.0, corre) * s * (1.0 - 0.4 * a), lerpf(26.0, 62.0, corre) * k, p._step_phase, Vector2(lerpf(8.0, 20.0, corre), lerpf(14.0, 70.0, corre)),
			lerpf(3.0 * k + 11.0 * corre, 34.0, a), 0.42 * a, Vector2(78.0, 52.0) * a, Vector2(98.0, 98.0) * a, _mira, _alza * 0.55)
