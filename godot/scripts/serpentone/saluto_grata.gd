class_name SalutoGrata
extends Node
## Dopo la grata (torre_inseguimento.md, intervento 3): lei arriva dal pozzetto e la colpisce una volta sola. Poi infila le
## braccia fra le sbarre e abbraccia l'aria. Le ritira, bussa due volte sul tubo, unisce le mani, e col dito indica in
## alto, la cima dello scivolo: ancora? Aspetta. Poi va sotto, piano.
## Prende il posto dei tre colpi di prima ([member SalaInseguimento.finale_abbraccio]).

signal finito

## I tempi (s): la salita, il colpo, l'abbraccio, il ritiro, i due colpetti, le mani giunte, il dito, giu'.
const T_COLPO := 1.05
const T_ABBRACCIA := 1.75
const T_RITIRA := 4.0
const T_BUSSA := [4.85, 5.20]
const T_GIUNTE := 5.6
const T_INDICA := 6.6
const T_GIU := 9.4
const T_FINE := 11.2

var serp: Serpentone
var attivo := false
var t := 0.0
var _casa := Transform3D.IDENTITY
var _sbarre := Vector3.ZERO      ## un punto sul piano della grata, davanti a lei
var _verso := Vector3.LEFT       ## da lei verso di te, attraverso le sbarre
var _tubo := Vector3.ZERO
var _colpi := 0
var _giu_da := T_GIU


## [param casa]: dove sta (l'origine del modello, girata con Z verso la grata); [param sbarre]: il punto della grata
## fra le sue mani; [param tubo]: dove bussa.
func avvia(casa: Transform3D, sbarre: Vector3, tubo: Vector3) -> void:
	_casa = casa
	_sbarre = sbarre
	_tubo = tubo
	_verso = Vector3(casa.basis.z.x, 0, casa.basis.z.z).normalized()
	t = 0.0
	_colpi = 0
	_giu_da = T_GIU
	attivo = true
	var st := serp.strozza
	st.modo = StrozzaTubo.Modo.APERTE
	st.stringe = 0.0
	st.chiama = 0.0
	st.protesa = 0.4
	st.apertura = 0.6
	serp.lei.visible = true
	serp.lei.add_to_group(&"lei_in_scena")
	serp.viso.visible = Serpentone.LAMPADA_VISO
	serp.sente(&"tenera", 0.4)
	serp.alone.visible = true
	Audio.suona(&"tuffo", casa.origin + Vector3.UP * 2.5, 0.0, 0.7)
	aggiorna(0.0)


## Se ne va subito (SB1 comincia: lei non può stare in due posti).
func via_subito() -> void:
	if attivo and t < _giu_da:
		_giu_da = t


func _process(delta: float) -> void:
	if attivo:
		aggiorna(delta)


