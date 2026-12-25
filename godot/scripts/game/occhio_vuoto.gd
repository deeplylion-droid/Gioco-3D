class_name OcchioVuoto
extends SubViewport
## Una camera piccola che non guarda niente, accesa dalla schermata di caricamento finché la sala non si vede (0.8.2). Il motore mette in
## coda le pipeline delle mesh nuove, nei suoi thread, solo quando disegna qualcosa in 3D: dal caricamento alla sala non c'è nessuna camera,
## e tutto quello che la sala crea entrando aspettava il suo primo fotogramma, fermo e nero. Con questa si preparano mentre la sala entra.
## Le luci con le ombre, i riflessi e l'ambiente sono quelli della sala: anche da loro il motore capisce quali versioni gli serviranno.
## Durante lo spot no: il suo primo fotogramma prepara gli effetti dell'ambiente, e il filmato si fermerebbe un attimo appena cominciato.

const RESTA := 30      # fotogrammi, dopo che lo schermo è libero
## Come il mondo di prova del riscaldamento. Più piccola non si può: con 16 pixel l'alone e la luce rimbalzata non hanno abbastanza
## livelli, e il motore scrive una ventina di errori a ogni fotogramma (test_occhio_vuoto.gd).
const LATO := 64

static var acceso := true
var _da := 0


static func apri(albero: SceneTree) -> OcchioVuoto:
	if not acceso or DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return null
	var o := albero.root.get_node_or_null(^"OcchioVuoto") as OcchioVuoto
	if o == null or o.is_queued_for_deletion():
		o = OcchioVuoto.new()
		o.name = "OcchioVuoto"
		albero.root.add_child.call_deferred(o)
	return o


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2i(LATO, LATO)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RiscaldamentoShader.copia_viewport(self, get_tree().root)
	positional_shadow_atlas_size = 256
	var amb := RiscaldamentoShader.ambiente()
	if amb:
		amb.volumetric_fog_enabled = false      # (qui non serve, e costa)
		var we := WorldEnvironment.new()
		we.environment = amb
		add_child(we)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var palla := MeshInstance3D.new()
	palla.mesh = SphereMesh.new()
	(palla.mesh as SphereMesh).radial_segments = 8
	(palla.mesh as SphereMesh).rings = 4
	palla.position = Vector3(0, 0, -2)
	add_child(palla)
	for l: Light3D in [OmniLight3D.new(), SpotLight3D.new(), DirectionalLight3D.new()]:
		l.shadow_enabled = true
		add_child(l)
	var sonda := ReflectionProbe.new()
	sonda.update_mode = ReflectionProbe.UPDATE_ONCE
	sonda.size = Vector3.ONE * 6.0
	add_child(sonda)


func _process(_delta: float) -> void:
	var s := get_tree().current_scene
	var dove := s.scene_file_path if s else ""
	if dove.ends_with("sala_principale.tscn") and Dissolvenza.schermo_libero(get_tree()) or dove.ends_with("menu_principale.tscn") and s.visible:
		_da += 1
		if _da > RESTA:
			queue_free()
	else:
		_da = 0
