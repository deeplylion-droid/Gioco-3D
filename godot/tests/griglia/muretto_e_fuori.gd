extends "res://tests/squadre/show-vasca/test_show_vasca.gd"
## Chi cammina sul filo del muretto cade in vasca: poi ne esce davvero? Col giocatore vero, a est e a ovest, lei in vasca e lei chiusa.


func _run() -> void:
	for q: Array in [["est", 8.88, 14.6], ["ovest", -8.88, 6.0]]:
		for chiusa: bool in [true, false]:
			await _nuova(&"bordo")
			if chiusa:
				v.rete.pos = ReteShow.NODI["B"]
				v.rete._cambia(ReteShow.Fase.CHIUSA)
			p.teleport(v.to_global(Vector3(q[1], 0.05, q[2])), 0.0)
			Input.action_press(&"move_forward")
			var t := 0.0
			while t < 8.0 and not p.nuoto.attivo():
				var d := Vector3(q[1], 0, -12.0) - qui()
				p.set_look(atan2(-d.x, -d.z), 0.0)
				await get_tree().physics_frame
				t += 1.0 / 60.0
			Input.action_release(&"move_forward")
			var caduto := p.nuoto.attivo()
			prova("%s, lei %s: cade in vasca (%s)" % [q[0], "chiusa" if chiusa else "in vasca", qui().snappedf(0.01)], caduto)
			var meta := v.to_local(v._scaletta_bordo.global_position)
			var fuori := false
			t = 0.0
			Input.action_press(&"move_forward")
			while t < 15.0 and not GameState.is_dying and not fuori:
				var d := meta - qui()
				d.y = 0.0
				if d.length() > 0.3:
					p.set_look(atan2(-d.x, -d.z), 0.0)
				await get_tree().physics_frame
				t += 1.0 / 60.0
				fuori = t > 0.5 and p.is_on_floor() and not p.nuoto.attivo()
			Input.action_release(&"move_forward")
			print("  scaletta del bordo in %s, visibile %s" % [meta.snappedf(0.01), v._scaletta_bordo.visible])
			if chiusa:
				prova("%s: esce dalla scaletta in %.1f s (%s)" % [q[0], t, qui().snappedf(0.01)], fuori)
			else:
				print("  %s, con lei in vasca: %s dopo %.1f s (%s)" % [q[0], "esce" if fuori else ("presa" if GameState.is_dying else "resta in acqua"), t, qui().snappedf(0.01)])
			if GameState.is_dying:
				_basta_morte()
	print("RISULTATO: %d ok, %d falliti" % [ok, no])
	get_tree().quit(1 if no else 0)
