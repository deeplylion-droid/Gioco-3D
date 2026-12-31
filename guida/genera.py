#!/usr/bin/env python3
"""Genera la guida del capitolo 1 (index.html e le immagini) in pagina/. I testi stanno qui sotto, zona per zona."""
import html, os, shutil
Q = os.path.dirname(os.path.abspath(__file__))
E = html.escape

# id, nome, partenze di F9, immagine, testo dell'immagine, passi, consiglio, se lei arriva, polaroid
ZONE = [
 ("corridoi", "I corridoi", "Inizio", "interni", "Lo zaino, appeso alla rastrelliera gialla in fondo allo stanzino.",
  ["Ti svegli nel corridoio. Seguilo fino agli spogliatoi.",
   "Nello stanzino con la luce accesa: <b>E</b> sullo zaino.",
   "Al lavapiedi tieni premuto il <b>clic destro</b>: la tanica si riempie.",
   "Il tornello è chiuso. Getto attraverso il vetro rotto, sul pulsante.",
   "Dall’altra parte, getto sulla turbina finché la serranda è tutta su. Se resti a secco torna al lavapiedi.",
   "Passa sotto la serranda: sei nella sala grande."],
  "", "", ["Per terra, dove ti svegli", "Attaccata all’anta dell’armadietto rosso, negli spogliatoi", "Sulla bacheca dello stanzino"]),
 ("sala", "La sala grande", "", "piscina", "La piscina a onde, dalla spiaggia. È qui che si aspira.",
  ["Vai alla piscina a onde. Dal bordo aspira, girati e spruzza fuori: in quattro taniche è vuota.",
   "Scendi. Col getto spingi ogni giocattolo sul suo cerchio: <b>paperella sul giallo, palla sul rosso, balena sul blu</b>.",
   "Il pulsante diventa verde: getto.",
   "Si apre la botola. Giù per la scala e avanti nel tunnel, fino alla sala pompe."],
  "Il disegno con le tre coppie è legato alla ringhiera del castello dei bambini.", "",
  ["Sulla pedana del castello dei bambini", "Per terra, all’angolo della vasca dove arrivano gli scivoli", "Per terra, vicino alla piscinetta bassa dei bambini",
   "Sul fondo della piscina a onde, quando è vuota", "Sotto la botola, nella camera delle onde, a destra"]),
 ("pompe", "La sala pompe", "Sala pompe", "pompe", "Da sinistra: il sole giallo, il cuore rosso, la goccia blu. Si parte dalla goccia.",
  ["Riempi la tanica nella vasca in mezzo alla sala. Serve un pieno per ogni pompa.",
   "Getto sulle turbine in quest’ordine: <b>goccia blu, sole giallo, cuore rosso</b>. Se sbagli ricominci.",
   "Fai il pieno e abbassa col getto la leva grande dietro la grata.",
   "Guarda che cosa succede. Poi apri la porta con <b>E</b>."],
  "", "", ["Accanto al monitor"]),
 ("rapide", "Le rapide", "Risalita, Rapide", "rapide", "La roccia asciutta è tua. Quella che luccica no.",
  ["Sali le due rampe. Sul pianerottolo c’è una porta tiepida, con una riga rossa di luce sotto: <b>E</b>.",
   "Cammina solo sulla <b>roccia asciutta</b>. Quella che luccica è bagnata, e lì arriva lei.",
   "Vai di scoglio in scoglio fino all’ultimo e aspetta: arriva un gommone. Sali.",
   "Al bivio sali sugli <b>scogli alti a destra</b>, non sulla spiaggia con la torcia.",
   "Nella gola aspira le quattro pozze, una dopo l’altra. Una te la riaprono: richiudila.",
   "Vai avanti finché cade il sole. La discesa la fai seduto.",
   "In cima guarda giù: la fibbia della cintura è in grembo. <b>E</b> due volte, poi esci dalla porta della terrazza."],
  "", "Sta nell’acqua. Sulla roccia bagnata prima o poi arriva: torna sull’asciutto. Lì viene solo se ti sente: non correre e non spruzzare vicino alle pozze.", []),
 ("fiume", "Il fiume lento", "Fiume lento", "fiume", "Il primo disco a strisce è dritto davanti a te.",
  ["Dal corridoio scendi la scala fino all’imbarco. Siediti sulla ciambella: <b>E</b>.",
   "Primo bivio: getto sul <b>disco a strisce</b>, dritto davanti.",
   "Secondo bivio: è già giusto. <b>Non toccare il disco.</b>",
   "Terzo bivio: il disco è dietro una colonna e lo vedi solo dopo averla passata. Girati, getto.",
   "Nella galleria della ninna nanna non muovere la visuale e non spruzzare.",
   "All’approdo scendi."],
  "I cartelli verdi d’uscita sono accesi solo sui rami giusti. Se sbagli torni all’imbarco. La tanica si riempie da sola, e il getto all’indietro ti fa andare più veloce.",
  "Quello che ti segue è lo squalo: getto sul muso, o sulla mano che si aggrappa.",
  ["Nel corridoio prima del fiume, sotto l’oblò"]),
 ("labirinto", "Il labirinto dipinto", "", "labirinto", "A ogni incrocio ci sono dei disegni. Uno mente.",
  ["Quattro incroci: <b>dritto, destra, dritto, destra</b>.",
   "Poi a sinistra e sempre avanti, fino alla porta di servizio."],
  "Se hai un dubbio bagna i disegni: quello falso scappa. Dal terzo incrocio vai verso la <b>lampada rossa</b>, e lì gira a destra. La strada sbagliata ti riporta indietro.", "",
  ["All’uscita del labirinto, accanto alla porta di servizio"]),
 ("infermeria", "L’infermeria", "", "infermeria", "L’infermeria, ancora al buio. L’interruttore è il pulsante rosso in fondo a destra.",
  ["Getto sull’interruttore: si accende il pannello delle lastre.",
   "Apri il cassetto con l’adesivo rosa (<b>E</b>) e prendi la lastra.",
   "Mettila sul pannello (<b>E</b>) e conta i puntini rosa: quattro nella testa, uno nel corpo, sette nella coda.",
   "Cassaforte: <b>4 – 1 – 7</b>. Dentro c’è la tessera.",
   "Esci dall’altra porta."],
  "", "", ["Nel corridoio del personale, sotto il cartello coi colori", "Nella cassaforte"]),
 ("pozze", "La stanza delle pozze", "Stanza delle pozze", "pozze", "Il pavimento di vetro colorato.",
  ["Aspira le tre pozze fino a svuotarle: turchese, viola, arancio, nell’ordine che vuoi.",
   "Una te la riempiono di nuovo: rifalla.",
   "Sali, e in cima prendi la porta degli artisti."],
  "", "Non stare fermo sul bordo. Se sbuca, getto in faccia.", []),
 ("teatro", "Camerini e teatro d’ombre", "Camerini, Passerella", "teatro", "Il piccolo teatro, dalla platea. Siediti e guarda.",
  ["Attraversa i camerini, i costumi e la stanza dopo, fino al piccolo teatro.",
   "Siediti sulla sedia grande (<b>E</b>) e guarda.",
   "Vai sulla passerella. Quando la luce si spegne corri alla <b>croce turchese</b> dopo. Sono tre.",
   "Poi resta dentro la luce che si muove. Quando ti lascia al buio, corri sul palco.",
   "Al centro del palco: getto sulla <b>boa a strisce</b>.",
   "Dietro il telo, su per la scala."],
  "", "", []),
 ("vasca", "La vasca dello show", "Vasca dello show", "vasca", "L’isola in mezzo alla vasca, i gommoni e il sipario in fondo.",
  ["In tribuna c’è un posto vuoto fra i cartoni: siediti (<b>E</b>). Lo spettacolo dura poco più di un minuto.",
   "Scendi al bordo e fai il pieno.",
   "Getto sulla cassa della musica a sinistra: lei va lì e tornano due gommoni. Salta sul primo, sul secondo, sull’isola.",
   "Sull’isola: <b>E</b> sull’argano.",
   "Getto sul <b>disco a strisce</b>: si alza la grata.",
   "Getto sulla cassa vicino al palco: lei ci va. Ancora getto sul disco: resta chiusa dentro.",
   "Salta sugli altri due gommoni e sul palco.",
   "Vai dietro le campane e fai il pieno. Lei canta due note per volta: ripetile col getto.",
   "Per ultima la campana grande in mezzo. Si apre la botola: giù."],
  "", "Nella vasca non si nuota: se cadi vai a fondo. Con lei in vasca hai tre secondi per arrivare a una scala a pioli: una è sul bordo da cui parti, a sinistra, una sul fianco destro dell’isola.", []),
 ("deposito", "Il deposito dei premi", "Deposito dei premi", "deposito", "Uno ha gli occhi scuri. È lui.",
  ["Al lettore ti rubano la tessera. Giù per lo scivolo dei pacchi.",
   "Sulla parete dei premi il ladro è quello con gli <b>occhi scuri</b>. Guardalo da vicino, distogli lo sguardo e torna a guardarlo.",
   "Seguilo nel buco, accovacciato.",
   "Getto sulla paletta a strisce, poi prendi la tessera: <b>E</b>.",
   "All’argano <b>tieni premuto E mentre lei conta</b>. Quando tace, nasconditi dietro le scatole. Ripeti finché il montacarichi è giù.",
   "Sali col montacarichi. Tessera nel lettore (<b>E</b>): la serranda si alza."],
  "", "", []),
 ("buio", "La sala al buio", "Sala al buio", "acquari", "Due dei tre acquari, il blu e il giallo. Il portone della torre è subito a destra.",
  ["Attraversa la sala lontano dal bordo della vasca grande. Quando si accende il suo occhio resta nell’ombra dei giocattoli.",
   "Alla fossa avvicinati piano. Se ti ha già visto, getto in faccia.",
   "Agli acquari, accanto al portone della torre: dalla pedana versa nell’acquario basso un pieno di <b>giallo</b>, uno di <b>blu</b> e un altro di <b>giallo</b>.",
   "L’acqua diventa verde e il portone si apre."],
  "Se l’acqua viene torbida, getto sulla valvola rossa e ricominci.", "Quando gira sott’acqua ti sente: cammina. Quando affiora e accende l’occhio ti vede: resta nell’ombra di un giocattolo. La prima volta ride e basta.", ["Per terra, davanti all’acquario giallo"]),
 ("torre", "La torre degli scivoli", "Torre degli scivoli", "torre", "La torre, dal portone. Gli scivoli giusti hanno la luce verde.",
  ["Fai il pieno prima di entrare.",
   "Sono sei scivoli. Quello giusto ha la <b>luce verde</b>.",
   "Al quarto e al quinto, quando stai per volare, <b>getto verso il basso</b>: ti porta di là.",
   "Prima del quinto fai il pieno al secchio gigante.",
   "Dopo il quinto lei comincia a contare: corri alla bocca del serpente."],
  "Se cadi, bevi nella vasca in basso, risali dalla scaletta e riprova.", "",
  ["Sul pianerottolo d’ingresso, nell’angolo dietro di te", "Sulla brandina, accanto al secchio gigante"]),
 ("condotte", "Le condotte", "Inseguimento", "condotte", "La seconda vasca. Il bersaglio con la luce verde è la strada.",
  ["Tre vasche in fila. In ognuna, getto sul bersaglio della paratia con la <b>luce verde</b>: è quella a destra.",
   "Entra nel tubo e lasciati andare.",
   "In fondo all’ultimo tubo: getto sul <b>sole di pastello</b>.",
   "Prendi la foto dal baracchino (<b>E</b>) e sali la scaletta."],
  "In ogni vasca puoi fare il pieno.", "Getto in faccia, nelle vasche e nei tubi. Nella terza vasca scende dall’alto.", []),
 ("tunnel", "Il tunnel sottomarino", "Tunnel sottomarino, La stazione, L’abisso", "tunnel", "Il canale in mezzo, una banchina per lato.",
  ["Corri. Quando la banchina è chiusa passi dall’altra parte <b>saltando sui gommoni</b>: segui la mappa qui sotto.",
   "Alla bocca bassa con le strisce, a sinistra: accovacciati ed entra. È la stazione, qui puoi respirare.",
   "Al quadro premi <b>E</b>: si apre l’altra porta.",
   "Riparti di corsa. La galleria bassa, a sinistra, si passa accovacciati.",
   "In fondo al tunnel attraversa l’acqua verso sinistra e sali le scale."],
  "Il pieno si fa dal canale. Se cadi in acqua si passa lo stesso, ma piano.",
  "Finché canta è lontana. Quando smette sta per scattare: girati, getto in faccia. Dopo la stazione non canta più. Una volta te la trovi davanti: getto.", []),
 ("finale", "Il finale", "Il portello", "", "",
  ["Passa il portello, girati e premi <b>E</b>. Una volta basta."],
  "Da qui non puoi più sbagliare. Guarda.", "", []),
]

