extends Node
## Test: le attese a fotogrammi nei cicli non si interrompono con un errore se il nodo esce dalla scena a metà
## (terza regola di docs/tecnico/thread/LEGGIMI.md, controllo tools/ci/controllo_attese_albero.py; collaudo della 0.5.0,
## 17 dicembre: SalaTorre._prepara_triangoli_luci in test_continua, «Invalid access to property or key 'process_frame'
## on a base object of type 'null instance'»).
## Per ognuno dei quattro casi: la funzione parte, a metà dell'attesa il nodo esce dall'albero, e la funzione deve
## finire (non restare interrotta: si guarda che arrivi in fondo) senza errori (la CI cerca «SCRIPT ERROR» nel log):
## 1. SalaTorre._prepara_triangoli_luci: i compiti dei triangoli si aspettano fino in fondo dall'albero del gioco;
## 2. SalaSottomarino.mostra_finale_per_controllo (il gesto del bambino col cubo): finisce lì;
## 3. ObloLei.giro_nella_sua_luce: esce dal giro e libera la luce e la vista;
## 4. LeiTunnel.prepara (le pose del riscaldamento): finiscono lì. Solo con un renderer vero: senza schermo la
##    preparazione non parte (e il caso lo dice).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_attese_fuori_albero.gd
##      (e col renderer Vulkan, nel passo della CI col renderer vero, per il caso 4)

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Fa partire [param chiamata] (una funzione con delle attese), dopo [param prima] fotogrammi toglie [param nodo]
## dall'albero e aspetta al più [param dopo] fotogrammi che la funzione finisca. Vero se è finita.
func _esce_a_meta(chiamata: Callable, nodo: Node, prima: int, dopo: int) -> Array:
	var fatto := [false]
	var avvia := func() -> void:
		await chiamata.call()
		fatto[0] = true
	avvia.call()
	await _fotogrammi(prima)
	var era_finita: bool = fatto[0]
	var padre := nodo.get_parent()
	if padre:
		padre.remove_child(nodo)
	var f := 0
	while not fatto[0] and f < dopo:
		await get_tree().process_frame
		f += 1
	return [fatto[0], era_finita, f, padre]


func _run() -> void:
	var giocatore := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(giocatore)
	GameState.player = giocatore
	await _fotogrammi(3)

	print("1. la torre: i triangoli delle luci")
	var torre := (load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate() as SalaTorre
	add_child(torre)
	await _fotogrammi(5)
	var r: Array = await _esce_a_meta(func(): await torre._prepara_triangoli_luci(), torre, 2, 60 * 30)
	check(r[0] and not r[1], "esce a metà: la funzione arriva in fondo lo stesso, coi compiti aspettati (%d fotogrammi dopo)" % r[2])
	torre.free()

	print("2. il tunnel: il gesto del bambino col cubo nel controllo di posizionamento")
	var sala := SalaSottomarino.new()
	add_child(sala)
	sala.costruisci()
	await _fotogrammi(3)
	r = await _esce_a_meta(func(): await sala.mostra_finale_per_controllo(true), sala, 10, 200)
	check(sala._bambini_finale.size() > 0 and r[0] and not r[1], "esce a metà: la funzione finisce lì (%d fotogrammi dopo)" % r[2])

	print("4. il tunnel: le pose di lei nel riscaldamento")
	if DisplayServer.get_name() == "headless":
		print("  (senza schermo la preparazione di lei del tunnel non parte: il caso si prova col renderer vero)")
	else:
		add_child(sala)
		await _fotogrammi(3)
		var lt := sala.lei_tunnel
		r = await _esce_a_meta(func(): await lt.prepara(get_viewport()), sala, 3, 60 * 30)
		check(r[0] and not r[1], "esce a metà: le pose finiscono lì (%d fotogrammi dopo)" % r[2])
	if sala.is_inside_tree():
		remove_child(sala)
	sala.free()

	print("3. l'oblò: il giro nella sua luce")
	var oblo := ObloLei.new()
	add_child(oblo)
	await _fotogrammi(2)
	oblo.prepara_lei(0)
	await _fotogrammi(2)
	var pronta := oblo.lei != null and oblo.lei.lei != null
	if pronta:
		oblo.lei.lei.visible = true
	var luci_prima := giocatore.camera.find_children("*", "OmniLight3D", true, false).size()
	r = await _esce_a_meta(func(): await oblo.giro_nella_sua_luce(get_viewport(), 4), oblo, 26, 300)
	await _fotogrammi(3)
	var luci_dopo := giocatore.camera.find_children("*", "OmniLight3D", true, false).size()
	check(pronta and r[0] and not r[1] and luci_dopo == luci_prima,
			"esce a metà: il giro finisce e non lascia luci accese sul giocatore (%d fotogrammi dopo, luci %d -> %d)" % [r[2], luci_prima, luci_dopo])
	oblo.free()

	print("3b. l'oblò: a metà del giro sparisce la camera del giocatore (un cambio di scena)")
	var oblo2 := ObloLei.new()
	add_child(oblo2)
	await _fotogrammi(2)
	oblo2.prepara_lei(0)
	await _fotogrammi(2)
	if oblo2.lei != null and oblo2.lei.lei != null:
		oblo2.lei.lei.visible = true
	var fatto := [false]
	var avvia := func() -> void:
		await oblo2.giro_nella_sua_luce(get_viewport(), 4)
		fatto[0] = true
	avvia.call()
	# (dopo i sei versi, nel giro dagli occhi del giocatore: la luce è sulla sua camera)
	await _fotogrammi(26)
	var con_luce := giocatore.camera.find_children("*", "OmniLight3D", true, false).size()
	giocatore.queue_free()
	var f := 0
	while not fatto[0] and f < 300:
		await get_tree().process_frame
		f += 1
	check(con_luce > 0 and fatto[0], "il giro arriva in fondo anche con la camera liberata a metà (luce sulla camera prima: %d; %d fotogrammi)" % [con_luce, f])
	oblo2.free()

	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
