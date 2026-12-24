import sys
p = "/home/user/lettura/visione/acqua.md"
t = open(p, encoding="utf-8").read()
def s(a, b, n=1):
    global t
    assert t.count(a) >= 1, "manca: " + a[:70]
    t = t.replace(a, b, n)
s("3. **Tre metri di creatura escono dall'acqua e non la bagnano.** All'uscita", "3. **Esce dall'acqua e non la bagna.** All'uscita")
s("80 decal che sbiadiscono insieme in 33 s (`getto_potente.gd:502`), niente che coli; 1.870 particelle e nessun corpo d'acqua.",
  "80 decal che sbiadiscono insieme in 33 s (`addons/grafica/getto_potente.gd:502`), niente che coli; 1.870 particelle fra spruzzo e impatto e nessun corpo d'acqua.")
s("È la tabella di `jilly_mente` 7 e lo «specchio» di `risalita_fiume`, disegnati.",
  "È la tabella di `jilly_mente` 7 e lo «specchio» di `risalita_fiume`, disegnati.")
s("vec2 anelli(float r){ float k = 9., f = r*k + water_time*7.;           // il + li fa correre verso il centro; x altezza, y pendenza",
  "vec2 anelli(float r){ float k = 9., f = r*k + sign(water_lei_stato.x)*water_time*7.;  // + si chiudono, - si aprono; x altezza, y pendenza")
s("10,7 e 7,1 secondi. Il rollio di `atmosfera` ha due periodi: 10,7 e 7,3. La piscina è in risonanza con la nave, l'unica a bordo.",
  "10,7 e 7,1 secondi. Il rollio di `atmosfera` ha due periodi: 10,7 e 7,3. La piscina è in risonanza con la nave, e nessuno l'ha deciso (la vasca d'arrivo, 6,8, quasi).")
s("Arriva a terra. E non si asciuga: si raccoglie in fili e si mette in cammino, piano, tutta dalla stessa parte, anche in salita.",
  "Arriva a terra. E non si asciuga: si raccoglie in fili e si mette in cammino, piano, tutta dalla stessa parte, anche quando la nave pende dall'altra.")
s("**lei sta già uscendo**: le dita sul bordo, la testa che sale, l'occhio che si apre. Alzi gli occhi. Sul bordo non c'è nessuno.",
  "**lei sta già uscendo**: le dita, la testa che sale, l'occhio che si apre. Alzi gli occhi. Sopra l'acqua non c'è nessuno.")
s("Guardi giù e nell'acqua, capovolta, a un metro dalla tua faccia riflessa, ", "Guardi giù e nell'acqua, capovolta, proprio sotto di te, ")
s("Una copia di lei da 20.000 triangoli sul livello 14, che vede solo la camera riflessa (`cull_mask` = quel livello, `transparent_bg`, 960×540), con la clip avanti di 3,5 s e una luce rosa sua (`light_cull_mask` uguale).",
  "Una copia di lei da 20.000 triangoli sul livello 11 (`1 << 10`, libero), che vede solo la camera riflessa (`cull_mask` = quel livello, `transparent_bg`, 960×540; quella del giocatore lo esclude), con la clip avanti di 3,5 s e una luce rosa sua (`light_cull_mask` uguale).")
s("Il materiale colpito sceglie il ventaglio.",
  "Il materiale colpito sceglie il ventaglio. *Aspirare:* il pelo si incava di 8 cm (`set_flow` 1) e le lampade riflesse ci cadono dentro a spirale; la chiara sale in una colonna che gira, la sua in un nastro solo, che tira indietro.")
s("Due copie ruotate, scala 2,0 m, forza 0,9.",
  "Due copie ruotate, scala 2,0 m, forza 0,9. *Schiuma:* nasce dalle creste (canale A) e dagli impulsi, muore sciogliendosi in pizzo (`smoothstep(1.-quanta, 1.-quanta+.12, foam)`), e prende la luce della stanza.")
s("Il rosa non è una luce dentro l'acqua: è l'acqua che diventa sua. La lingua è una sola e non cambia mai (col regista):",
  "Il rosa non è una luce dentro l'acqua: è l'acqua che diventa sua. Pilastri: li seguo tutti; il 4 lo rovescio, perché il segnale più forte è la quiete. La lingua è una sola e non cambia mai (col regista):")
s("questo mezzo secondo è il seme che lo prepara.",
  "questo mezzo secondo è il seme che lo prepara.\n\n**Tre cartoline.** (1) Buio, e sul soffitto una rete di luce verde con dentro una macchia rosa. (2) Il canale del tunnel, mezzo chilometro di lampade rotte. (3) Lei intera e capovolta nello specchio, e sopra l'acqua nessuno.")
open(p, "w", encoding="utf-8").write(t)
print("ok", t.count("\n"), "righe", len(t.encode()), "byte")
