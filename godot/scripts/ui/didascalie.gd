class_name Didascalie
extends CanvasLayer
## Quello che si sente, scritto: «canto, dietro». Per chi gioca senza audio o non lo sente. Due righe al massimo, in basso;
## una freccia a pastello dice da che parte. Spente di serie; «pericoli» scrive solo quello che ti salva la vita, «tutte»
## anche il mondo. Ascolta Audio.suono_partito. Le parole stanno in [constant SUONI], le traduzioni in lingue/testi.csv.

## Ogni suono: cosa si legge, e se è un pericolo.
const SUONI := {
	# lei
	&"lei_canto_prima_vicino": ["un canto", true], &"lei_tunnel_canto": ["un canto", true],
	&"lei_ninna_a": ["ninna nanna", true], &"lei_ninna_b": ["ninna nanna", true], &"lei_ninna_c": ["ninna nanna", true],
	&"lei_urlo": ["urlo", true], &"lei_esplosione": ["qualcosa esce dall'acqua", true], &"lei_sbuca": ["qualcosa sbuca", true],
	&"lei_scivola_sotto": ["scivola sott'acqua", true], &"lei_insegue_sale": ["ti insegue", true],
	&"lei_insegue_grata": ["unghie sulla grata", true], &"lei_insegue_presa": ["ti ha preso", true],
	&"lei_insegue_respinta": ["si ritira", true], &"lei_tunnel_verso": ["un verso", true], &"lei_manata": ["una manata", true],
	&"lei_mano_vinile": ["una mano sulla plastica", true], &"lei_tre_note": ["tre note", true], &"lei_nota_cala": ["una nota che cala", true],
	&"vinile_unghie": ["unghie sulla plastica", true], &"vinile_stride": ["plastica che stride", true],
	&"onda_gonfia": ["l'acqua si gonfia", true], &"chiusa_colpi": ["colpi contro la paratia", true],
	&"inseguimento_colpo": ["un colpo forte", true], &"jilly_richiamo": ["un richiamo", true],
	&"lei_cucu": ["cucù", true], &"lei_fa_la_pompa": ["una pompa, quasi", true], &"lei_nocca": ["una nocca che bussa", true],
	&"lei_tasta": ["dita che tastano", true], &"lei_sospiro": ["un sospiro", true], &"lei_visita": ["qualcuno canta, vicino", true],
	&"lei_visita_breve": ["qualcuno canta, vicino", true],
	&"lei_ninna_lontana": ["ninna nanna, lontano", true], &"lei_ninna_vicina": ["ninna nanna, vicino", true],
	&"lei_ninna_orecchio": ["ninna nanna, all'orecchio", true], &"lei_firma": ["canta, sta arrivando", true], &"lei_firma_lontano": ["un canto, lontano", true],
	&"lei_firma_vicino": ["un canto, vicino", true], &"lei_firma_orecchio": ["un fiato, all'orecchio", true],
	&"lei_applauso_due": ["due mani che applaudono", true], &"lei_applauso_molti": ["tante mani che applaudono", true],
	&"lei_conta": ["qualcuno conta", true], &"lei_pollice_vetro": ["un dito sul vetro bagnato", true], &"lei_tela_tende": ["una stoffa bagnata che si tende", true],
	&"lei_ombra_strappa": ["una mano che strappa via", true], &"lei_conta_ultima": ["ha finito di contare", true], &"ninna_nanna_lontana": ["ninna nanna, lontano", true],
	&"ricordo_risata": ["un bambino ride, alle tue spalle", false], &"ricordo_festa_loop": ["una festa, sotto l'acqua", false], &"bimbo_fiato_corto": ["il fiato corto di un bambino", false],
	&"lei_contenta": ["un verso contento", true], &"lei_delusa": ["un verso deluso", true], &"lei_mm": ["un mugolio", true],
	&"lei_risata_due": ["una risatina bassa", true], &"lei_imita_pompa": ["una pompa, quasi", true], &"lei_sale_scarico": ["qualcosa sale nello scarico", true], &"conta_scafo": ["un colpo sullo scafo: sta contando", true],
	&"lei_conta_a": ["qualcuno conta", true],
	&"lei_conta_b": ["qualcuno conta", true], &"lei_conta_c": ["qualcuno conta", true], &"lei_conta_d": ["qualcuno conta", true], &"lei_conta_e": ["qualcuno conta", true],
	&"lei_conta_f": ["qualcuno conta", true], &"lei_conta_g": ["qualcuno conta", true], &"lei_conta_h": ["qualcuno conta", true], &"lei_conta_i": ["qualcuno conta", true],
	&"lei_conta_l": ["ha finito di contare", true], &"lei_conta_l_giusta": ["ha finito di contare", true],
	&"lei_finisce_la_sigla": ["qualcuno finisce la sigla", true], &"lei_settima_giusta": ["una nota sola", true],
	&"lei_settima_sbagliata": ["una nota sola", true], &"lei_dita_vetro": ["dita sul vetro", true],
	&"lei_tasta_metallo": ["dita sul metallo", true], &"lei_unghie": ["unghie", true], &"lei_mano": ["una mano che si appoggia", true],
	&"lei_manata_acqua": ["una manata sull'acqua", true], &"lei_portello_sei": ["canta, dietro il portello", true],
	&"lei_tentacolo": ["un tentacolo", true], &"lei_striscia": ["qualcosa striscia", true],
	&"lei_tubo_corre_loop": ["qualcosa corre nel tubo", true], &"lei_palpebra": ["una palpebra umida", true],
	&"lei_vinile": ["plastica che scricchiola", true], &"lei_pelle_strappa": ["plastica che si strappa", true],
	&"lei_strappo": ["uno strappo", true], &"lei_gomma_stride": ["gomma che stride", true],
	&"lei_gomma_scoppia": ["gomma che scoppia", true], &"lei_stride_aria": ["aria che stride", true],
	&"lei_canto_prima_lontano": ["un canto, lontano", true], &"lei_insegue_sb1": ["ti insegue", true],
	# i bambini, lo squalo, le medusine
	&"bimbo_nocche": ["tre colpetti: vieni", false], &"bimbo_pastello": ["un pastello che gratta", false],
	&"bimbo_risatina": ["una risatina", false], &"bimbo_canticchia": ["un bambino a bocca chiusa", false],
	&"bimbi_coro_sei": ["sei bambini a bocca chiusa", false], &"sonaglio": ["un sonaglio", false],
	&"morso": ["un morso", true], &"stinger_bambini": ["risatine", true], &"passo_bambino_muta": ["passetti di plastica", true],
	&"passo_agnellino": ["zoccoletti", true], &"zampette_condotto": ["zampette nel condotto", true],
	&"squalo_annusa": ["qualcosa annusa", true], &"squalo_denti": ["denti", true], &"squalo_minaccia": ["un ringhio basso", true],
	&"squalo_ringhio": ["un ringhio", true], &"squalo_passo": ["passi pesanti", true], &"squalo_sbuffo": ["uno sbuffo", true],
	&"squalo_soffio": ["qualcosa soffia", true], &"squalo_spinta": ["uno spintone", true], &"risatina": ["risatine", true],
	&"medusa_risveglio": ["la medusa si sveglia", true], &"gomma_striscia": ["gomma che striscia", true],
	&"gomma_tocca": ["gomma che si appoggia", true], &"plastica_piega_lontano": ["plastica che si piega", true],
	&"tonfo_acqua_lontano": ["un tonfo nell'acqua", true],
	# il mondo
	&"tuono_lontano": ["tuono lontano", false], &"tuono_vicino": ["tuono", false], &"nave_gemito": ["la nave geme", false],
	&"nave_colpo_lontano": ["un colpo nello scafo", false], &"nave_scricchiolio": ["scricchiolii", false],
	&"corrente_salta": ["salta la corrente", false], &"neon_scintilla": ["scintille", false], &"faro_acceso": ["si accende un faro", false],
	&"sirena_lontana": ["una sirena lontana", false], &"pompa_avvio": ["parte una pompa", false],
	&"porta_chiusa": ["una porta si chiude", false], &"porta_ponte_apre": ["una porta si apre", false],
	&"portello_apre": ["un portello si apre", false], &"portone_torre_apre": ["il portone si apre", false],
	&"cancello_ruota": ["il cancello si muove", false], &"saracinesca_fine": ["la saracinesca si ferma", false],
	&"chiusa_schianto": ["uno schianto di ferro", false], &"maniglione_bloccato": ["è bloccato", false],
	&"turbina_bloccata": ["la turbina si inceppa", false], &"cassaforte_apre": ["la cassaforte si apre", false],
	&"lucchetto_scatto": ["il lucchetto scatta", false], &"piscina_vuota": ["la piscina è vuota", false],
	&"vasca_svuotata": ["la vasca è vuota", false], &"giusto": ["tre note allegre", false],
	&"applauso_mani": ["applausi", false], &"sigla_rovinata": ["una sigla rovinata", false], &"sigla_pulita": ["una sigla allegra", false],
	&"ninna_nanna": ["qualcuno canta, a bocca chiusa", false], &"pastello_rotola": ["un pastello che rotola", false],
	&"zaino_vuoto": ["il serbatoio è vuoto", false], &"zaino_pieno": ["il serbatoio è pieno", false],
}
const DOVE := ["davanti", "davanti a destra", "a destra", "dietro a destra", "dietro", "dietro a sinistra", "a sinistra", "davanti a sinistra"]
const RESTA := 2.6
const RIGHE := 2
## Lo stesso suono dalla stessa parte non si riscrive: allunga la riga che c'è.
const PAUSA_USCITA := 0.3

