class_name NastriPetto
extends MeshInstance3D
## I quattro nastri che coprono sempre il petto di lei, in ogni posa (DECISIONI 38): sono i suoi, cotti da tools/nastri_petto_cuoci.gd,
## legati alle ossa del busto, con la pelle e il battito dei suoi tentacoli.
##   NastriPetto.su(lei)      # una volta sola, dopo che lei ha il modello; funziona con qualunque MedusaStatue

const MESH := "res://assets/models/medusa/scartati/nastri_petto.res"
## Spenti dalla 0.8.0: il petto lo copre il corpetto del modello (Medusa_Corpetto, squadra jilly-corpo), in ogni posa. Per
## riaverli: vero, e la mesh torna fuori da scartati/ (quella cartella non si esporta).
const ACCESI := false


static func su(lei: Node3D) -> NastriPetto:
	if not ACCESI:
		return null
	var gia := lei.find_child("NastriPetto", true, false) as NastriPetto
	if gia:
		return gia
	var busto := lei.find_child("Medusa", true, false) as MeshInstance3D
	var tent := lei.find_child("Medusa_Tentacoli", true, false) as MeshInstance3D
	if busto == null or tent == null or busto.skin == null:
		push_warning("NastriPetto: il modello di lei non ha busto o tentacoli")
		return null
	var n := NastriPetto.new()
	n.name = "NastriPetto"
	n.mesh = load(MESH)
	n.skin = busto.skin
	n.material_override = tent.get_active_material(0)
	n.cast_shadow = tent.cast_shadow
	n.extra_cull_margin = busto.extra_cull_margin
	Strati.metti(n, busto.layers)
	busto.get_parent().add_child(n)
	n.transform = busto.transform
	n.skeleton = n.get_path_to(busto.get_node(busto.skeleton))
	var c := CorpoLei.di(lei)
	if c:
		c._mesh.append(n)
		c._scritti.clear()       # (i valori del corpo vanno riscritti anche su di loro)
	return n