COMANDI = [("Cammini", "W A S D", "levetta sinistra"), ("Guardi", "mouse", "levetta destra"), ("Getto", "clic sinistro", "RT"), ("Aspiri", "clic destro", "LT"),
 ("Usi, raccogli", "E", "X"), ("Corri", "Shift", "levetta sinistra premuta"), ("Ti accovacci", "Ctrl", "B"), ("Salti", "Spazio", "A"),
 ("Pausa", "Esc", "Start")]

GUAI = [("Nello spot si sente e non si vede niente", "Era un difetto fino alla 0.8.1, adesso si vede. Per saltarlo tieni premuto un tasto qualunque per un secondo."),
 ("Il primo caricamento è lungo", "La prima volta il gioco prepara i materiali per la tua scheda video. Le volte dopo è più corto."),
 ("Il gioco si è chiuso di colpo", "Riaprilo: nel titolo ti propone l’avvio sicuro, con la qualità bassa."),
 ("Va a scatti", "In Opzioni, in alto, scendi di un gradino col Preset: per esempio da Alto a Medio. Con F3 vedi i fotogrammi al secondo."),
 ("Non sai dove andare", "Guarda in questa guida a che passo sei, oppure nel titolo premi F9 e riparti dalla zona."),
 ("Vuoi ripartire da una zona", "Nel titolo premi F9 e scegli. Il nome da cercare è scritto sotto ogni zona di questa guida."),
 ("Ti ha preso", "Riparti dall’ultimo posto salvato, quasi sempre nella stanza dove eri. La scena la salti tenendo premuto Spazio, e dalla seconda volta di fila dura un secondo."),
 ("Hai una partita della 0.8", "Vale ancora: nel titolo scegli Continua.")]