var _col: VBoxContainer
var _vive: Array[Riga] = []


func _ready() -> void:
	name = "Didascalie"
	layer = 61
	_col = VBoxContainer.new()
	_col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_col.offset_bottom = -64
	_col.offset_top = -64
	_col.alignment = BoxContainer.ALIGNMENT_END
	_col.add_theme_constant_override("separation", 6)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	Audio.suono_partito.connect(_su_suono)
	Preferenze.segui(self, func():
		if int(Preferenze.valore(&"didascalie")) == 0:
			_via())


func _process(delta: float) -> void:
	if _vive.is_empty():
		return
	if not is_instance_valid(GameState.player):
		_via()
		return
	for r: Riga in _vive.duplicate():
		r.resta -= delta
		r.modulate.a = clampf(r.resta / PAUSA_USCITA, 0.0, 1.0)
		if r.resta <= 0.0:
			_vive.erase(r)
			r.queue_free()


## Le righe a schermo adesso, dalla più vecchia (per i test).
func scritte() -> PackedStringArray:
	var p := PackedStringArray()
	for r in _vive:
		p.append(r.testo)
	return p


func _su_suono(nome: StringName, dove: Variant) -> void:
	var modo := int(Preferenze.valore(&"didascalie"))
	if modo == 0 or not SUONI.has(nome):
		return
	var pericolo: bool = SUONI[nome][1]
	var g := GameState.player
	if (modo == 1 and not pericolo) or not is_instance_valid(g) or not g.is_inside_tree():
		return
	var parte := -1
	if dove is Node3D or dove is Vector3:
		var p: Vector3 = (dove as Node3D).global_position if dove is Node3D else dove
		# (quello che da qui non si sente non si scrive)
		var portata := float(Audio.taratura(nome)[3])
		if portata > 0.0 and p.distance_to(g.global_position) > portata * 0.8:
			return
		parte = parte_di(g, p)
	mostra(String(SUONI[nome][0]), parte, pericolo)


