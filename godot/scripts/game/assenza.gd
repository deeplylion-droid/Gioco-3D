class_name Assenza
extends RefCounted
## Da quanto non giochi, contato in notti vere: la notte gira alle cinque del mattino, ora di casa (chi smette alle due e
## riprende a mezzogiorno è stato via una notte; chi smette alle sei e riprende la sera nessuna). Tutto in locale.
## L'orologio è snapshot["visto"], che GameState scrive uscendo e tornando al titolo. Lo usano le lune (LuneSulMuro), la foto
## di Continua, il titolo e la fine del capitolo.

const TETTO := 60


## Le notti fra [param da] e [param a] (secondi unix), da 0 a [constant TETTO]. Orologio spostato indietro: zero.
static func notti(da: float, a: float, bias_minuti := 100000) -> int:
	if da <= 0.0 or a <= da:
		return 0
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) if bias_minuti == 100000 else bias_minuti
	var s := bias * 60 - 5 * 3600
	return clampi(floori((a + s) / 86400.0) - floori((da + s) / 86400.0), 0, TETTO)


## Le notti passate da quando si è chiuso questo salvataggio.
static func di(salvataggio: Dictionary) -> int:
	return notti(float(salvataggio.get("visto", 0.0)), Time.get_unix_time_from_system())


## La rosa: dalla settima notte di fila, se l'acqua arriva fin lì.
static func rosa(quante: int) -> bool:
	return quante >= 7
