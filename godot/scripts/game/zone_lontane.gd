class_name ZoneLontane
extends RefCounted
## Gli script delle zone che la sala apre dopo: torre, condotte, tunnel, Risalita, show, deposito. La sala non le nomina, e non le compila più
## prima di aprirsi: erano 50.000 righe su 85.000, metà dell'attesa. Le compila un thread solo ([CompilaScript]):
## - partita nuova: appena la sala è entrata, ancora dietro la schermata di caricamento, minuti prima che la prima di queste zone serva;
## - «Continua» e F9 dalla sala pompe in poi: prima di entrare. Lo stato salvato le rimette in piedi subito, sul thread principale: compilate lì
##   fermavano tutto, e se il compilatore era al lavoro si poteva restare fermi per sempre (docs/tecnico/thread/LEGGIMI.md, settima regola).
## Una morte le trova già tutte. Le prove che aprono la sala da sole non le compilano prima: ognuna compila quello che usa.

const FILE: Array[String] = [
	"res://scenes/risalita/fiume.tscn", "res://scenes/risalita/infermeria.tscn", "res://scenes/risalita/stanza_pozze.tscn",
	"res://scripts/risalita/deposito/deposito_premi.gd", "res://scripts/risalita/deposito/montacarichi.gd",
	"res://scripts/risalita/deposito/argano_montacarichi.gd", "res://scripts/risalita/deposito/conta_deposito.gd",
	"res://scenes/show_quinte/quinte_show.tscn", "res://scenes/show/vasca_show.tscn",
	"res://scenes/sala/torre/sala_torre.tscn", "res://scripts/game/sala_inseguimento.gd",
	"res://scenes/sala/sottomarino/sala_sottomarino.tscn", "res://scripts/environment/forme_tunnel.gd",
	"res://scripts/regia/colpo_bussa.gd",
]
## Gli innesti che queste zone montano.
const INNESTI: Array[StringName] = [&"fiume", &"infermeria", &"pozze", &"torre", &"condotte", &"tunnel"]


## Dal checkpoint della sala pompe in poi lo stato salvato può rimettere in piedi una di queste zone. Prima no.
const ORDINE_DA := 60


static func servono(salvato: Dictionary) -> bool:
	return int(salvato.get("order", -1)) >= ORDINE_DA


static func file() -> Array:
	var out: Array = FILE.duplicate()
	for zona in INNESTI:
		out.append_array(Innesti.risorse(zona))
	return out


## Comincia a compilarli, se non sono già in memoria.
static func prepara() -> void:
	Game.prepara_gli_script(file())


## Chi se ne va (al titolo, o muore nei primi secondi) non aspetta quelle che mancano.
static func lascia() -> void:
	Game.lascia_gli_script(file())


## Vero quando ci sono tutti. Se no li mette in lista: si richiede al fotogramma dopo.
static func pronte() -> bool:
	return Game.script_pronti(file())
