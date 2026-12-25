class_name CordaLei
extends RefCounted
## La corda fra te e lei nei tubi (torre_inseguimento.md, intervento 2): la distanza è la vita. La partitura dice quella
## voluta, tu la sposti: il getto in faccia la allontana, gli sbagli la avvicinano. Lei recupera al massimo
## [constant SU] m/s, e lo si vede: non bara mai verso chi gioca bene.

const MOLLA := 0.8
const SU := 6.0        # m/s, quanto può avvicinarsi in fretta
const GIU := 3.0       # m/s, quanto si allontana da sola
const PRESA := 1.2     # m: sotto ti prende
const VIA := 90.0      # una distanza voluta così grande vuol dire: non c'è

const GETTO := 5.0
const AFFONDO := -4.5
const BIVIO := -7.0
const OSTACOLO := -4.0

var distanza := 60.0


func passo(delta: float, voluta: float) -> void:
	if voluta >= VIA:
		distanza = minf(distanza + 6.0 * delta, 99.0)
		return
	distanza += clampf((voluta - distanza) * MOLLA, -SU, GIU) * delta


func colpo(metri: float) -> void:
	distanza = maxf(distanza + metri, 0.0)


func presa() -> bool:
	return distanza < PRESA
