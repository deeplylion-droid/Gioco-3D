class_name FirmaLuce
extends Node
## Le firme nel buio (visione «bambini e squalo», intervento 1): di una creatura al buio non si vede il corpo, si vede la sua
## luce, sempre la stessa. Il cubo: le fughe turchesi delle piastrelle. L'agnellino: una macchia rosa con due buchi neri, i
## bottoni. Lo squalo: cinque tagli rosa per lato, le branchie. Si mette come figlio della creatura.
##
## Copia i materiali dei modelli dentro shaders/creature/creatura.gdshader (il GLB non cambia): firma piena oltre 8 m e calata
## sotto i 4, l'acqua che cola addosso, i tentacoli dei Rivelati che si muovono piano, i bozzi sotto la stoffa dell'agnellino.
## La firma si accende e si spegne con [method accendi] e [method spegni] (0,3 s): il regista spegne la griglia del cubo
## prima di far venire lei.
##
## Per tornare a prima: [member attive] = false (i materiali del GLB, e per l'agnellino [AgnelloFluorescente] com'era il
## 18 ottobre).

const SHADER := preload("res://shaders/creature/creatura.gdshader")
const SHADER_OMBRA_VERA := preload("res://shaders/creature/creatura_ombra_vera.gdshader")
const RIVOLI := preload("res://assets/creature_comuni/rivoli.png")

## L'interruttore di tutte le firme (falso: tutto come nella 0.6.1).
static var attive := true

@export var maschera_calmo: Texture2D
@export var maschera_rivelato: Texture2D
@export var colore := Color(0.1, 0.85, 0.78)
## Energia da lontano (oltre 8 m).
@export var energia := 1.0
## Quanta ne resta sotto i 4 m.
@export_range(0.0, 1.0) var quota_vicino := 0.35
## Luce in più di taglio, sui bordi.
@export var bordo := 0.0
## Secondi di un respiro (0: luce ferma) e quanto resta accesa nel punto più basso.
@export var respiro := 0.0
@export_range(0.0, 1.0) var respiro_minimo := 0.6
@export_group("Acqua")
@export_range(0.0, 1.0) var bagnato := 0.8
@export_range(0.0, 1.0) var bagnato_scuro := 0.75
@export_range(0.0, 1.0) var bagnato_ruvido := 0.16
@export_group("Vita")
## Ampiezza dei tentacoli del modello Rivelato (m).
@export var tentacoli := 0.0
## Ampiezza dei bozzi che si spostano sotto la stoffa del modello Calmo (m).
@export var bozzi := 0.0
## Il centro della testa sopra l'osso Head (m) e il raggio in cui niente si muove.
@export var testa_su := 0.19
@export var testa_raggio := 0.24
## Il grande occhio del Rivelato si vede anche al buio (energia della sua stessa texture).
@export var occhio := 0.0
@export_group("Com'era")
## Con [member attive] falso: l'emissione di prima (maschere e energia di AgnelloFluorescente; vuote: niente).
@export var prima_calmo: Texture2D
@export var prima_rivelato: Texture2D
@export var prima_energia := 1.6

## Quanto è accesa adesso (0..1).
var accesa := 1.0:
	set(v):
		accesa = v
		for m in _materiali:
			m.set_shader_parameter(&"firma_accesa", v * _forza)
## Moltiplica l'energia (l'agnellino che beve brilla il doppio, il cubo a secco quasi niente).
var forza := 1.0:
	set(v):
		_forza = v
		forza = v
		accesa = accesa
var _forza := 1.0
var _materiali: Array[ShaderMaterial] = []
var _superfici: Array = []
var _chiusi: Array[ShaderMaterial] = []
var _teste: Array = []      # [Skeleton3D, osso, modello, materiali]
var _tween: Tween


func _ready() -> void:
	var b := get_parent()
	if not attive:
		set_process(false)
		if prima_calmo:
			var a := AgnelloFluorescente.new()
			a.name = "Luminoso"
			a.maschera_calmo = prima_calmo
			a.maschera_rivelato = prima_rivelato
			a.occhio_grande = false
			a.energia = prima_energia
			CodaSala.dopo(self, b.add_child.bind(a))
		return
	for nome in ["Calmo", "Rivelato"]:
		var m := b.get_node_or_null(NodePath(nome)) as Node3D
		if m:
			_prepara(m, maschera_calmo if nome == "Calmo" else maschera_rivelato, nome == "Rivelato")
	set_process(not _teste.is_empty())


