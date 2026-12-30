extends Node
## La camera ha un padrone solo (RegiaCamera): i colpi hanno un verso e finiscono, la camera torna dritta, il campo non
## pulsa, le scene la prendono e la ridanno senza scatti, l'orizzonte non si muove da solo. E nessun altro file ci scrive.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/post-camera/test_regia_camera.gd

const DT := 1.0 / 60.0
## Chi scrive ancora sulla camera del giocatore o sul campo, e perché. L'elenco può solo accorciarsi.
const AMMESSI := {
	"res://scripts/player/regia_camera.gd": "è il padrone",
	"res://addons/grafica/impostazioni_grafiche.gd": "il campo di base delle Opzioni, per ogni camera che nasce",
	"res://scripts/regia/ti_rimette_a_posto.gd": "il risveglio da terra coi cerotti, regista: Ripresa",
	"res://scripts/interni/risveglio_squalo.gd": "a scena finita rimette dritta la camera (la scena passa da RegiaCamera), squadra stanze",
	"res://scripts/interni/interni.gd": "il risveglio semplice, senza squalo: squadra interni",
	"res://scripts/creature/squalo_fiume.gd": "lo squalo del fiume, bambini_squalo",
	"res://addons/grafica/getto_potente.gd": "il contraccolpo del getto, meccaniche: RegiaCamera.colpo",
	"res://scripts/game/effetti_inseguimento.gd": "il tremito dei morsi, torre e tunnel: RegiaCamera.colpo",
}

var _ok := 0
var _no := 0
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Grafica.salva_su_disco = false
	var pavimento := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	cs.shape = box
	cs.position.y = -0.5
	pavimento.add_child(cs)
	add_child(pavimento)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	for i in 30:
		await get_tree().physics_frame
	var r := RegiaCamera.attiva
	var base := float(Grafica.valore("fov"))
	r.set_process(false)

	# (dritta vuol dire ferma nel corpo: il respiro, ManiCamera, la muove di un paio di millimetri)
	# i colpi
	for c: Array in [["getto", Vector3.BACK, 0.6, 1.0], ["petto", Vector3.BACK, 0.0, 3.0], ["onda d'uscita", Vector3(1, 0, 1), 1.6, 3.0], ["presa", Vector3.FORWARD, 4.0, 9.0]]:
		RegiaCamera.colpo(c[1], c[2], c[3])
		r._process(DT)
		var subito := p.camera.position.length() + p.camera.rotation.length()
		var massimo := 0.0
		for i in 36:
			r._process(DT)
			massimo = maxf(massimo, rad_to_deg(p.camera.rotation.length()))
		var resto := rad_to_deg(p.camera.rotation.length()) + p.camera.position.length() * 100.0
		_controlla(subito > 0.001 and resto < 0.05 and massimo <= RegiaCamera.MAX_GRADI, "colpo «%s»: parte subito e in 0,6 s è finito (resta %.3f)" % [c[0], resto])
	for i in 60:
		RegiaCamera.colpo(Vector3.BACK, 4.0, 9.0)
		r._process(DT)
	_controlla(rad_to_deg(p.camera.rotation.length()) < RegiaCamera.MAX_GRADI + 0.5 and p.camera.position.length() < RegiaCamera.MAX_METRI + 0.01, "sessanta colpi di fila non passano il tetto")
	for i in 60:
		r._process(DT)
	_controlla(p.camera.transform.is_equal_approx(RegiaCamera.corpo) and is_equal_approx(p.camera.fov, base), "poi la camera è dritta e il campo è quello delle Opzioni")
	# a 30 e a 144 fotogrammi al secondo la stessa molla
	var esiti := []
	for fps: float in [30.0, 144.0]:
		RegiaCamera.azzera()
		RegiaCamera.colpo(Vector3.BACK, 4.0, 0.0)
		for i in int(fps * 0.1):
			r._process(1.0 / fps)
		esiti.append(rad_to_deg(p.camera.rotation.x))
	_controlla(absf(esiti[0] - esiti[1]) < 0.35, "il colpo è uguale a 30 e a 144 fps (%.2f° e %.2f°)" % esiti)
	# chi ha spento l'oscillazione non riceve colpi
	RegiaCamera.azzera()
	p.head_bob_enabled = false
	RegiaCamera.colpo(Vector3.BACK, 4.0, 9.0)
	r._process(DT)
	_controlla(p.camera.transform.is_equal_approx(RegiaCamera.corpo), "con l'oscillazione spenta niente colpi")
	p.head_bob_enabled = true
	# il campo
	RegiaCamera.campo(&"tubo", 14.0, 0.8)
	var scatto := 0.0
	var prima := p.camera.fov
	for i in 60:
		r._process(DT)
		scatto = maxf(scatto, absf(p.camera.fov - prima))
		prima = p.camera.fov
	_controlla(is_equal_approx(p.camera.fov, base + 14.0) and scatto < 0.5, "il campo del tubo arriva a +14 senza scatti")
	RegiaCamera.campo(&"tubo", 0.0, 0.5)
	for i in 40:
		r._process(DT)
	_controlla(is_equal_approx(p.camera.fov, base) and r._campi.is_empty(), "e torna")
	# una scena
	var posa := Ripresa.posa(Vector3(2, 1, 2), Vector3(5, 1, 2), 20.0)
	var salto := 0.0
	var dove := p.camera.global_position
	for i in 40:
		RegiaCamera.scena(&"prova", posa, 46.0, 0.5)
		r._process(DT)
		salto = maxf(salto, p.camera.global_position.distance_to(dove))
		dove = p.camera.global_position
	_controlla(p.camera.global_transform.is_equal_approx(posa) and is_equal_approx(p.camera.fov, 46.0) and salto < 0.3, "una scena prende la camera senza scatti (%.2f m al fotogramma)" % salto)
	RegiaCamera.lascia(&"prova", 0.4)
	for i in 30:
		r._process(DT)
	_controlla(p.camera.transform.is_equal_approx(RegiaCamera.corpo) and not RegiaCamera.occupata(), "e la ridà")
	# la ripresa
	var rip := Ripresa.da([{"t": 0.0, "pos": Vector3.ZERO, "guarda": Vector3.FORWARD, "campo": 62.0}, {"t": 1.0, "pos": Vector3(0, 0, -1), "campo": 46.0, "curva": &"svelta"}, {"t": 1.05, "campo": 84.0, "curva": &"cade"}])
	_controlla(rip.a(-1.0)["campo"] == 62.0 and rip.a(2.0)["campo"] == 84.0 and (rip.a(2.0)["pos"] as Vector3).z == -1.0 and rip.a(0.3)["campo"] < 55.0, "la ripresa riempie le chiavi e segue le curve")
	# fermo e spaventato: niente si muove
	r.set_process(true)
	Percezione.chiama(Vector3(3, 1, 3), 1.0)
	var gira := 0.0
	for i in 60:
		var b := p.camera.global_basis
		await get_tree().process_frame
		gira = maxf(gira, rad_to_deg(b.get_rotation_quaternion().angle_to(p.camera.global_basis.get_rotation_quaternion())))
	Percezione.libera()
	_controlla(gira < 0.02, "chiamata da lei, ferma: l'orizzonte non si muove (%.3f°)" % gira)
	_scritture()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	p.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if _no == 0 else 1)


