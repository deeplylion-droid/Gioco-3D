extends Node
## «Continua» e una morte per ogni checkpoint di una partenza di prova (MenuProva), guardate da fine_guarda.gd: che cosa si vede nei primi
## secondi, chi compare davanti agli occhi, quanto dura il nero, dove ci si ritrova.
## Uso: fine_ripartenze.gd <cartella> partenza=torre[,tunnel] [salvataggio=res://…json] [vecchi=res://…json,…: solo «Continua» da ognuno] [modo=righe|foto] [ogni=0.3] [dopo=5: secondi
##      guardati dopo ogni ripartenza] [salta=0 quanti=99: quali checkpoint dopo il primo] [causa=medusa] [solo_continua=1]
##      [aspetta_lei=60: fermi dove si riparte, finché lei prende] [vicino=30] [scala=0.6] [disegni=3] --senza-riscaldamento
## I file: <partenza>_<giro>_NNN.jpg; righe.tsv ha tutto.

const GUARDA := preload("res://tests/collaudo/fine_guarda.gd")
const STRADA := preload("res://tests/collaudo/fine_strada.gd")
## Quali checkpoint sono di ogni partenza (inizio della chiave).
const DI := {"sala_buio": ["Gioco/"], "torre": ["SalaTorre/Checkpoint"], "inseguimento": ["SalaTorre/SalaInseguimento/"],
	"tunnel": ["SalaSottomarino/"], "stazione": ["SalaSottomarino/"], "abisso": ["SalaSottomarino/"], "portello": ["SalaSottomarino/"],
	"risalita": ["Tecnici/Logica/Checkpoint/CheckpointT7"], "rapide": ["60_rapide_innesto/"], "fiume": ["Risalita/Fiume/", "Risalita/Infermeria/"],
	"pozze": ["Risalita/StanzaPozze/"], "camerini": ["Risalita/ZonaQuinte/QuinteShow/CheckpointTana"],
	"passerella": ["Risalita/ZonaQuinte/QuinteShow/CheckpointSegno", "Risalita/ZonaQuinte/QuinteShow/CheckpointPalco"], "vasca_show": ["Risalita/ZonaVasca/"],
	"deposito": ["Risalita/Deposito/", "Tecnici/Logica/Checkpoint/CheckpointMagazzino"]}

var o: Node
var a := {}
var _ok := 0
var _ko := 0
var p: Player:
	get:
		return GameState.player if GameState.player and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args().slice(1)
	for x in args:
		if "=" in x:
			a[x.get_slice("=", 0)] = x.substr(x.find("=") + 1)
	Game.pause_on_focus_loss = false
	Game.come_nel_gioco = true
	Regista.attivo = true
	o = GUARDA.new()
	o.cartella = args[0]
	o.modo = a.get("modo", "righe")
	o.ogni = 1e9
	o.disegni = int(a.get("disegni", "3"))
	o.vicino = float(a.get("vicino", "30"))
	o.scala = float(a.get("scala", "0.6"))
	o.svelto = a.get("svelto", "0") == "1"
	o.da_subito = true
	STRADA._grafica(o.modo, a.get("preset", "alto"), o.scala)
	get_tree().root.add_child.call_deferred(o)
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok    " if c else "  FALLITO ", cosa)
	o._righe.append("%.2f\t%s\t%s\t%s" % [o._tempo, o.tappa, "ok" if c else "FALLITO", cosa])


