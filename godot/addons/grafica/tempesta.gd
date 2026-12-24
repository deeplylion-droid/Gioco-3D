class_name Tempesta
extends Node3D
## Lampi della tempesta visti attraverso la cupola.
## Muove una DirectionalLight3D (luce del lampo, con ombre che si spostano a ogni
## scarica), il cielo (shader cielo_tempesta.gdshader) e gli eventuali materiali
## che hanno il parametro "lampo" (per esempio il vetro della cupola).
## Il tuono arriva in ritardo, come nella realtà (circa 3 secondi per km):
## collegare il segnale "tuono" all'audio.
## Dal 24 dicembre la tempesta è una sola per tutta la nave (RegiaLuce.tempesta, TempestaNave): questo nodo la disegna
## soltanto, con una direzionale che fa la luna, il suo respiro ([member energia_luna]) e il lampo.

signal lampo(intensita: float)                       # inizio di un lampo
signal tuono(intensita: float, distanza_km: float)   # da suonare ora

## Strato di rendering escluso dalla luce del lampo (usato dal pulviscolo).
const STRATO_NO_LAMPO := 1 << 19

## Falso: niente lampi da soli, in tutta la nave (gli scatti).
@export var automatica := true:
	set(v):
		automatica = v
		if is_inside_tree():
			RegiaLuce.tempesta.automatica = v
## (non contano più: ogni quanto cade un lampo lo decide TempestaNave.vicina)
@export var intervallo_min := 7.0
@export var intervallo_max := 18.0
## La luna al colmo del respiro (0: questa scena ha solo i lampi) e quanta ne resta fra un respiro e l'altro (0..1).
@export var energia_luna := 0.0
@export var luna_ferma := 0.25
@export var colore_luna := ColoriLuce.TEMPESTA
@export var energia_lampo := 9.0
@export var colore_lampo := Color(0.74, 0.82, 1.0)
@export var luce: DirectionalLight3D
## Se vuoto, usa il cielo dell'Environment se è uno ShaderMaterial.
@export var cielo: ShaderMaterial
@export var materiali: Array[ShaderMaterial] = []
@export var distanza_min_km := 0.4
@export var distanza_max_km := 5.0

var intensita := 0.0          # intensità attuale (0..1+), leggibile da altri effetti


func _ready() -> void:
	if luce == null:
		luce = DirectionalLight3D.new()
		luce.name = "LuceLampo"
		luce.shadow_enabled = true
		luce.light_angular_distance = 1.5
		luce.light_volumetric_fog_energy = 1.2
		add_child(luce)
	luce.light_color = colore_lampo
	luce.set_meta(&"luce_piena", true)   # la tempesta non passa dal 40% delle lampade bianche
	Strati.maschera_luce(luce, luce.light_cull_mask & ~STRATO_NO_LAMPO)
	luce.light_energy = 0.0
	luce.visible = false
	RegiaLuce.tempesta.automatica = automatica
	RegiaLuce.tempesta.lampo.connect(_su_lampo)
	RegiaLuce.tempesta.tuono.connect(_su_tuono)


func _su_lampo(forza: float, _dir: Vector3) -> void:
	if is_inside_tree() and can_process():
		lampo.emit(forza)


func _su_tuono(forza: float, km: float) -> void:
	if is_inside_tree() and can_process():
		tuono.emit(forza, km)


## La luna la comanda la scena (la sala: campana.gd), a ogni fotogramma: [param direzione] è il verso dei raggi (in giù),
## [param energia] quella di adesso. Se smette, torna il respiro di TempestaNave. Il lampo vince sempre.
func luna(direzione: Vector3, energia: float, colore: Color) -> void:
	_luna_di_scena = [-direzione.normalized(), energia, colore, Engine.get_process_frames()]


var _luna_di_scena: Array = []


func _process(_delta: float) -> void:
	if cielo == null:
		var env := get_viewport().find_world_3d().environment
		if env and env.sky and env.sky.sky_material is ShaderMaterial and (env.sky.sky_material as ShaderMaterial).shader != RegiaLuce.CIELO:
			cielo = env.sky.sky_material
	var t: TempestaNave = RegiaLuce.tempesta
	intensita = t.intensita
	var chiara := energia_luna * lerpf(luna_ferma, 1.0, t.respiro) if RegiaLuce.attiva else 0.0
	var luna_da := t.luna
	var tinta := colore_luna
	if not _luna_di_scena.is_empty() and Engine.get_process_frames() - int(_luna_di_scena[3]) <= 2:
		luna_da = _luna_di_scena[0]
		chiara = _luna_di_scena[1]
		tinta = _luna_di_scena[2]
	# una luce sola: finché il lampo è più forte della luna comanda lui (direzione e colore)
	var del_lampo := energia_lampo * intensita
	var verso := t.direzione if del_lampo > chiara else luna_da
	luce.global_basis = Basis.looking_at(-verso, Vector3.FORWARD if absf(verso.y) > 0.99 else Vector3.UP)
	luce.light_color = tinta.lerp(colore_lampo, clampf(del_lampo / maxf(chiara, 0.05), 0.0, 1.0))
	luce.light_energy = chiara + del_lampo
	var si := chiara + del_lampo > 0.003
	if luce.visible != si:
		luce.visible = si
	_imposta_parametri(intensita + (0.10 * t.respiro if energia_luna > 0.0 and RegiaLuce.attiva else 0.0), t.fulmine, t.direzione, t.seme)


## Fa partire subito un lampo. "forza" scala l'intensità (es. 1.5 per un colpo vicino).
## "azimut" (radianti, 0 = verso +Z) sceglie da dove arriva; se NAN è casuale.
func lampo_ora(forza := 1.0, distanza_km := -1.0, azimut := NAN) -> void:
	RegiaLuce.tempesta.scarica(forza, distanza_km, azimut)


## Ferma la tempesta con il lampo a [param i] (0: nessun lampo) e il respiro a [param r], da [param az] (radianti): per gli
## scatti e le scene. Con [param i] negativo riparte da sola.
func ferma(i: float, az := TempestaNave.LUNA_NORD, r := 0.5) -> void:
	if i < 0.0:
		automatica = true
		RegiaLuce.tempesta.ferma(false)
	else:
		automatica = false
		RegiaLuce.tempesta.posa(i, r, az)


func _imposta_parametri(i: float, f: float, dir := Vector3.UP, seme := 0.0) -> void:
	if cielo:
		cielo.set_shader_parameter("lampo", i)
		cielo.set_shader_parameter("fulmine", f)
		cielo.set_shader_parameter("fulmine_seme", seme)
		cielo.set_shader_parameter("lampo_dir", dir)
	for m in materiali:
		m.set_shader_parameter("lampo", i)
