class_name CeLHai
extends Node
## «Ce l'hai» (jilly-mente, 5): la prima volta in assoluto che ti tocca, dalle rapide in poi, non uccide. 4,2 s: la mano si
## chiude sullo stivale e il mondo tace; due colpetti; un dito trova il segno sul polso e lo segue puntino per puntino; tre
## note in su. Lascia, e la luce scappa nell'acqua. Adesso tocca a te. La chiama AcquaDiLei al posto della presa.
## Indietro: CeLHai.acceso = false.

const DURATA := 4.2
static var acceso: Variant = null
const _RICORDI := preload("res://scripts/game/stato_lei.gd")

signal finito

var _presa: MorteLei
var _strato: CanvasLayer
var _t := 0.0
var _acqua: AcquaDiLei
var _dura := DURATA


static func puo(a: AcquaDiLei) -> bool:
	var si: bool = bool(acceso) if acceso != null else not Game.is_automated()
	return si and a.modo == AcquaDiLei.Modo.INTERA and not _RICORDI.risposte.has(&"ce_l_hai") and _RICORDI.prese.is_empty()


static func comincia(a: AcquaDiLei) -> CeLHai:
	var g := RegiaCamera.giocatore()
	if g == null or AcquaDiLei._lei == null:
		return null
	_RICORDI.risposto(&"ce_l_hai")
	var c := CeLHai.new()
	c.name = "CeLHai"
	c._acqua = a
	a.add_child(c)
	c._strato = CanvasLayer.new()
	c.add_child(c._strato)
	c._presa = MorteLei.new()
	c._presa.tocco = true
	c._strato.add_child(c._presa)
	g.input_enabled = false
	c._presa.comincia(AcquaDiLei._lei, g.camera.global_transform, &"polso", a.pelo_a(a._punto))
	return c


## Alle spalle, nell'atto I (BambolaAlleSpalle): due mani bagnate sugli spallacci, la tempia contro la tua, una nota. E via.
static func alle_spalle(padre: Node, lei: MedusaAffacciata) -> CeLHai:
	var g := RegiaCamera.giocatore()
	if g == null:
		return null
	_RICORDI.risposto(&"ce_l_hai")
	var c := CeLHai.new()
	c.name = "CeLHai"
	c._dura = MorteLei.PRESE[&"abbraccio"][0]
	padre.add_child(c)
	c._strato = CanvasLayer.new()
	c.add_child(c._strato)
	c._presa = MorteLei.new()
	c._presa.tocco = true
	c._strato.add_child(c._presa)
	g.input_enabled = false
	lei.visible = true
	c._presa.comincia(lei, g.camera.global_transform, &"abbraccio")
	return c


func _process(delta: float) -> void:
	_t += delta
	var g := RegiaCamera.giocatore()
	if g == null or GameState.is_dying:
		queue_free()
		return
	if _t < _dura:
		RegiaCamera.scena(&"ce_l_hai", _presa.passo(_t))
		return
	RegiaCamera.lascia(&"ce_l_hai", 0.5)
	g.input_enabled = true
	if g.water_pack and g.water_pack.view_model:
		var z := g.water_pack.view_model
		z.visible = true
		z.position.y = float(z.get_meta(&"y", z.position.y))
	finito.emit()
	queue_free()