static func _fra(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func aggiorna(delta: float) -> void:
	t += delta
	var st := serp.strozza
	st.tempo += delta
	var giu := smoothstep(_giu_da, _giu_da + (T_FINE - T_GIU), t)
	var su := _fra(0.0, 0.95, t)
	var colpo := _fra(T_COLPO - 0.25, T_COLPO, t) * (1.0 - _fra(T_COLPO + 0.05, T_COLPO + 0.5, t))
	var posto := _casa
	posto.origin.y += -4.6 * (1.0 - su) - 4.8 * giu * giu
	posto.origin += _verso * 0.16 * colpo
	st.posto = posto
	var lat := posto.basis.x
	# le mani, tappa per tappa: [polso, dita, dorso, piega] per la sinistra (0, lat +) e la destra (1, lat -)
	for g in 2:
		var l := 1.0 if g == 0 else -1.0
		var h := _sbarre + Vector3.UP * 0.12
		# 1. i palmi contro le sbarre
		var p := h + lat * l * 0.34 - _verso * 0.06 + Vector3.UP * 0.25
		var d := (Vector3.UP + lat * l * 0.15).normalized()
		var o := -_verso
		var piega := 0.05
		# 2. le braccia fra le sbarre, che si chiudono sull'aria
		var k := _fra(T_ABBRACCIA, T_ABBRACCIA + 0.55, t) * (1.0 - _fra(T_RITIRA, T_RITIRA + 0.6, t))
		var chiude := _fra(T_ABBRACCIA + 0.5, T_ABBRACCIA + 1.5, t)
		var p2 := h + lat * l * lerpf(0.36, 0.15, chiude) + _verso * lerpf(0.46, 0.40, chiude)
		var d2 := (_verso * lerpf(1.0, 0.25, chiude) - lat * l * lerpf(-0.15, 1.0, chiude)).normalized()
		p = p.lerp(p2, k)
		d = d.lerp(d2, k).normalized()
		o = o.lerp((_verso * chiude + lat * l * (1.0 - chiude * 0.6)).normalized(), k).normalized()
		piega = lerpf(piega, 0.28 * chiude, k)
		# 3. la destra bussa due volte sul tubo, con le nocche
		if g == 1:
			var b := _fra(T_BUSSA[0] - 0.45, T_BUSSA[0] - 0.15, t) * (1.0 - _fra(T_GIUNTE - 0.1, T_GIUNTE + 0.3, t))
			var tocca := 0.0
			for tb: float in T_BUSSA:
				tocca = maxf(tocca, exp(-pow((t - tb) / 0.055, 2.0)))
			p = p.lerp(_tubo + (posto.origin - _tubo).slide(Vector3.UP).normalized() * lerpf(0.34, 0.20, tocca), b)
			piega = lerpf(piega, 1.1, b)
		# 4. le mani giunte sotto il mento, e la destra che indica in alto
		var viso := posto * Vector3(0.05 * l, 3.34, 0.62)
		var j := _fra(T_GIUNTE, T_GIUNTE + 0.45, t)
		p = p.lerp(viso, j)
		d = d.lerp((Vector3.UP * 0.9 + _verso * 0.25 - lat * l * 0.10).normalized(), j).normalized()
		o = o.lerp(lat * l, j).normalized()
		piega = lerpf(piega, 0.12, j)
		if g == 1:
			var q := _fra(T_INDICA, T_INDICA + 0.5, t) * (1.0 - _fra(_giu_da - 0.3, _giu_da + 0.2, t))
			p = p.lerp(posto * Vector3(-0.42, 3.95 + 0.03 * sin(t * 6.0), 0.55), q)
			d = d.lerp(Vector3.UP, q).normalized()
			o = o.lerp(-_verso, q).normalized()
			st.indica = q
		st.guida_polso[g] = p
		st.guida_dir[g] = d
		st.guida_dorso[g] = o
		st.guida_dita[g] = piega
	st.guida = _fra(0.35, 0.9, t)
	st.testa_su = 0.42 * _fra(T_INDICA + 0.1, T_INDICA + 0.6, t) * (1.0 - _fra(T_INDICA + 1.2, T_INDICA + 1.7, t))
	var cam := get_viewport().get_camera_3d()
	if cam:
		st.bersaglio = cam.global_position + Vector3.UP * 6.0 * smoothstep(0.1, 0.4, st.testa_su)
	serp.lei.global_position = posto.origin
	serp.viso.global_position = posto * Vector3(0.0, 3.2, 1.0)
	serp.viso.light_energy = 0.9 * su * (1.0 - giu)
	serp.alone.global_position = posto * Vector3(0.0, 2.9, -0.7)
	serp.alone.light_energy = 3.4 * su * (1.0 - giu)
	if _colpi == 0 and t >= T_COLPO:
		_colpi = 1
		Audio.suona(&"cancello_fine", _sbarre, 2.0, 0.85)
	for i in 2:
		if _colpi == 1 + i and t >= float(T_BUSSA[i]) and t < _giu_da:
			_colpi = 2 + i
			Audio.suona(&"nave_colpo_lontano", _tubo, -6.0, 2.6)
	if giu >= 1.0:
		attivo = false
		st.guida = 0.0
		st.indica = 0.0
		st.testa_su = 0.0
		serp.lei.remove_from_group(&"lei_in_scena")
		serp._lei_via()
		finito.emit()
