extends Node
## (di lavoro) La vetrina dello squalo: lo si guarda da fuori, in luce leggibile, mentre cammina, annusa, morde e corre. Il modello e la camera li
## scrive assets_src/mascotte/squalo2/vetrina.py --esporta. Un'immagine per ogni fotogramma del video, che si monta dopo.
## Uso: ... --fixed-fps 60 --resolution 1280x720 --script res://tests/run.gd -- res://tests/vetrina_squalo.gd <cartella> modello=... camera=... [da=0] [a=20] [fps=30]

const SUOLO := "shader_type spatial;
render_mode specular_schlick_ggx;
varying vec3 posto;
float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float macchie(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { posto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float riga(float x, float ogni, float mezza) { float d = abs(fract(x / ogni + 0.5) - 0.5) * ogni; float w = fwidth(x); return clamp((mezza + w * 0.5 - d) / max(w, 1e-5), 0.0, 1.0) * clamp(ogni * 0.5 / max(w, 1e-5) - 1.0, 0.0, 1.0); }
void fragment() {
	float m = macchie(posto.xz * 1.7) * 0.5 + macchie(posto.xz * 6.1) * 0.3 + macchie(posto.xz * 23.0) * 0.2;
	vec3 c = mix(vec3(0.024, 0.026, 0.030), vec3(0.055, 0.058, 0.064), m);
	float g = max(max(riga(posto.x, 1.0, 0.007), riga(posto.z, 1.0, 0.007)), 0.40 * max(riga(posto.x, 0.25, 0.003), riga(posto.z, 0.25, 0.003)));
	ALBEDO = mix(c, vec3(0.20, 0.21, 0.23), g * 0.8);
	ROUGHNESS = mix(0.50, 0.85, m);
	SPECULAR = 0.25;
}"

var o := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args.slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "user://vetrina")
	DirAccess.make_dir_recursive_absolute(cartella)
	var mondo := Node3D.new()
	add_child(mondo)
	var stato := GLTFState.new()
	var doc := GLTFDocument.new()
	var e := doc.append_from_buffer(FileAccess.get_file_as_bytes(o["modello"]), "", stato)
	if e != OK:
		printerr("SCRIPT ERROR: il modello non si apre: ", e)
		get_tree().quit(1)
		return
	var squalo := doc.generate_scene(stato, 60.0) as Node3D
	mondo.add_child(squalo)
	var strada: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(o["camera"]))
	var materiali := preload("res://scripts/creature/materiali_squalo.gd").new()
	materiali.veste(squalo)
	for n in squalo.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 20, 80))      # (va lontano: la scatola del modello resterebbe indietro)
	var amb := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color.BLACK
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.62, 0.68, 0.82)
	en.ambient_light_energy = 0.42
	en.tonemap_mode = Environment.TONE_MAPPER_AGX
	en.tonemap_exposure = 1.25
	en.ssao_enabled = true
	en.ssao_radius = 0.6
	en.ssao_intensity = 2.0
	en.fog_enabled = true
	en.fog_mode = Environment.FOG_MODE_DEPTH
	en.fog_light_color = en.background_color
	en.fog_depth_begin = 4.5
	en.fog_depth_end = 13.0
	en.fog_density = 1.0
	en.fog_sky_affect = 0.0
	amb.environment = en
	mondo.add_child(amb)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 90)
	suolo.mesh = pm
	var sh := Shader.new()
	sh.code = SUOLO
	var ms := ShaderMaterial.new()
	ms.shader = sh
	suolo.material_override = ms
	mondo.add_child(suolo)
	# tre luci da studio, attaccate alla camera di ogni ripresa: davanti e in alto da una parte, un filo di colore dietro, poco riempimento
	var chiave := DirectionalLight3D.new()
	chiave.light_color = Color(1.0, 0.93, 0.84)
	chiave.light_energy = 2.1
	chiave.shadow_enabled = true
	chiave.shadow_blur = 1.4
	chiave.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	chiave.directional_shadow_max_distance = 12.0
	mondo.add_child(chiave)
	var dietro := DirectionalLight3D.new()
	dietro.light_color = Color(0.72, 0.62, 1.0)
	dietro.light_energy = 1.5
	dietro.light_specular = 0.45
	dietro.shadow_enabled = true      # (se no accende le pieghe strette, dietro il ginocchio)
	dietro.shadow_blur = 1.4
	dietro.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	dietro.directional_shadow_max_distance = 12.0
	mondo.add_child(dietro)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 60.0
	mondo.add_child(cam)
	cam.make_current()
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X if o.get("msaa", "4") == "4" else Viewport.MSAA_2X
	var an := squalo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	an.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	an.play(an.get_animation_list()[0])
	var fps := int(o.get("fps", "30"))
	var scelti: Array[int] = []
	if o.has("t"):
		for x in str(o["t"]).split(","):
			scelti.append(roundi(float(x) * fps))
	else:
		for f in range(roundi(float(o.get("da", "0")) * fps), roundi(float(o.get("a", "20")) * fps)):
			scelti.append(f)
	var inizio := Time.get_ticks_msec()
	var fatti := 0
	for f in scelti:
		var i := mini(roundi(f * float(strada["fps"]) / fps), (strada["camera"] as Array).size() - 1)
		var c: Array = strada["camera"][i]
		an.seek(float(i) / float(strada["fps"]), true)
		materiali.aggiorna()
		cam.position = Vector3(c[0], c[1], c[2])
		cam.look_at(Vector3(c[3], c[4], c[5]))
		cam.fov = c[6]
		var av := -cam.global_basis.z
		av.y = 0.0
		av = av.normalized()
		var lato := av.cross(Vector3.UP)
		chiave.look_at_from_position(Vector3.ZERO, av * 0.62 + lato * 0.55 + Vector3.DOWN * 0.95)
		dietro.look_at_from_position(Vector3.ZERO, -av * 0.85 - lato * 0.55 + Vector3.DOWN * 0.50)
		for k in (4 if fatti == 0 else 1):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg(cartella.path_join("f_%04d.jpg" % f), 0.92)
		fatti += 1
		if fatti % 20 == 0:
			printerr("fotogramma %d, %.2f s a fotogramma" % [f, (Time.get_ticks_msec() - inizio) / 1000.0 / fatti])
	print("VETRINA: %d fotogrammi, %.2f s a fotogramma" % [fatti, (Time.get_ticks_msec() - inizio) / 1000.0 / maxi(fatti, 1)])
	get_tree().quit()