## Mette la firma su tutte le mesh con texture sotto [param radice]. La usa anche chi ha un modello solo (lo squalo).
func _prepara(radice: Node3D, maschera: Texture2D, aperto: bool) -> void:
	var suoi: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var orig := mi.get_active_material(i) as BaseMaterial3D
			if orig == null or orig.albedo_texture == null:
				continue
			if "bulbo" in String(orig.resource_name).to_lower() or "bulbo" in String(mi.name).to_lower():
				if occhio > 0.0:
					# (resta il suo materiale: Bambino gli sposta le UV per lo sguardo)
					var o := orig.duplicate() as BaseMaterial3D
					o.emission_enabled = true
					o.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					o.emission = Color.WHITE
					o.emission_texture = o.albedo_texture
					o.emission_energy_multiplier = occhio
					mi.set_surface_override_material(i, o)
					_superfici.append([mi, i])
				continue
			var mat := materiale(orig, maschera)
			mat.set_shader_parameter(&"tentacoli", tentacoli if aperto else 0.0)
			mat.set_shader_parameter(&"bozzi", 0.0 if aperto else bozzi)
			mi.set_surface_override_material(i, mat)
			suoi.append(mat)
			_materiali.append(mat)
			_superfici.append([mi, i])
	if not aperto:
		_chiusi.append_array(suoi)
	if aperto and tentacoli > 0.0:
		for sk: Skeleton3D in radice.find_children("*", "Skeleton3D", true, false):
			var o := sk.find_bone("Head")
			if o >= 0:
				_teste.append([sk, o, radice, suoi])
				break


## Una copia di [param orig] nello shader delle creature, con la firma di questo nodo.
func materiale(orig: BaseMaterial3D, maschera: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = orig.resource_name
	m.set_shader_parameter(&"colore_tex", orig.albedo_texture)
	m.set_shader_parameter(&"tinta", orig.albedo_color)
	m.set_shader_parameter(&"orm_tex", orig.roughness_texture)
	m.set_shader_parameter(&"normale_tex", orig.normal_texture)
	m.set_shader_parameter(&"ruvidita", orig.roughness)
	m.set_shader_parameter(&"metallo", orig.metallic)
	m.set_shader_parameter(&"rivoli_tex", RIVOLI)
	m.set_shader_parameter(&"firma_tex", maschera)
	m.set_shader_parameter(&"firma_colore", colore)
	m.set_shader_parameter(&"firma_lontano", energia if maschera else 0.0)
	m.set_shader_parameter(&"firma_vicino", quota_vicino)
	m.set_shader_parameter(&"firma_bordo", bordo)
	m.set_shader_parameter(&"firma_accesa", accesa * _forza)
	m.set_shader_parameter(&"respiro_s", respiro)
	m.set_shader_parameter(&"respiro_min", respiro_minimo)
	m.set_shader_parameter(&"bagnato", bagnato)
	m.set_shader_parameter(&"bagnato_scuro", bagnato_scuro)
	m.set_shader_parameter(&"bagnato_ruvido", bagnato_ruvido)
	m.set_shader_parameter(&"testa_raggio", testa_raggio)
	return m


func accendi(secondi := 0.3) -> void:
	_porta(1.0, secondi)


func spegni(secondi := 0.3) -> void:
	_porta(0.0, secondi)


func _porta(a: float, secondi: float) -> void:
	if _tween:
		_tween.kill()
	if secondi <= 0.0 or not is_inside_tree():
		accesa = a
		return
	_tween = create_tween()
	_tween.tween_property(self, ^"accesa", a, secondi)


## Quanto escono di più i tentacoli del Rivelato quando si vede solo la sua ombra (Bambino.ombra_vera).
## Il corpo travestito intanto non riceve ombre (starebbe dentro la sua).
func ombra_lunga(quanto: float) -> void:
	for m in _chiusi:
		m.shader = SHADER_OMBRA_VERA if quanto > 0.0 else SHADER
	for t in _teste:
		for m: ShaderMaterial in t[3]:
			m.set_shader_parameter(&"allunga", quanto)


## Un valore dello shader su tutti i materiali della creatura.
func imposta(nome: StringName, valore: Variant) -> void:
	for m in _materiali:
		m.set_shader_parameter(nome, valore)


func _process(_delta: float) -> void:
	for t in _teste:
		var sk := t[0] as Skeleton3D
		if not (t[2] as Node3D).is_visible_in_tree():
			continue
		var q := sk.global_transform * sk.get_bone_global_pose(t[1]).origin + (get_parent() as Node3D).global_basis.y * testa_su
		for m: ShaderMaterial in t[3]:
			m.set_shader_parameter(&"testa", q)


## (come AgnelloFluorescente: prima si tolgono le copie dalle superfici, poi si lasciano i materiali)
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for s in _superfici:
			if is_instance_valid(s[0]):
				(s[0] as MeshInstance3D).set_surface_override_material(int(s[1]), null)
		_superfici.clear()
