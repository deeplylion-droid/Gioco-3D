extends Node
## L'acqua resta acqua anche quando la fotografia della stanza che usa come riflesso (WaterEnvCapture) ha dentro valori non validi, infiniti o
## negativi: al loro posto vale il colore di riserva. Dal 24 al 31 dicembre un solo valore non valido spegneva tutto quello che si vede
## attraverso il pelo: fasce nere nel lava-piedi, dove l'acqua si usa per la prima volta. Gira col renderer vero: senza schermo gli shader non girano.
## CI: {"nome": "L'acqua con la fotografia della stanza guasta: niente fasce nere", "fps": 0, "vulkan": true}
## Uso: xvfb-run godot --rendering-driver vulkan --path godot --script res://tests/run.gd -- res://tests/squadre/regole/test_acqua_foto_guasta.gd
## Con «shader=<file>» prova un altro shader al posto di quello del gioco (per vedere che senza la correzione è rosso).

const SHADER := "res://addons/acqua/shaders/water_surface.gdshader"
const LATO := Vector2i(192, 108)

var _ok := 0
var _ko := 0
var _vista: SubViewport
var _acqua: ShaderMaterial


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	if DisplayServer.get_name() == "headless":
		print("  (senza schermo gli shader non girano: niente da provare)")
		_fine()
		return
	_scena()
	for dove in [0.0, 1.0]:
		_acqua.set_shader_parameter(&"riflesso_in_emissione", dove)
		var strada := "riflesso nell'emissione" if dove > 0.0 else "riflesso nella luce"
		var riserva := await _scatto(null)
		var piena := await _scatto(_foto(PackedFloat32Array([2.0])))
		check(_luce(riserva) > 0.08, "%s: senza fotografia il fondo si vede attraverso l'acqua (%.3f)" % [strada, _luce(riserva)])
		check(_luce(piena) > _luce(riserva) + 0.01, "%s: con una fotografia chiara l'acqua riflette di più (%.3f)" % [strada, _luce(piena)])
		for caso in [["non validi", [NAN]], ["infiniti", [INF]], ["non validi a righe", [NAN, NAN, NAN, NAN, 0.0, 0.0, 0.0, 0.0]], ["negativi", [-3.0]]]:
			var im := await _scatto(_foto(PackedFloat32Array(caso[1])))
			check(_neri(im) <= _neri(riserva) + 0.01 and _distanza(im, riserva) < 0.02,
					"%s: valori %s, l'acqua resta com'è senza fotografia (neri %.0f%%, distanza %.3f)" % [strada, caso[0], _neri(im) * 100.0, _distanza(im, riserva)])
	_fine()


func _fine() -> void:
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


## Una vaschetta di tre metri col fondo chiaro, una lampada e chi guarda da sopra il bordo.
func _scena() -> void:
	_vista = SubViewport.new()
	_vista.size = LATO
	_vista.own_world_3d = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color.BLACK
	var we := WorldEnvironment.new()
	we.environment = amb
	_vista.add_child(we)
	var fondo := MeshInstance3D.new()
	fondo.mesh = PlaneMesh.new()
	(fondo.mesh as PlaneMesh).size = Vector2(6, 6)
	var chiaro := StandardMaterial3D.new()
	chiaro.albedo_color = Color(0.8, 0.8, 0.8)
	chiaro.roughness = 1.0
	fondo.material_override = chiaro
	fondo.position.y = -0.3
	_vista.add_child(fondo)
	var lampada := OmniLight3D.new()
	lampada.position = Vector3(0.0, 2.2, 0.0)
	lampada.omni_range = 8.0
	lampada.light_energy = 3.0
	lampada.light_specular = 0.0
	_vista.add_child(lampada)
	_acqua = ShaderMaterial.new()
	_acqua.shader = load(SHADER)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shader="):
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(a.trim_prefix("shader="))
			_acqua.shader = sh
			print("  (shader: %s)" % a)
	_acqua.set_shader_parameter(&"normal_a", WaterBody.NORMAL_A)
	_acqua.set_shader_parameter(&"normal_b", WaterBody.NORMAL_B)
	_acqua.set_shader_parameter(&"foam_tex", WaterBody.FOAM_TEX)
	_acqua.set_shader_parameter(&"foam_shore_amount", 0.0)
	_acqua.set_shader_parameter(&"reflection_mode", 0)
	var pelo := MeshInstance3D.new()
	pelo.mesh = PlaneMesh.new()
	(pelo.mesh as PlaneMesh).size = Vector2(6, 6)
	pelo.material_override = _acqua
	_vista.add_child(pelo)
	var occhi := Camera3D.new()
	_vista.add_child(occhi)
	occhi.look_at_from_position(Vector3(0.0, 1.5, 1.6), Vector3(0.0, 0.0, 0.2))
	occhi.current = true


## Una fotografia della stanza finta: [param valori] messi in fila, uno per riga di punti, su tutte e sei le facce.
func _foto(valori: PackedFloat32Array) -> Cubemap:
	var lato := 16
	var dati := PackedFloat32Array()
	for y in lato:
		for x in lato:
			var v := valori[y % valori.size()]
			dati.append_array([v, v, v, 1.0])
	var facce: Array[Image] = []
	for i in 6:
		var im := Image.create_from_data(lato, lato, false, Image.FORMAT_RGBAF, dati.to_byte_array())
		im.generate_mipmaps()
		facce.append(im)
	var c := Cubemap.new()
	c.create_from_images(facce)
	return c


func _scatto(foto: Cubemap) -> Image:
	_acqua.set_shader_parameter(&"env_cubemap", foto)
	_acqua.set_shader_parameter(&"env_cubemap_valid", foto != null)
	for i in 4:
		await RenderingServer.frame_post_draw
	return _vista.get_texture().get_image()


## Solo il mezzo dell'immagine: lì c'è di sicuro acqua.
func _punti(im: Image) -> Array[Color]:
	var out: Array[Color] = []
	for y in range(LATO.y / 4, LATO.y * 3 / 4, 2):
		for x in range(LATO.x / 4, LATO.x * 3 / 4, 2):
			out.append(im.get_pixel(x, y))
	return out


func _luce(im: Image) -> float:
	var s := 0.0
	var p := _punti(im)
	for c in p:
		s += (c.r + c.g + c.b) / 3.0
	return s / p.size()


func _neri(im: Image) -> float:
	var n := 0
	var p := _punti(im)
	for c in p:
		if maxf(c.r, maxf(c.g, c.b)) < 0.03:
			n += 1
	return float(n) / p.size()


func _distanza(a: Image, b: Image) -> float:
	var s := 0.0
	var p := _punti(a)
	var q := _punti(b)
	for i in p.size():
		s += (absf(p[i].r - q[i].r) + absf(p[i].g - q[i].g) + absf(p[i].b - q[i].b)) / 3.0
	return s / p.size()