def freccia(g):
    return f'<svg viewBox="0 0 40 40" aria-hidden="true"><path d="M20 35V9M9 19 20 7l11 12" transform="rotate({g} 20 20)"/></svg>'

INCROCI = '<div class="frecce" role="img" aria-label="Dritto, destra, dritto, destra, poi sinistra e avanti">' + "".join(
    f'<span{" class=poi" if k == 4 else ""}>{freccia(g)}<i>{t}</i></span>' for k, (g, t) in enumerate([(0, "dritto"), (90, "destra"), (0, "dritto"), (90, "destra"), (-90, "poi sinistra")])) + '</div>'


def campane():
    alt = [118, 100, 140, 100, 118]
    s = ['<svg class="campane" viewBox="0 0 320 210" role="img" aria-label="Le cinque campane da sinistra. Prima coppia: quinta e quarta. Seconda: quarta e seconda. Terza: prima e seconda. Per ultima la terza, in mezzo.">',
         '<path class="trave" d="M14 22h292"/>']
    for i, h in enumerate(alt):
        x = 38 + i * 61
        s.append(f'<path class="corda" d="M{x} 22v14"/><rect class="{"tubo grande" if i == 2 else "tubo"}" x="{x - (19 if i == 2 else 14)}" y="36" width="{38 if i == 2 else 28}" height="{h}" rx="6"/><text x="{x}" y="{36 + h / 2 + 8}">{i + 1}</text>')
    s.append('</svg>')
    coppie = "".join(f"<li><span>{a}</span><b>{b}</b></li>" for a, b in [("Prima", "5, poi 4"), ("Seconda", "4, poi 2"), ("Terza", "1, poi 2"), ("Per ultima", "3")])
    return '<div class="note">' + "".join(s) + f'<ol>{coppie}</ol></div>'