func _run() -> void:
	await get_tree().process_frame
	for id: String in String(a.get("partenza", "torre" if not a.has("vecchi") else "")).split(",", false):
		await _partenza(id)
	# (i salvataggi delle versioni di prima: «Continua», e i primi secondi)
	for f: String in String(a.get("vecchi", "")).split(",", false):
		var nome := "%s_%s" % [f.get_base_dir().get_file(), f.get_file().get_basename()]
		print("== ", nome)
		o.vai(nome)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(f), GameState.SAVE_PATH)
		check(GameState.continue_from_disk(), "%s: «Continua» parte" % nome)
		await _arriva(nome)
	o.finisci()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _partenza(id: String) -> void:
	print("== ", id)
	o.vai(id + " continua")
	if a.has("salvataggio"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(String(a["salvataggio"])), GameState.SAVE_PATH)
		check(GameState.continue_from_disk(), "«Continua» dal salvataggio")
	else:
		check(MenuProva.parti(get_tree(), id), "la partenza c'è")
	if not await _arriva(id + "_continua"):
		return
	if a.has("solo_continua"):
		return
	if a.has("aspetta_lei"):
		await _aspetta_lei(id)
		return
	# da qui, un checkpoint per volta: ci si mette dentro, il gioco salva, si muore, si riparte
	var livello := get_tree().current_scene
	var quali: Array = livello.find_children("*", "Checkpoint", true, false).filter(func(c: Checkpoint) -> bool:
		return (DI.get(id, [""]) as Array).any(func(s: String) -> bool: return String(livello.get_path_to(c)).begins_with(s)))
	quali.sort_custom(func(x: Checkpoint, y: Checkpoint) -> bool: return x.order < y.order)
	var nomi: Array = quali.map(func(c: Checkpoint) -> String: return String(livello.get_path_to(c)))
	var adesso := String(GameState.snapshot.get("checkpoint", ""))
	nomi = nomi.slice(maxi(nomi.find(adesso), 0))
	print("  checkpoint: ", nomi)
	await _muori(id, adesso)
	var da := int(a.get("salta", "0"))
	for n: String in nomi.slice(1).slice(da, da + int(a.get("quanti", "99"))):
		var c := get_tree().current_scene.get_node_or_null(NodePath(n)) as Checkpoint
		if c == null or p == null:
			check(false, "%s: il checkpoint %s c'è" % [id, n])
			continue
		# (nell'area: la ripartenza può stare qualche metro più in là, dove comincia il tratto dopo)
		var t := c.get_spawn_transform()
		p.teleport(c.global_position + Vector3.UP * 0.05, atan2(t.basis.z.x, t.basis.z.z), 0.0)
		var salvato := await _finche(func() -> bool: return String(GameState.snapshot.get("checkpoint", "")) == n, 4.0)
		check(salvato, "%s: entrando si salva (in %s, si riparte da %s)" % [n, c.global_position.snappedf(0.1), t.origin.snappedf(0.1)])
		if GameState.is_dying:
			check(false, "%s: entrando si muore (%s) a %s" % [n, GameState.last_death_cause, p.global_position.snappedf(0.1) if p else Vector3.ZERO])
			await _dopo_una_morte(id + "_" + n.get_file())
			continue
		await _passano(1.0)
		await _muori(id, n)
	# (la vasca dello show non ha nodi Checkpoint: salva da sé a ogni tappa)
	if id == "vasca_show":
		for s: StringName in [&"bordo", &"isola", &"palco"]:
			var v := _vasca_viva()
			check(v != null, "vasca_show: la vasca c'è prima di %s" % s)
			if v == null:
				return
			v.raggiunta(s)
			await _passano(0.5)
			check(String(GameState.snapshot.get("checkpoint", "")) == "show_" + s, "vasca_show: salvato show_%s" % s)
			await _muori(id, "show_" + s)
			v = _vasca_viva()
			check(v != null and v.tappa == s, "vasca_show: si riparte dalla tappa %s (%s)" % [s, v.tappa if v else &"-"])


func _vasca_viva() -> VascaShow:
	var s := get_tree().current_scene
	var z := s.get_node_or_null(^"Risalita/ZonaVasca") if s else null
	return z.get(&"vasca") as VascaShow if z else null


## Fino a quando si gioca; poi si guarda.
func _arriva(nome: String) -> bool:
	var t0 := Time.get_ticks_msec()
	# (il caricamento non si disegna: si guarda da quando la schermata comincia ad andarsene)
	var arrivato := false
	while Time.get_ticks_msec() - t0 < 1200000:
		await get_tree().process_frame
		var s := get_tree().root.get_node_or_null(^"SogliaCaricamento")
		var via := s == null or bool(s.get(&"_va"))
		if via and p and not GameState.is_restoring() and get_tree().current_scene and get_tree().current_scene.scene_file_path.contains("sala_principale"):
			arrivato = true
			break
	check(arrivato, "%s: la sala arriva (%.0f s di orologio)" % [nome, (Time.get_ticks_msec() - t0) / 1000.0])
	if arrivato:
		await _guarda(nome, float(a.get("dopo", "5")))
	return arrivato


