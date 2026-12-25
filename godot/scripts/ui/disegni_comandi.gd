class_name DisegniComandi
## Le scritte di interazione diventano disegnini a pastello (build 3 «Le finiture», voce 16): per ogni oggetto che si
## può usare, il disegno del gesto; accanto, il tasto piccolo del dispositivo in uso (Hud). Senza parole.
## Il disegno si sceglie dal testo di prompt dell'oggetto (quello scritto nello script o nella scena, non tradotto), più
## i casi che cambiano con lo stato (la keycard che manca) o con la rotella (testa, corpo, coda dell'agnello, per il
## codice della cassaforte). tests/test_disegni_comandi.gd controlla che ogni testo del gioco abbia il suo disegno.
## Le immagini: assets_src/schermo/disegna_icone.py → assets/ui/icone/.

const CARTELLA := "res://assets/ui/icone/"
## testo di prompt -> disegno
const GRUPPI := {
	"Raccogli": "prendere",
	"Prendi lo zaino-pompa": "prendere",
	"Apri": "aprire",
	"Chiudi": "chiudere",
	"Sali": "salire",
	"Passa la keycard": "tessera",
	"Appoggia la radiografia": "appoggiare",
	"Sdraiati": "sdraiati",
	"Gira": "volantino",
	"Gira l'argano": "volantino",
	"Slaccia": "fiocco",
	"Posa la mano": "appoggiare",
	"Ascolta": "orecchio",
	"Siediti": "siediti",
	"Prendi la paperella": "prendere",
	"Gira il volantino": "volantino",
	"Tira il fiocco": "fiocco",
	"Passa la mano": "passa_mano",
	"Tira la carta": "tira_carta",
	"Prova la maniglia": "maniglia",
	"Suona il fischietto": "fischietto",
	"Infilati le scarpe": "infila_scarpe",
}
## Le rotelle della cassaforte (CassaforteRotelle), nell'ordine: la parte dell'agnello che segnano.
const ROTELLE := ["girare_testa", "girare_corpo", "girare_coda"]


## Il nome del disegno per [param target] usato da [param by], o "" se adesso non c'è niente da fare.
static func disegno(target: Node, by: Node) -> String:
	if target == null or not target.has_method(&"get_prompt"):
		return ""
	var testo: String = target.get_prompt(by)
	if testo == "":
		return ""
	var i := _rotella(target)
	if i >= 0:
		return ROTELLE[i] if i < ROTELLE.size() else "girare_corpo"
	var chiave := String(target.get(&"prompt"))
	if target is LettoreTessera and testo != chiave:
		return "manca_tessera"
	return String(GRUPPI.get(chiave, ""))


## La CassaforteRotelle di [param target] (lei o un antenato: le rotelle stanno sotto lo Sportello, la cassaforte è il
## nonno; prima si guardava solo il genitore e le rotelle restavano senza disegno, collaudo della 0.6.0), o null.
static func _cassaforte(target: Node) -> CassaforteRotelle:
	var n := target
	while n != null:
		if n is CassaforteRotelle:
			return n
		n = n.get_parent()
	return null


## Il numero della rotella (0, 1, 2...) se [param target] è una delle rotelle della sua CassaforteRotelle, o -1: un
## altro oggetto da usare sotto la cassaforte (per esempio una cosa da prendere dentro) non è una rotella.
static func _rotella(target: Node) -> int:
	var cassa := _cassaforte(target)
	if cassa == null:
		return -1
	var rotelle: Array = cassa.get(&"_rotelle")
	return rotelle.find(target)


## La texture di [param nome] (assets/ui/icone/<nome>.png), o null.
static func texture(nome: String) -> Texture2D:
	var p := CARTELLA + nome + ".png"
	return load(p) as Texture2D if nome != "" and ResourceLoader.exists(p) else null