def mappa():
    # si va dal basso in alto, così la destra e la sinistra sono quelle del giocatore
    H, y0, y1 = 660, 622, 74
    y = lambda m: y0 - (y0 - y1) * m / 552
    sx, dx = 74, 178
    s = [f'<svg class="mappa" viewBox="0 0 350 {H}" role="img" aria-label="Mappa del tunnel, dal basso in alto. Parti a sinistra. Banchina crollata: a destra. Casse: a sinistra. Stazione a sinistra. Cancello chiuso: a destra. Macerie: a sinistra. Galleria bassa a sinistra. Vetrina caduta: a destra. Alla fine a sinistra, al portello.">',
         f'<rect class="sponda" x="{sx - 28}" y="30" width="56" height="{H - 40}"/><rect class="acqua" x="{sx + 28}" y="30" width="{dx - sx - 56}" height="{H - 40}"/><rect class="sponda" x="{dx - 28}" y="30" width="56" height="{H - 40}"/>']
    def sbarra(x, m):
        return f'<g><rect class="sbarra" x="{x - 28}" y="{y(m) - 7:.0f}" width="56" height="14"/>' + "".join(f'<path class="riga" d="M{x - 28 + k * 14} {y(m) + 7:.0f}l7-14h7l-7 14z"/>' for k in range(4)) + '</g>'
    for x, m in [(sx, 74), (dx, 138), (sx, 268), (dx, 348), (sx, 484)]:
        s.append(sbarra(x, m))
    s.append(f'<rect class="stazione" x="{sx - 66}" y="{y(205) - 22:.0f}" width="62" height="44" rx="22"/>')
    s.append(f'<rect class="bassa" x="{sx - 28}" y="{y(425) - 14:.0f}" width="56" height="28"/>')
    p = [(sx, 0), (sx, 52), (dx, 66), (dx, 116), (sx, 130), (sx, 246), (dx, 260), (dx, 326), (sx, 340), (sx, 462), (dx, 476), (dx, 510), (sx, 526), (sx, 556)]
    s.append('<polyline class="via" points="' + " ".join(f"{a},{y(m):.0f}" for a, m in p) + '"/>')
    s.append(f'<path class="punta" d="M{sx - 13} {y(554):.0f}l13-24 13 24z"/>')
    for m, t in [(0, "parti qui"), (74, "banchina crollata"), (138, "casse"), (205, "stazione"), (268, "cancello chiuso"), (348, "macerie"), (425, "galleria bassa"), (484, "vetrina caduta"), (556, "portello")]:
        s.append(f'<text x="220" y="{y(m) + 5:.0f}">{t}</text>')
    s.append('</svg>')
    return '<figure class="mappa-f">' + "".join(s) + '<figcaption>Si legge dal basso in alto, come la corri.</figcaption></figure>'


