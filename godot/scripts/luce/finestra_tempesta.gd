class_name FinestraTempesta
extends Node3D
## La tempesta che entra da una finestra o da un oblò: uno spot con l'ombra e la sagoma del vetro, sul respiro e sul lampo
## di tutta la nave (RegiaLuce.tempesta), e il vetro che si accende con lei. Si mette sul muro, col -Z verso la stanza:
##   var f := FinestraTempesta.new(); f.position = ...; f.basis = ...; add_child(f)
## La luce parte dal vetro (i muri sono pieni: da fuori non entrerebbe) e scende di [member scende] gradi; pende e gira con la luna.

@export var sagoma: StringName = &"croce_oblo"
## Il raggio dell'oblò (m): quanto è largo il vetro che si accende. 0: niente vetro (c'è già nel modello).
@export var raggio := 0.28
@export var energia := 14.0
@export var portata := 11.0
@export var cono := 28.0
@export var scende := 24.0
## Sotto il pelo dell'acqua la luce è verde e trema.
@export var sotto_il_mare := false
## Quanto resta fra un respiro e l'altro.
@export var filo := 0.12
@export var nebbia := 2.0

var luce: SpotLight3D
var _vetro: ShaderMaterial


func _ready() -> void:
	luce = RegiaLuce.chiave(self, Vector3(0, 0, -0.08), Vector3(0, -tan(deg_to_rad(scende)), -1.08), ColoriLuce.TEMPESTA, 0.0,
			{"sagoma": sagoma, "cono": cono, "portata": portata, "attenuazione": 0.5, "nebbia": nebbia, "morbida": 0.02})
	luce.set_meta(&"risveglio_ignora", true)
	if raggio > 0.0:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * raggio * 2.0
		m.mesh = q
		m.rotation.y = PI
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vetro = ShaderMaterial.new()
		_vetro.shader = preload("res://scripts/luce/vetro_oblo.gdshader")
		_vetro.set_shader_parameter(&"sotto", 1.0 if sotto_il_mare else 0.0)
		m.material_override = _vetro
		add_child(m)
	_process(0.0)


func _process(_delta: float) -> void:
	var t: TempestaNave = RegiaLuce.tempesta
	var acceso := filo + (1.0 - filo) * t.respiro
	var trema := 1.0
	if sotto_il_mare:
		var s := Time.get_ticks_msec() * 0.001 + global_position.x
		trema = 0.85 + 0.1 * sin(s * 2.3) + 0.05 * sin(s * 5.1)
	luce.light_energy = energia * (acceso * trema + 2.6 * t.intensita)
	var base := ColoriLuce.TEMPESTA_SOTTO if sotto_il_mare else ColoriLuce.TEMPESTA
	luce.light_color = base.lerp(ColoriLuce.LAMPO, clampf(t.intensita, 0.0, 0.8 if not sotto_il_mare else 0.3))
	if _vetro:
		_vetro.set_shader_parameter(&"respiro", acceso * trema)