## Guarda per tanti secondi: uno scatto (o una riga) ogni tanto.
func _guarda(nome: String, secondi: float) -> void:
	var ogni := float(a.get("ogni", "0.3"))
	var da: float = o._tempo
	var libero := -1.0
	var comandi := -1.0
	var k := 0
	while o._tempo - da < secondi:
		if libero < 0.0 and o._coperto() == "" and Dissolvenza.schermo_libero(get_tree()):
			libero = o._tempo - da
		if comandi < 0.0 and p and p.input_enabled:
			comandi = o._tempo - da
		if o._tempo - da >= k * ogni:
			k += 1
			o.tappa = nome
			if o.modo == "foto":
				await o._scatta("")
			else:
				o._righe.append(o._stato())
		await get_tree().process_frame
	var g := p
	var atteso: Array = (GameState.snapshot.get("player", {}) as Dictionary).get("position", [])
	var q := Vector3(atteso[0], atteso[1], atteso[2]) if atteso.size() == 3 else Vector3.ZERO
	check(libero >= 0.0 and libero < 4.0, "%s: si vede dopo %.1f s" % [nome, libero])
	check(comandi >= 0.0 and comandi < 4.0, "%s: i comandi dopo %.1f s" % [nome, comandi])
	check(not GameState.is_dying, "%s: nei primi %.0f s non si muore da soli" % [nome, secondi])
	check(g != null and g.is_on_floor(), "%s: in piedi a %s" % [nome, g.global_position.snappedf(0.01) if g else "?"])
	check(g != null and g.global_position.distance_to(q) < 1.5, "%s: dove dice il salvataggio (%s)" % [nome, q.snappedf(0.01)])


func _muori(id: String, dove: String) -> void:
	if p == null:
		return
	var nome := "%s_%s" % [id, dove.get_file()]
	var sala := get_tree().current_scene
	print("  -- muore a ", dove)
	o.vai(nome + "_morte")
	GameState.kill_player(StringName(a.get("causa", "medusa")))
	var da: float = o._tempo
	var k := 0
	var ogni := float(a.get("ogni", "0.3")) * 2.0
	while is_instance_valid(sala) and get_tree().current_scene == sala and o._tempo - da < 20.0:
		if o.modo == "foto" and o._tempo - da >= k * ogni and o._tempo - da < 5.6:
			k += 1
			await o._scatta("")
		await get_tree().process_frame
	print("  la scena della morte: %.1f s" % (o._tempo - da))
	o._righe.append("%.2f\t%s\tMORTE\tdurata %.1f s" % [o._tempo, nome, o._tempo - da])
	await _arriva(nome + "_riparte")


## Si è morti senza volerlo: si aspetta la ripartenza.
func _dopo_una_morte(nome: String) -> void:
	var sala := get_tree().current_scene
	var da: float = o._tempo
	while is_instance_valid(sala) and get_tree().current_scene == sala and o._tempo - da < 20.0:
		await get_tree().process_frame
	await _arriva(nome + "_riparte")


## Fermi dove si riparte finché lei prende: la presa vera, la morte, la ripartenza.
func _aspetta_lei(id: String) -> void:
	var da: float = o._tempo
	var limite := float(a["aspetta_lei"])
	var ogni := float(a.get("ogni", "0.3"))
	var k := 0
	o.tappa = id + "_fermo"
	while not GameState.is_dying and o._tempo - da < limite:
		if o._tempo - da >= k * maxf(ogni * 4.0, 1.0):
			k += 1
			if o.modo == "foto":
				await o._scatta("")
			else:
				o._righe.append(o._stato())
		await get_tree().process_frame
	check(GameState.is_dying, "%s: stando fermi lei prende dopo %.1f s (%s)" % [id, o._tempo - da, GameState.last_death_cause])
	if not GameState.is_dying:
		return
	var sala := get_tree().current_scene
	da = o._tempo
	k = 0
	o.tappa = id + "_presa"
	while is_instance_valid(sala) and get_tree().current_scene == sala and o._tempo - da < 20.0:
		if o.modo == "foto" and o._tempo - da >= k * ogni and o._tempo - da < 5.6:
			k += 1
			await o._scatta("")
		await get_tree().process_frame
	await _arriva(id + "_dopo_la_presa")


func _finche(f: Callable, secondi: float) -> bool:
	var da: float = o._tempo
	while o._tempo - da < secondi:
		if f.call():
			return true
		await get_tree().process_frame
	return f.call()


func _passano(secondi: float) -> void:
	var da: float = o._tempo
	while o._tempo - da < secondi:
		await get_tree().process_frame