EXTRA = {"labirinto": INCROCI, "vasca": campane(), "tunnel": mappa()}

n_foto = 0
corpo, scelte, griglia = [], [], []
for zid, nome, f9, img, alt, passi, consiglio, lei, foto in ZONE:
    scelte.append(f'<option value="{zid}">{E(nome)}</option>')
    li = "".join(f'<li><label><input type="checkbox" id="{zid}-{k + 1}"><span>{t}</span></label></li>' for k, t in enumerate(passi))
    blocchi = [f'<h2>{E(nome)}</h2>']
    if f9:
        blocchi.append(f'<p class="f9">Per ripartire da qui: F9 nel titolo, «{E(f9)}»</p>' if "," not in f9 else f'<p class="f9">Per ripartire da qui: F9 nel titolo, ' + ", ".join(f"«{E(x.strip())}»" for x in f9.split(",")) + '</p>')
    blocchi.append(f'<ol class="passi">{li}</ol>')
    if zid in EXTRA:
        blocchi.append(EXTRA[zid])
    if consiglio:
        blocchi.append(f'<p class="consiglio">{consiglio}</p>')
    if lei:
        blocchi.append(f'<details class="lei"><summary>Se lei arriva</summary><p>{lei}</p></details>')
    if foto:
        pezzi = []
        for t in foto:
            n_foto += 1
            pezzi.append(f'<li><label><input type="checkbox" id="foto-{n_foto}" data-foto="{n_foto}"><span>{t}</span></label></li>')
            griglia.append(f'<a href="#{zid}" id="riquadro-{n_foto}" aria-label="Polaroid {n_foto}, {E(nome)}">{n_foto}</a>')
        blocchi.append(f'<h3>{"Polaroid" if len(foto) > 1 else "Una Polaroid"}</h3><ul class="foto">{"".join(pezzi)}</ul>')
    fig = f'<figure><img src="{img}.jpg" alt="{E(alt)}" width="960" height="540"{"" if zid == "corridoi" else " loading=lazy"}><figcaption>{E(alt)}</figcaption></figure>' if img else ""
    corpo.append(f'<section id="{zid}" class="zona{"" if img else " sola"}">{fig}<div>{"".join(blocchi)}</div></section>')
assert n_foto == 16, n_foto

SEGNI = '''<ul class="segni">
<li><svg viewBox="0 0 80 80" aria-hidden="true"><defs><clipPath id="t"><circle cx="40" cy="40" r="32"/></clipPath></defs><circle cx="40" cy="40" r="32" fill="#f4ead2"/><g clip-path="url(#t)" fill="#e4452e"><path d="M40 40 40 0 80 0z"/><path d="M40 40 80 40 80 80z"/><path d="M40 40 40 80 0 80z"/><path d="M40 40 0 40 0 0z"/></g><circle cx="40" cy="40" r="9" fill="#f4ead2"/><circle cx="40" cy="40" r="32" fill="none" stroke="#7a1f14" stroke-width="3"/></svg><p><b>Bianco e rosso a strisce</b>Ci va il getto: un disco, una boa, una paletta.</p></li>
<li><svg viewBox="0 0 80 80" aria-hidden="true"><rect x="8" y="8" width="64" height="64" rx="7" fill="#38c6b9"/><path d="M8 58h64v7a7 7 0 0 1-7 7H15a7 7 0 0 1-7-7z" fill="#1f8f87"/><circle cx="29" cy="34" r="4.5" fill="#0c2326"/><circle cx="51" cy="34" r="4.5" fill="#0c2326"/><path d="M27 46q13 11 26 0" fill="none" stroke="#0c2326" stroke-width="4" stroke-linecap="round"/></svg><p><b>Turchese</b>Una croce per terra, nel teatro: lì sei al sicuro. Il quadratino con la faccina è la firma di chi ti aiuta coi disegni.</p></li>
<li><svg viewBox="0 0 80 80" aria-hidden="true"><path d="M26 60h28l-3 12H29z" fill="#5b6b62"/><circle cx="40" cy="36" r="26" fill="#2f9d4d"/><circle cx="40" cy="36" r="17" fill="#7df08f"/><circle cx="33" cy="29" r="5" fill="#e6ffe9"/></svg><p><b>Luce verde</b>La strada è quella: cartelli, scivoli, paratie.</p></li>
<li><svg viewBox="0 0 80 80" aria-hidden="true"><path d="M12 40Q40 12 68 40 40 68 12 40z" fill="#f4ead2"/><circle cx="40" cy="40" r="14" fill="#ff6fae"/><circle cx="40" cy="40" r="6" fill="#3a0f24"/><circle cx="45" cy="35" r="3" fill="#fff"/></svg><p><b>Lei</b>Quando smette di cantare sta arrivando: via dall’acqua. Se ti è addosso, getto in faccia.</p></li>
</ul>'''

