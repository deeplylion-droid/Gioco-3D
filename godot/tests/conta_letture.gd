extends RefCounted
## Quante texture legge ogni punto di una vista: al posto di ogni materiale opaco il suo stesso shader, riscritto in modo che a ogni lettura
## aggiunga uno a un conto (anche dentro gli if: contano solo le letture che quel punto fa davvero) e dia il conto come colore. Vale per gli
## shader nostri e per quelli dei materiali di serie. Le cose trasparenti si spengono. Lo usa confronto_materiali.gd con --conta.
## Nell'immagine: il rosso è il conto su 64, il verde pieno dice che è un muro coi materiali nuovi (pelle_*, superficie*), il blu che c'è qualcosa.

const LETTURE := ["texture", "textureLod", "textureGrad", "textureProj", "textureProjLod", "texelFetch", "textureGather"]
const FINO_A := 64.0
var _camera: Camera3D
var _cambiati: Array = []
var _spenti: Array = []
var _fatti := {}         # shader -> il suo che conta
var _rid: Array = []
var _prima := {}


func prepara(albero: SceneTree, camera: Camera3D, trasparente: Callable, materiali_di: Callable) -> void:
	_camera = camera
	var v := camera.get_viewport()
	for x: StringName in [&"screen_space_aa", &"msaa_3d", &"use_taa", &"use_debanding", &"scaling_3d_mode", &"scaling_3d_scale"]:
		_prima[x] = v.get(x)
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.use_taa = false
	v.use_debanding = false
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	camera.environment = e
	camera.attributes = CameraAttributesPractical.new()
	camera.compositor = Compositor.new()
	for c: CanvasLayer in albero.root.find_children("*", "CanvasLayer", true, false):
		if c.visible:
			c.visible = false
			_spenti.append(c)
	var no := {}
	for n: VisualInstance3D in albero.root.find_children("*", "VisualInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var m := n as MeshInstance3D
		if m == null or m.mesh == null or trasparente.call(m):
			if not n is Light3D:
				RenderingServer.instance_set_visible(n.get_instance(), false)
				_cambiati.append([n, -1])
			continue
		if m.material_override:
			var u := _che_conta(m.material_override, no)
			RenderingServer.instance_geometry_set_material_override(m.get_instance(), u)
			_cambiati.append([m, -2])
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat:
				RenderingServer.instance_set_surface_override_material(m.get_instance(), i, _che_conta(mat, no))
				_cambiati.append([m, i])
	print("LETTURE   shader che contano: %d, superfici %d, senza conto: %s" % [_fatti.size(), _cambiati.size(), str(no.keys())])


func rimetti() -> void:
	for c: Array in _cambiati:
		var m := c[0] as VisualInstance3D
		if c[1] == -1:
			RenderingServer.instance_set_visible(m.get_instance(), true)
		elif c[1] == -2:
			RenderingServer.instance_geometry_set_material_override(m.get_instance(), (m as MeshInstance3D).material_override.get_rid())
		else:
			var s := (m as MeshInstance3D).get_surface_override_material(c[1])
			RenderingServer.instance_set_surface_override_material(m.get_instance(), c[1], s.get_rid() if s else RID())
	for c: CanvasLayer in _spenti:
		c.visible = true
	_spenti.clear()
	_cambiati.clear()
	for x: StringName in _prima:
		_camera.get_viewport().set(x, _prima[x])
	_camera.environment = null
	_camera.attributes = null
	_camera.compositor = null
	for r: RID in _rid:
		RenderingServer.free_rid(r)
	_rid.clear()
	_fatti.clear()


## Il conto letto dall'immagine.
func leggi(im: Image) -> String:
	var p := im.get_data()
	var tutti := 0
	var conto := 0.0
	var nostri := 0
	var conto_nostri := 0.0
	var piu := 0
	for i in range(0, p.size(), 3):
		if p[i + 2] < 128:
			continue
		var k := roundi(Color8(p[i], 0, 0).srgb_to_linear().r * FINO_A)
		tutti += 1
		conto += k
		if p[i + 1] > 128:
			nostri += 1
			conto_nostri += k
			piu = maxi(piu, k)
	var pixel := p.size() / 3
	return "%.2f letture per punto in tutto; muri coi materiali nuovi: %.0f%% dell'immagine, %.2f letture per punto (al più %d); il resto %.2f; contati %.0f%%" % [conto / maxi(tutti, 1),
			100.0 * nostri / pixel, conto_nostri / maxi(nostri, 1), piu, (conto - conto_nostri) / maxi(tutti - nostri, 1), 100.0 * tutti / pixel]


func _che_conta(m: Material, no: Dictionary) -> RID:
	var sm := m as ShaderMaterial
	var r := RenderingServer.material_create()
	_rid.append(r)
	if sm == null or sm.shader == null:
		# (il testo di quelli di serie non si può leggere: le loro letture si sanno dalle voci accese)
		var k := _di_serie(m as BaseMaterial3D) if m is BaseMaterial3D else 0
		if not _fatti.has(k):
			_fatti[k] = _nuovo_shader("shader_type spatial;\nrender_mode unshaded, fog_disabled, cull_disabled;\nvoid fragment() { ALBEDO = vec3(%.1f / %.1f, 0.0, 1.0); }" % [k, FINO_A])
		RenderingServer.material_set_shader(r, _fatti[k])
		return r
	var suo := sm.shader.get_rid()
	var via := sm.shader.resource_path
	var nostro := via.contains("/superfici/") or via.contains("/interni/pelle_") or sm.shader.has_meta(&"conta_nostro")
	if not _fatti.has(suo):
		_fatti[suo] = _nuovo_shader(riscrivi(RenderingServer.shader_get_code(suo), nostro))
		if RenderingServer.get_shader_parameter_list(_fatti[suo]).is_empty() and not RenderingServer.get_shader_parameter_list(suo).is_empty():
			no[via] = true
	RenderingServer.material_set_shader(r, _fatti[suo])
	for u: Dictionary in RenderingServer.get_shader_parameter_list(suo):
		var x: Variant = RenderingServer.material_get_param(m.get_rid(), u["name"])
		if x != null:
			RenderingServer.material_set_param(r, u["name"], x)
	return r


func _nuovo_shader(codice: String) -> RID:
	var s := RenderingServer.shader_create()
	RenderingServer.shader_set_code(s, codice)
	_rid.append(s)
	return s


## Le letture di un materiale di serie: colore, metallo e ruvidità (o la ORM) ci sono sempre, le altre se la voce è accesa.
static func _di_serie(m: BaseMaterial3D) -> int:
	var k := 2 if m is ORMMaterial3D else 3
	for f: int in [BaseMaterial3D.FEATURE_EMISSION, BaseMaterial3D.FEATURE_NORMAL_MAPPING, BaseMaterial3D.FEATURE_RIM, BaseMaterial3D.FEATURE_CLEARCOAT,
			BaseMaterial3D.FEATURE_ANISOTROPY, BaseMaterial3D.FEATURE_HEIGHT_MAPPING, BaseMaterial3D.FEATURE_SUBSURFACE_SCATTERING,
			BaseMaterial3D.FEATURE_SUBSURFACE_TRANSMITTANCE, BaseMaterial3D.FEATURE_BACKLIGHT]:
		k += 1 if m.get_feature(f) else 0
	if m.get_feature(BaseMaterial3D.FEATURE_AMBIENT_OCCLUSION) and not m is ORMMaterial3D:
		k += 1
	if m.get_flag(BaseMaterial3D.FLAG_UV1_USE_TRIPLANAR):
		k *= 3
	if m.get_feature(BaseMaterial3D.FEATURE_DETAIL):
		k += 3
	return k


## Il testo dello shader, che conta le sue letture.
static func riscrivi(codice: String, nostro: bool) -> String:
	var c := RegEx.create_from_string("(?s)/\\*.*?\\*/").sub(codice, "", true)
	c = RegEx.create_from_string("//[^\\n]*").sub(c, "", true)
	# le funzioni: nome, dove comincia la lista dei parametri, dove il corpo
	var re := RegEx.create_from_string("\\b(?:lowp\\s+|mediump\\s+|highp\\s+)?[A-Za-z_]\\w*\\s+([A-Za-z_]\\w*)\\s*\\(([^(){};]*)\\)\\s*\\{")
	var corpi := {}
	var teste := {}
	for m in re.search_all(c):
		var nome := m.get_string(1)
		if nome in ["if", "for", "while", "switch"]:
			continue
		var fine := _chiusa(c, m.get_end() - 1, "{", "}")
		corpi[nome] = c.substr(m.get_end(), fine - m.get_end())
		teste[nome] = m
	var leggono := {}
	var lettura := RegEx.create_from_string("\\b(?:%s)\\s*\\(" % "|".join(LETTURE))
	for n: String in corpi:
		if lettura.search(corpi[n]):
			leggono[n] = true
	var cresce := true
	while cresce:
		cresce = false
		for n: String in corpi:
			if leggono.has(n):
				continue
			for l: String in leggono:
				if RegEx.create_from_string("\\b%s\\s*\\(" % l).search(corpi[n]):
					leggono[n] = true
					cresce = true
					break
	# da capo a fondo: fuori dalle funzioni com'è, dentro riscritto
	var fuori := ""
	var qui := 0
	for n: String in corpi:
		var m: RegExMatch = teste[n]
		fuori += c.substr(qui, m.get_start() - qui)
		var testa := m.get_string()
		var corpo: String = corpi[n]
		if n in ["vertex", "fragment", "light", "start", "process"]:
			corpo = "\n\tfloat _k = 0.0;" + _dentro(corpo, leggono)
			if n == "fragment":
				# (chi esce prima dalla funzione non conterebbe niente: nessuno dei nostri lo fa)
				corpo += "\n\tALBEDO = vec3(_k / %.1f, %s, 1.0);\n" % [FINO_A, "1.0" if nostro else "0.0"]
		elif leggono.has(n):
			var i := testa.rfind(")")
			testa = testa.substr(0, i) + (", " if not m.get_string(2).strip_edges().is_empty() else "") + "inout float _k" + testa.substr(i)
			corpo = _dentro(corpo, leggono)
		fuori += testa + corpo + "}"
		qui = m.get_end() + (corpi[n] as String).length() + 1
	fuori += c.substr(qui)
	var modo := RegEx.create_from_string("\\brender_mode\\s+").search(fuori)
	if modo:
		fuori = fuori.substr(0, modo.get_end()) + "unshaded, fog_disabled, " + fuori.substr(modo.get_end())
		fuori = fuori.replace("unshaded, fog_disabled, unshaded", "unshaded, fog_disabled")
		for doppio in ["fog_disabled", "unshaded"]:
			var riga := fuori.substr(modo.get_start(), fuori.find(";", modo.get_start()) - modo.get_start())
			if riga.count(doppio) > 1:
				var k := riga.rfind(doppio)
				var nuova := (riga.substr(0, k).strip_edges().trim_suffix(",") + riga.substr(k + doppio.length()))
				fuori = fuori.replace(riga, nuova)
	else:
		fuori = RegEx.create_from_string("shader_type\\s+spatial\\s*;").sub(fuori, "shader_type spatial;\nrender_mode unshaded, fog_disabled;")
	var dove := fuori.find(";", fuori.find("render_mode")) + 1
	return fuori.substr(0, dove) + "\nvec4 _t(vec4 v, inout float k) { k += 1.0; return v; }\n" + fuori.substr(dove)


## Il testo con le letture contate e il conto passato a chi legge.
static func _dentro(t: String, leggono: Dictionary) -> String:
	var fuori := ""
	var i := 0
	var re := RegEx.create_from_string("\\b([A-Za-z_]\\w*)\\s*\\(")
	while true:
		var m := re.search(t, i)
		if m == null:
			return fuori + t.substr(i)
		var nome := m.get_string(1)
		fuori += t.substr(i, m.get_start() - i)
		var fine := _chiusa(t, m.get_end() - 1, "(", ")")
		var arg := _dentro(t.substr(m.get_end(), fine - m.get_end()), leggono)
		if nome in LETTURE:
			fuori += "_t(%s(%s), _k)" % [nome, arg]
		elif leggono.has(nome):
			fuori += "%s(%s%s_k)" % [nome, arg, ", " if not arg.strip_edges().is_empty() else ""]
		else:
			fuori += "%s(%s)" % [nome, arg]
		i = fine + 1
	return fuori


## Dove si chiude la parentesi che si apre in [param da].
static func _chiusa(t: String, da: int, apre: String, chiude: String) -> int:
	var quante := 0
	for i in range(da, t.length()):
		if t[i] == apre:
			quante += 1
		elif t[i] == chiude:
			quante -= 1
			if quante == 0:
				return i
	return t.length()
