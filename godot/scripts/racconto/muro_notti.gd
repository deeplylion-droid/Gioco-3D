class_name MuroNotti
extends MeshInstance3D
## Il muro delle notti (racconto.md, 3): una tacca per ogni notte vera (NottiVere.quante), dal pavimento all'altezza di un bambino.
## Va appoggiato a un muro libero: origine in basso al centro, faccia verso +Z. L'ultima tacca è di stasera, arancione, all'altezza delle dita.

static func nuovo(largo := 15.0, alto := 1.3) -> MuroNotti:
	var m := MuroNotti.new()
	m.name = "MuroNotti"
	var n := NottiVere.quante()
	var gruppi := ceili(n / 5.0)
	# quanti gruppi in altezza perché ognuno sia largo una volta e mezza il suo alto, e ci stiano tutti (l'ultima colonna quasi piena)
	var righe := maxi(4, roundi(sqrt(gruppi * alto * 1.5 / largo)))
	var colonne := ceili((gruppi + 2) / float(righe))
	var q := QuadMesh.new()
	q.size = Vector2(largo, alto)
	q.center_offset = Vector3(0, alto * 0.5 + 0.04, 0.004)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = preload("res://scripts/racconto/muro_notti.gdshader")
	s.set_shader_parameter(&"notti", n)
	s.set_shader_parameter(&"griglia", Vector2(colonne, righe))
	s.set_shader_parameter(&"misura", Vector2(largo, alto))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return m