SENTE = [("Accovacciato", 5), ("Cammini sull’asciutto", 15), ("Cammini sul bagnato", 30), ("Aspiri", 35), ("Corri sull’asciutto", 45), ("Getto", 50),
 ("Salti", 60), ("Corri sul bagnato", 70), ("Getto sul metallo", 90)]
BARRE = '<ul class="barre">' + "".join(f'<li><span>{a}</span><div class="{"viene" if v >= 50 else "gira" if v >= 20 else "niente"}{" dentro-n" if v >= 50 else ""}"><i style="width:{v}%"></i><b>{v}</b></div></li>' for a, v in SENTE) + '</ul>'

CSS = '''
:root{color-scheme:dark;--bg:#0c2326;--bg2:#103036;--carta:#f4ead2;--tenue:#b9cdc6;--rosa:#ff7db6;--turchese:#4fd8ca;--rosso:#e4452e;--linea:#28525a}
*{box-sizing:border-box;min-width:0}html{scroll-padding-top:76px}
body{margin:0;background:var(--bg);color:var(--carta);font:17px/1.5 "Nunito Sans",system-ui,sans-serif;overflow-x:clip}
h1,h2{font-family:"Sansita","Cooper Black",Georgia,serif;font-weight:800;line-height:1.05;margin:0;text-wrap:balance}
h1{font-size:clamp(38px,8vw,64px)}h2{font-size:clamp(32px,5.4vw,46px)}h3{font-size:17px;margin:26px 0 4px}
p{margin:0}b{font-weight:800}
.testa{position:relative;isolation:isolate;min-height:min(78vh,640px);display:grid;align-items:end}
.testa>img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:44% 50%;z-index:-2}
.testa::after{content:"";position:absolute;inset:0;z-index:-1;background:linear-gradient(#0c232600 30%,#0c2326e6 74%,#0c2326)}
.testa>div{padding:120px max(5vw,16px) 30px;max-width:760px}
.testa p{margin-top:14px;max-width:56ch}
nav{position:sticky;top:0;z-index:5;background:var(--rosa);color:#2a0b1b;padding:8px max(5vw,16px);display:flex;gap:10px;align-items:center}
nav select,nav button{font:700 16px/1.2 "Nunito Sans",system-ui,sans-serif;color:#2a0b1b;height:44px;border-radius:22px;border:0;padding:0 16px}
nav select{flex:1;max-width:340px;background:#fff;color-scheme:light}nav button{background:#2a0b1b;color:#ffe3f0;white-space:nowrap;cursor:pointer}
:focus-visible{outline:3px solid var(--turchese);outline-offset:2px}
.fascia{padding:clamp(34px,5vw,64px) max(5vw,16px)}.fascia.chiara{background:var(--bg2)}
.dentro,.zona{max-width:1240px;margin-inline:auto}
.due{display:grid;gap:34px clamp(28px,5vw,72px)}
table{width:100%;border-collapse:collapse;margin-top:16px}th,td{text-align:start;padding:9px 10px 9px 0;border-bottom:1px solid var(--linea);vertical-align:top}
th{font-size:14px;color:var(--tenue);font-weight:600}td:nth-child(2){font-weight:800}td:nth-child(3){color:var(--tenue)}
.segni{list-style:none;margin:18px 0 0;padding:0;display:grid;gap:18px}.segni li{display:grid;grid-template-columns:64px 1fr;gap:16px;align-items:center}
.segni svg{width:64px;height:64px;display:block}.segni b{display:block}
.zona{display:grid;gap:22px;padding:clamp(34px,5vw,64px) max(5vw,16px)}
.zona+.zona{border-top:1px solid var(--linea)}
figure{margin:0}figure img{display:block;width:100%;height:auto;border-radius:10px}figcaption{font-size:15px;color:var(--tenue);margin-top:8px}
.f9{color:var(--tenue);font-size:15px;margin-top:8px}
.passi,.foto{list-style:none;margin:16px 0 0;padding:0}.foto{margin-top:0}
.passi label,.foto label{display:grid;grid-template-columns:28px 1fr;gap:14px;padding:11px 0;cursor:pointer;min-height:44px;align-items:start}
.passi li+li,.foto li+li{border-top:1px solid var(--linea)}
input[type=checkbox]{appearance:none;width:26px;height:26px;margin:0;border:2px solid var(--turchese);border-radius:50%;display:grid;place-items:center;cursor:pointer}
input:checked{background:var(--turchese)}input:checked::after{content:"";width:12px;height:6px;border:solid #0c2326;border-width:0 0 3px 3px;transform:translateY(-2px) rotate(-45deg)}
.foto input{border-radius:4px;border-color:var(--carta)}.foto input:checked{background:var(--carta)}
input:checked+span{opacity:.5;text-decoration:line-through;text-decoration-thickness:1px}
.consiglio{margin-top:14px;padding:14px 16px;background:var(--bg2);border-radius:10px}
.lei{margin-top:14px;background:#4a1733;border-radius:10px}.lei summary{padding:12px 16px;min-height:44px;font-weight:800;color:#ffb8d8;cursor:pointer}.lei p{padding:0 16px 16px}
.frecce{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:8px;margin-top:18px;text-align:center}.frecce svg{width:100%;max-width:64px;display:block;margin:auto}
.frecce path{fill:none;stroke:var(--turchese);stroke-width:5;stroke-linecap:round;stroke-linejoin:round}.frecce i{font-style:normal;font-size:14px;font-weight:700;line-height:1.2;display:block;margin-top:6px}.frecce .poi path{stroke:var(--carta)}
.note{margin-top:18px;display:grid;gap:14px 28px;align-items:center}.campane{width:100%;max-width:380px}
.trave{stroke:#c9973f;stroke-width:9;stroke-linecap:round}.corda{stroke:var(--tenue);stroke-width:2}.tubo{fill:#d9a748}.grande{fill:#ff7db6}
.campane text{font:800 22px "Nunito Sans",sans-serif;fill:#2b1c05;text-anchor:middle}
.note ol{list-style:none;margin:0;padding:0}.note li{display:flex;justify-content:space-between;gap:16px;padding:7px 0;border-bottom:1px solid var(--linea)}.note span{color:var(--tenue)}
.mappa-f{margin-top:18px}.mappa{width:100%;max-width:400px;display:block}
.sponda{fill:#2c6f72}.acqua{fill:#0a3a52}.sbarra{fill:#f4ead2}.riga{fill:var(--rosso)}.stazione{fill:#4fd8ca}.bassa{fill:#0c2326;opacity:.55}
.via{fill:none;stroke:#fff3b0;stroke-width:6;stroke-linejoin:round;stroke-linecap:round}.punta{fill:#fff3b0}.mappa text{font:700 15px "Nunito Sans",sans-serif;fill:var(--carta)}
.album{display:grid;grid-template-columns:repeat(auto-fill,minmax(64px,1fr));gap:12px;margin-top:20px}
.album a{aspect-ratio:5/6;background:#d8cfb8;color:#12343a;border-radius:3px;display:grid;place-items:center;font-weight:800;font-size:20px;text-decoration:none;box-shadow:inset 0 0 0 6px #f4ead2,inset 0 -16px 0 6px #f4ead2;padding-bottom:12px;opacity:.42}
.album a.presa{opacity:1;background:var(--rosa);color:#2a0b1b}

.barre{list-style:none;margin:22px 0 0;padding:0;display:grid;gap:8px;max-width:900px}.barre li{display:grid;grid-template-columns:minmax(0,150px) minmax(0,1fr);gap:12px;align-items:center;line-height:1.25}
.barre div{height:30px;display:flex;align-items:center;background:linear-gradient(90deg,#0000 20%,#ffffff12 20%,#ffffff12 50%,#ff7db62e 50%)}
.barre i{flex:none;height:100%;border-radius:0 5px 5px 0}.barre b{margin-left:8px}.dentro-n b{margin-left:-32px;color:#2a0b1b}
.niente i{background:var(--turchese)}.gira i{background:#e8b64c}.viene i{background:var(--rosa)}
.a1{color:var(--turchese)}.a2{color:#f0c565}.a3{color:var(--rosa)}
.sotto{margin-top:14px;max-width:62ch}
dl{margin:18px 0 0;display:grid;gap:18px 48px}dt{font-weight:800}dd{margin:2px 0 0;color:var(--tenue)}
@media(min-width:760px){.due{grid-template-columns:1.1fr 1fr}.note{grid-template-columns:3fr 2fr}dl{grid-template-columns:1fr 1fr}}
@media(min-width:900px){.zona{grid-template-columns:6fr 7fr;gap:56px}.zona figure:first-child{position:sticky;top:84px;align-self:start}.zona.sola{grid-template-columns:1fr}.zona.sola>div{max-width:720px}}
'''

