class_name NastroPolso
extends MeshInstance3D
## Un nastro d'acqua di lei attorno al polso sinistro del giocatore, che si stringe o si allenta e scivola via.
## Si ricostruisce ogni fotogramma (28 anelli da 8 lati): si usa solo nelle scene, poi si toglie da solo.
## [member giri]: quanti giri restano attorno al polso (3 = stretto, 0 = libero). [member coda]: dove va a finire, nel mondo.

const LATI := 10
const ANELLI := 96

var corpo: Corpo
var giri := 3.0
var coda := Vector3.ZERO
var raggio := 0.0056
## 0-1: quanto la coda è già scivolata via (1 = sparita).
var via := 0.0
var forza := 0.6

var _mat: ShaderMaterial
var _im := ImmediateMesh.new()
var _t := 0.0


static func crea(c: Corpo) -> NastroPolso:
	var n := NastroPolso.new()
	n.corpo = c
	c.add_child(n)
	return n


static func materiale() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/corpo/nastro_lei.gdshader")
	return m


func _ready() -> void:
	mesh = _im
	_mat = materiale()
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	Strati.metti(self, 2)
	process_priority = RegiaCamera.PRIORITA + 15


func _process(dt: float) -> void:
	_t += dt
	_mat.set_shader_parameter(&"forza", forza)
	_disegna()


## Il percorso, nello spazio del corpo (la camera): i giri attorno al polso e poi la coda fino a [member coda].
func _punti() -> PackedVector3Array:
	var p := corpo.braccia[Corpo.SINISTRA].polso
	var fine := corpo.global_transform.affine_inverse() * coda
	var out := PackedVector3Array()
	var n_giri := int(ceil(ANELLI * 0.62 * clampf(giri / 3.0, 0.0, 1.0)))
	# dal capo libero vicino alla mano verso il braccio, allentandosi
	var largo := 0.0345 + 0.010 * clampf(1.0 - giri / 3.0, 0.0, 1.0)
	var ultimo := p * Vector3(0.0, 0.0, 0.05)
	for i in n_giri:
		var g := giri * float(i) / maxf(1.0, n_giri - 1)
		var a := -g * TAU + 1.2 + (3.0 - giri) * 2.0
		var z := -0.004 + 0.0285 * (3.0 - giri + g)
		var r := largo + 0.0012 * sin(_t * 5.0 + g * 9.0)
		ultimo = p * Vector3(cos(a) * r * 1.06, sin(a) * r * 0.86 - 0.002, z)
		out.append(ultimo)
	# la coda: molle, ondeggia, cade verso il buio
	var n := ANELLI - n_giri
	var v0 := (out[n_giri - 1] - out[n_giri - 2]).normalized() * 0.12 if n_giri > 1 else Vector3(0.0, 0.05, 0.0)
	for i in range(1, n + 1):
		var k := float(i) / n
		var q := ultimo.lerp(fine, k * k * 0.35 + k * 0.65) + v0 * k * (1.0 - k) * (1.0 - k) * 4.0
		var onda := k * (1.0 - 0.6 * k)
		q += corpo.global_basis.inverse() * Vector3(sin(_t * 2.3 + k * 9.0) * 0.05, -0.16 * 4.0 * k * (1.0 - k) + sin(_t * 3.1 + k * 12.0) * 0.02, cos(_t * 1.9 + k * 7.0) * 0.05) * onda
		out.append(q)
	return out


func _disegna() -> void:
	_im.clear_surfaces()
	if via >= 1.0:
		return
	var p := _punti()
	var n := p.size()
	var da := int(via * (n - 4))
	if n - da < 4:
		return
	var su := Vector3.UP
	var prima := PackedVector3Array()
	var prima_n := PackedVector3Array()
	var lungo := 0.0
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(da, n):
		var t := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, da)]).normalized()
		var x := su.cross(t)
		x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
		su = t.cross(x).normalized()
		var k := float(i - da) / (n - 1 - da)
		# la punta è un filo, poi si ingrossa verso di lei
		var r := raggio * smoothstep(0.0, 0.22, k + 0.01) * (0.72 + 1.5 * k * k) * (1.0 + 0.16 * sin(k * 38.0 - _t * 7.0))
		var anello := PackedVector3Array()
		var norm := PackedVector3Array()
		for j in LATI + 1:
			var a := TAU * j / LATI
			var d := x * cos(a) + su * sin(a)
			norm.append(d)
			anello.append(p[i] + d * r)
		if prima.size() > 0:
			var passo := p[i].distance_to(p[i - 1])
			for j in LATI:
				for q in [[0, j], [1, j], [0, j + 1], [1, j], [1, j + 1], [0, j + 1]]:
					var nuovo: bool = q[0] == 1
					_im.surface_set_normal(norm[q[1]] if nuovo else prima_n[q[1]])
					_im.surface_set_uv(Vector2(float(q[1]) / LATI, lungo + (passo if nuovo else 0.0)))
					_im.surface_add_vertex(anello[q[1]] if nuovo else prima[q[1]])
			lungo += passo
		prima = anello
		prima_n = norm
	_im.surface_end()
