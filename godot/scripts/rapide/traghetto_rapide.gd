class_name TraghettoRapide
extends Node3D
## Il traghetto: da R5 al bivio ci sono otto metri d'acqua senza fondo. Il gommone è di là. Lei lo spinge fino a te con due dita,
## tiene la mano aperta sul bordo, aspetta. Sali perché altro non c'è: sotto la gomma si accende l'ombra della sua mano. Qui non
## prende mai. Se la spruzzi, tre secondi di buio e riprende. Chi salta di là da solo vede arrivare un gommone vuoto.

signal arrivato

enum Fase { FERMO, AVVISO, SPINGE, OFFRE, VIAGGIO, FINITO }

var zona: RapideGioco
var gommone: GommoneRapide
var fase := Fase.FERMO
var _t := 0.0
var _di_la := Vector3.ZERO
var _di_qua := Vector3.ZERO
var _k := 1.0             # 1 di là (al bivio), 0 di qua (R5)
var _buio := 0.0
var _giro := 0.0


func prepara(z: RapideGioco) -> void:
	zona = z
	var a := PiantaRapide.scoglio("R5")
	var b := PiantaRapide.scoglio("F0")
	var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var y := float(PiantaRapide.dati()["laguna"]["b"]) - GommoneRapide.PESCA
	_di_qua = Vector3(a.x, y, a.z) + d * 2.5
	_di_la = Vector3(b.x, y, b.z) - d * 3.02
	gommone = GommoneRapide.new()
	gommone.name = "GommoneTraghetto"
	add_child(gommone)
	gommone.costruisci(z.guscio, Color(0.95, 0.42, 0.10))
	_metti()


func _metti() -> void:
	var y := 0.018 * sin(_giro * 1.3) if _k > 0.01 and _k < 0.99 else 0.0
	gommone.transform = Transform3D(Basis(Vector3.UP, 0.35 + 0.22 * _k + 0.03 * sin(_giro)), _di_qua.lerp(_di_la, _k) + Vector3.UP * y)


## Subito a bordo di là (ripartenze dal bivio in poi).
func finito() -> void:
	_k = 1.0
	fase = Fase.FINITO
	_metti()


func spruzzata() -> void:
	if fase == Fase.SPINGE or fase == Fase.VIAGGIO or fase == Fase.OFFRE:
		_buio = 3.0


func _physics_process(delta: float) -> void:
	if zona == null or zona.sole == null or fase == Fase.FINITO:
		return
	_giro += delta
	var p := zona.piedi()
	if _buio > 0.0:
		_buio -= delta
		_scena(0.0)
		return
	_t += delta
	var a_bordo := GameState.player != null and gommone.a_bordo(GameState.player.global_position)
	match fase:
		Fase.FERMO:
			if zona.progresso >= 3 and Vector2(p.x - _di_qua.x, p.z - _di_qua.z).length() < 4.2 and _t > 1.0 and zona.libera_scena():
				_vai(Fase.AVVISO)
				Audio.silenzio(3.0)
		Fase.AVVISO:
			_scena(clampf(_t / 2.0, 0.0, 1.0))
			if _t > 3.5:
				_vai(Fase.SPINGE)
				Audio.suona(&"gonfiabile_colpito", gommone, -8.0, 0.8)
		Fase.SPINGE:
			_k = 1.0 - smoothstep(0.0, 1.0, _t / 5.0)
			_scena(1.0)
			if _t >= 5.0:
				_vai(Fase.OFFRE)
				Audio.suona(&"gonfiabile_colpito", gommone, -3.0, 0.6)
		Fase.OFFRE:
			_scena(1.0)
			if a_bordo and _t > 0.4 and GameState.player.is_on_floor():
				_vai(Fase.VIAGGIO)
			elif _t > 40.0:
				# due colpetti sul tubolare
				_t = 28.0
				Audio.suona(&"gonfiabile_colpito", gommone, -4.0, 1.2)
				get_tree().create_timer(0.35, false).timeout.connect(func() -> void: Audio.suona(&"gonfiabile_colpito", gommone, -4.0, 1.25))
			elif p.x > 29.5:
				_vai(Fase.VIAGGIO)
		Fase.VIAGGIO:
			_k = smoothstep(0.0, 1.0, _t / 8.0)
			_scena(1.0 - smoothstep(7.6, 8.4, _t))
			if _t >= 8.5:
				_vai(Fase.FINITO)
				zona.chiudi_scena()
				Audio.suona(&"gonfiabile_colpito", gommone, -3.0, 0.6)
				gommone.mano_sotto = 0.0
				gommone.dito = Vector3.ZERO
				arrivato.emit()
	_metti()


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0