JS = '''{
const CHIAVE='guida-capitolo-1',caselle=[...document.querySelectorAll('input[type=checkbox]')],vai=document.getElementById('vai'),zone=[...document.querySelectorAll('.zona')];
let fatti={};
const leggi=()=>{try{return JSON.parse(localStorage.getItem(CHIAVE))||{}}catch{return {}}};
const mostra=()=>{let n=0;for(const c of caselle){c.checked=!!fatti[c.id];if(c.dataset.foto){n+=c.checked;document.getElementById('riquadro-'+c.dataset.foto).classList.toggle('presa',c.checked)}}
 document.getElementById('conto').textContent=n?`Ne hai ${n} su 16. Tocca un numero per andare alla sua zona.`:'Sono sedici. Tocca un numero per andare alla sua zona.'};
const salva=()=>{try{localStorage.setItem(CHIAVE,JSON.stringify(fatti))}catch{}};
const apri=d=>{fatti={...(d&&d.fatti||{}),...leggi()};mostra()};
for(const c of caselle)c.addEventListener('change',()=>{if(c.checked)fatti[c.id]=1;else delete fatti[c.id];salva();mostra()});
const muovi=matchMedia('(prefers-reduced-motion: reduce)').matches?'auto':'smooth';
vai.addEventListener('change',()=>document.getElementById(vai.value).scrollIntoView({behavior:muovi}));
document.getElementById('riprendi').addEventListener('click',()=>{
 const passi=caselle.filter(c=>!c.dataset.foto);let k=-1;passi.forEach((c,i)=>{if(c.checked)k=i});
 const c=passi[Math.min(k+1,passi.length-1)];c.closest('li').scrollIntoView({behavior:muovi,block:'center'});c.focus({preventScroll:true})});
const guarda=()=>{let q=zone[0];for(const z of zone)if(z.getBoundingClientRect().top<innerHeight*.4)q=z;if(document.activeElement!==vai)vai.value=q.id};
addEventListener('scroll',guarda,{passive:true});
window.claude?.hot?.snapshot?.(()=>({fatti}));
window.claude?.hot?.ready?window.claude.hot.ready(apri):apri(window.claude?.hot?.data);
mostra();guarda();
}'''

