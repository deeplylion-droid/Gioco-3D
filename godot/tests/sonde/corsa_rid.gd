extends SceneTree
## Sonda (ambienti-1, 22 dic): la corsa sulle tabelle dei RID del RenderingServer, come nel caricamento a thread della
## sala. Un thread crea mesh di continuo (RenderingServer.mesh_create: il RID si alloca sul thread che chiama); il thread
## principale, a ogni fotogramma, libera quelle già fatte e cerca una mesh fissa (come i comandi in coda che esegue).
## Nel renderer finto dell'headless le tabelle non sono protette (RID_Owner<DummyMesh>); con Vulkan (RD) sì
## (RID_Owner<Mesh, true>). Uso: godot [--headless] --script res://tests/sonde/corsa_rid.gd -- [secondi]
## Come strumento a mano: in un progetto vuoto parte in pochi secondi anche con Vulkan (docs/tecnico/crash_renderer_finto.md).
var _fine := false
var _fatte := 0
var _liberate := 0
var _da_liberare: Array[RID] = []
var _m := Mutex.new()
var _fissa: RID
var _t: Thread
var _t0 := 0
var _secondi := 20.0
var _giri := 0


func _crea() -> void:
	while not _fine:
		_m.lock()
		var vive := _da_liberare.size()
		_m.unlock()
		if vive > 20000:   # sotto il limite delle tabelle di RD
			OS.delay_usec(200)
			continue
		var nuove: Array[RID] = []
		for k in 200:
			nuove.append(RenderingServer.mesh_create())
		_fatte += 200
		_m.lock()
		_da_liberare.append_array(nuove)
		_m.unlock()


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_secondi = float(a[0])
	_fissa = RenderingServer.mesh_create()
	_t = Thread.new()
	_t.start(_crea)
	_t0 = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	var f0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - f0 < 5000:
		_m.lock()
		var via := _da_liberare.slice(0, 500)
		_da_liberare = _da_liberare.slice(500)
		_m.unlock()
		for r in via:
			RenderingServer.free_rid(r)
		_liberate += via.size()
		for k in 50:
			RenderingServer.mesh_get_surface_count(_fissa)
		_giri += 50
	if Time.get_ticks_msec() - _t0 < _secondi * 1000.0:
		return false
	_fine = true
	_t.wait_to_finish()
	for r in _da_liberare:
		RenderingServer.free_rid(r)
	print("CORSA_RID: nessun crollo in %.0f s (%d mesh create sul thread, %d liberate, %d ricerche)" % [_secondi, _fatte, _liberate, _giri])
	return true