## Lei nella posa di adesso; [param luce] quanta.
func _scena(luce: float) -> void:
	var o := zona.global_position
	var pelo := float(PiantaRapide.dati()["laguna"]["b"])
	var d := (_di_la - _di_qua).normalized()
	var c := gommone.position
	var dietro := c + d * (GommoneRapide.RAGGIO + 0.5)
	if fase == Fase.VIAGGIO:
		dietro = c.lerp(dietro, maxf(1.0 - _t / 1.2, 0.0))
	zona.luce_di_scena(Vector3(dietro.x, pelo - 0.55, dietro.z), maxf(luce, 0.001), 1.0 if fase == Fase.AVVISO and _t > 2.0 else 0.0)
	var in_vista := luce > 0.5 and (fase == Fase.SPINGE or fase == Fase.OFFRE and _t < 6.0 or fase == Fase.VIAGGIO and _t < 0.8)
	zona.lei.mostra(in_vista)
	if in_vista:
		# (di lato, sul tubolare: da R5 si deve vedere)
		var lato := d.cross(Vector3.UP)
		var su_tubo := (d * 0.55 - lato * 0.83).normalized()
		var bordo := c + su_tubo * 1.13 + Vector3.UP * 0.92
		d = su_tubo
		if fase == Fase.SPINGE:
			var esce := smoothstep(0.0, 0.5, _t)
			zona.lei.mano(o + bordo.lerp(bordo + d * 0.3 + Vector3.DOWN * 1.1, 1.0 - esce), (-d + Vector3.DOWN * 0.35), Vector3.DOWN, -d, o.y + pelo, 0.12)
			zona.lei.braccia.chiuse[&"R"] = [0.05, 0.05, 0.75, 0.8]
		else:
			# il palmo in su, sul bordo: sali
			var giu := smoothstep(4.6, 5.8, _t) if fase == Fase.OFFRE else 1.0
			var gira := smoothstep(0.2, 1.0, _t) if fase == Fase.OFFRE else 1.0
			zona.lei.mano(o + bordo + Vector3.UP * 0.06 * gira + Vector3.DOWN * 1.2 * giu + d * 0.35 * giu, -d, Vector3.DOWN.slerp(Vector3(0.02, 1, 0.02).normalized(), gira), -d, o.y + pelo, 0.22)
		zona.lei.illumina(o + bordo, d.cross(Vector3.UP) * 0.7 - d * 0.3, 1.4 * luce)
	# da sotto: l'ombra della mano, poi un dito che cerca il tallone
	var sotto := smoothstep(0.6, 1.8, _t) * (1.0 - smoothstep(7.2, 8.2, _t)) if fase == Fase.VIAGGIO else 0.0
	gommone.mano_sotto = sotto
	if fase == Fase.VIAGGIO and GameState.player:
		var q := gommone.to_local(GameState.player.global_position)
		var via := Vector2(-0.55, 0.5).lerp(Vector2(q.x, q.z + 0.08), smoothstep(3.0, 5.4, _t))
		gommone.dito = Vector3(via.x, via.y, smoothstep(2.6, 3.2, _t) * (1.0 - smoothstep(6.6, 7.2, _t)))