righe = "".join(f"<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>" for a, b, c in COMANDI)
guai = "".join(f"<div><dt>{a}</dt><dd>{b}</dd></div>" for a, b in GUAI)
pagina = f'''<!DOCTYPE html>
<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Guida al capitolo 1</title>
<meta name="claude:search" content="Guida passo per passo al primo capitolo di Jilly Jubilee, un gioco horror in prima persona in un acquapark dentro una nave. Per ogni zona: un'immagine del gioco, i passi da spuntare, i consigli e dove sono le Polaroid. Ha i comandi, la mappa del tunnel e le note delle campane. Scura, pensata per il telefono. Altri nomi: soluzione, walkthrough.">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Nunito+Sans:wght@400;600;700;800&family=Sansita:ital,wght@0,800;1,800&display=swap">
<style>{CSS}</style></head><body>
<header class="testa"><img src="copertina.jpg" alt="La sala grande vista dalla soglia: la cupola rotta, la statua di Jilly al centro." width="1280" height="720"><div>
<h1>Guida al capitolo 1</h1>
<p>Tutti i passi, zona per zona, per la 0.9.0. Tocca un passo quando l’hai fatto: la pagina si ricorda dove sei.</p>
<p>Gli spaventi non te li racconto. Dove serve sapere come difenderti, lo trovi chiuso sotto «Se lei arriva».</p></div></header>
<nav aria-label="Zone"><select id="vai" aria-label="Vai alla zona">{"".join(scelte)}</select><button id="riprendi" type="button">Dov’ero rimasto</button></nav>
<div class="fascia chiara"><div class="dentro due"><div><h2>I comandi</h2><table><thead><tr><th>Cosa fai</th><th>Tastiera e mouse</th><th>Joypad</th></tr></thead><tbody>{righe}</tbody></table></div>
<div><h2>I segni</h2>{SEGNI}</div></div></div>
<div class="fascia"><div class="dentro"><h2>Che cosa sente lei</h2>
<p class="sotto">Ti sente solo in tre posti: <b>nelle rapide, nella sala al buio e al deposito, mentre conta</b>. Lì ogni cosa che fai si sente. <b class="a1">Fino a 20 non ti nota</b>, <b class="a2">da 20 si gira</b>, <b class="a3">da 50 viene</b>. Entro quattro metri ti sente in pieno, oltre i sedici per niente.</p>
{BARRE}
<p class="sotto">Nelle altre zone conta dove stai: lontano dal bordo dell’acqua non ti prende.</p></div></div>
<main>{"".join(corpo)}</main>
<div class="fascia chiara"><div class="dentro"><h2>Le Polaroid</h2><p id="conto" style="margin-top:12px">Sono sedici. Tocca un numero per andare alla sua zona.</p><div class="album">{"".join(griglia)}</div></div></div>
<div class="fascia"><div class="dentro"><h2>Se qualcosa non va</h2><dl>{guai}</dl></div></div>
<script>{JS}</script></body></html>'''
os.makedirs(os.path.join(Q, "pagina"), exist_ok=True)
open(os.path.join(Q, "pagina", "index.html"), "w", encoding="utf-8").write(pagina)
for z in ZONE:
    if z[3]:
        shutil.copyfile(os.path.join(Q, "img", z[3] + ".jpg"), os.path.join(Q, "pagina", z[3] + ".jpg"))
shutil.copyfile(os.path.join(Q, "img", "copertina.jpg"), os.path.join(Q, "pagina", "copertina.jpg"))
print(len(pagina), sorted(os.listdir(os.path.join(Q, "pagina"))))