## Nessun altro file scrive sulla camera del giocatore: né posa, né campo, né offset.
func _scritture() -> void:
	const CHI := "(?:p|_p|player|giocatore|gioc|g)\\.camera"
	const COSA := "\\.(?:(?:global_)?(?:transform|position|rotation|basis)|fov|h_offset|v_offset)(?:\\.\\w+)?\\s*[-+*]?=[^=]"
	var diretta := RegEx.create_from_string("\\b" + CHI + COSA)
	var presa := RegEx.create_from_string("(\\w+)\\s*(?::\\s*Camera3D\\s*)?:?=\\s*" + CHI + "\\b(?!\\.)")
	var trovati := []
	for f in _file("res://scripts") + _file("res://addons"):
		if AMMESSI.has(f):
			continue
		# funzione per funzione: conta chi prende la camera del giocatore e poi ci scrive (le camere proprie non contano)
		for corpo in FileAccess.get_file_as_string(f).split("\nfunc "):
			if not corpo.contains(".camera"):
				continue
			var male := diretta.search(corpo) != null
			for m in presa.search_all(corpo):
				male = male or RegEx.create_from_string("\\b" + m.get_string(1) + COSA).search(corpo) != null
			if male:
				trovati.append("%s (%s)" % [f, corpo.get_slice("(", 0)])
	_controlla(trovati.is_empty(), "nessun altro file scrive sulla camera del giocatore %s" % ["" if trovati.is_empty() else str(trovati)])


func _file(dove: String) -> Array:
	var out := []
	for n in DirAccess.get_files_at(dove):
		if n.ends_with(".gd"):
			out.append(dove.path_join(n))
	for d in DirAccess.get_directories_at(dove):
		if d != "scartati":
			out += _file(dove.path_join(d))
	return out


func _controlla(vero: bool, testo: String) -> void:
	if vero:
		_ok += 1
	else:
		_no += 1
	print(("  ok   " if vero else "  NO   ") + testo)