## Da che parte: 0 davanti, poi in senso orario di 45 gradi in 45. -1 se è addosso.
static func parte_di(g: Player, p: Vector3) -> int:
	var cam := g.get_viewport().get_camera_3d()
	var base := cam.global_basis if cam else g.global_basis
	var v := p - (cam.global_position if cam else g.global_position)
	v.y = 0.0
	if v.length() < 0.6:
		return -1
	var avanti := -base.z
	avanti.y = 0.0
	return posmod(roundi(avanti.normalized().signed_angle_to(v.normalized(), Vector3.DOWN) / (PI / 4.0)), 8)


func mostra(cosa: String, parte := -1, pericolo := false) -> void:
	var testo := Lingua.t(cosa)
	if parte >= 0:
		testo += ", " + Lingua.t(DOVE[parte])
	var resta := RESTA * (1.6 if Preferenze.valore(&"avvisi_lunghi") else 1.0)
	for r in _vive:
		if r.cosa == cosa:
			r.resta = resta
			r.imposta(testo, parte)
			return
	if _vive.size() >= RIGHE:
		# un rumore del mondo non caccia mai un pericolo
		var via: Riga = null
		for r in _vive:
			if not r.pericolo or pericolo and via == null:
				via = r
				if not r.pericolo:
					break
		if via == null:
			return
		_vive.erase(via)
		via.queue_free()
	var n := Riga.new()
	n.cosa = cosa
	n.pericolo = pericolo
	n.resta = resta
	_col.add_child(n)
	n.imposta(testo, parte)
	_vive.append(n)


func _via() -> void:
	for r in _vive:
		r.queue_free()
	_vive.clear()


class Riga:
	extends PanelContainer
	var cosa := ""
	var testo := ""
	var pericolo := false
	var resta := 0.0
	var _l: Label
	var _f: Freccia

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var s := StyleBoxFlat.new()
		s.bg_color = Color(TreMani.NOTTE, 0.55)
		s.set_corner_radius_all(3)
		s.content_margin_left = 14
		s.content_margin_right = 14
		s.content_margin_top = 2
		s.content_margin_bottom = 4
		add_theme_stylebox_override("panel", s)
		var h := HBoxContainer.new()
		add_child(h)
		_f = Freccia.new()
		h.add_child(_f)
		_l = Label.new()
		_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_l.add_theme_color_override("font_color", TreMani.CREMA)
		h.add_child(_l)

	func imposta(t: String, parte: int) -> void:
		testo = t
		_l.text = t
		_l.add_theme_font_size_override("font_size", TreMani.misura(24))
		_f.visible = parte >= 0
		_f.parte = parte
		_f.queue_redraw()


## La freccia: la fanno i bambini, a pastello turchese. In su vuol dire davanti.
class Freccia:
	extends Control
	var parte := 0

	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var x := Transform2D(parte * PI / 4.0, size * 0.5)
		for passata in 2:
			var j := Vector2(0.8, -0.6) * passata
			var c := Color(TreMani.TURCHESE.lightened(0.25), 1.0 if passata == 0 else 0.55)
			draw_polyline(x * PackedVector2Array([Vector2(0.4, 11) + j, Vector2(-0.6, 2) + j, Vector2(0, -10) - j]), c, 3.4 - passata, true)
			draw_polyline(x * PackedVector2Array([Vector2(-7, -3) + j, Vector2(0, -11) - j, Vector2(7.4, -2.4) + j]), c, 3.4 - passata, true)
