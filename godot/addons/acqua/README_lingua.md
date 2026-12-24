# La lingua dell'acqua: cosa chiamare

Un solo punto d'ingresso, `LinguaAcqua` (`scripts/lingua_acqua.gd`, figlio dell'autoload `WaterManager`). Cinque stati:

| Stato | Quando | Cosa fa l'acqua |
|---|---|---|
| `CALMA` | lei non c'è | onde vere, lampade riflesse a pezzi, il pelo pende con la nave |
| `CE` | è là sotto | chiazza di vetro di 1,7 m che la segue, un anello ogni 2,4 s che si chiude |
| `ARRIVA` | i primi 3,0 s dell'avviso | chiazza a 3,4 m, anelli che si chiudono di fila, gobba di 5 cm |
| `SPECCHIO` | gli ultimi 0,5 s | tutto fermo: le lampade riflesse sono intere |
| `ESCE` | si rompe | anelli che si aprono, 3 s |

```gdscript
LinguaAcqua.segno(LinguaAcqua.Stato.ARRIVA, punto)       # punto: dov'è lei nel mondo (la sua luce)
LinguaAcqua.segno(LinguaAcqua.Stato.ARRIVA, punto, pelo) # pelo: la quota dell'acqua, dove non c'è una WaterBody (canali)
LinguaAcqua.sposta(punto)                                # anche a ogni fotogramma
LinguaAcqua.segno(LinguaAcqua.Stato.CALMA)               # finito: l'acqua ricomincia a leggere da sé
WaterManager.lingua.stato_cambiato.connect(...)          # (stato, punto): audio, regia, galleggianti
LinguaAcqua.quiete_a(punto)                              # 0-1, quanto l'acqua è ferma lì
```

- **Se nessuno chiama `segno()`**, l'acqua legge da sola la fase degli specchi `AcquaDiLei` che ci sono oggi. Funziona già.
- **Dopo la prima chiamata comanda chi chiama**, finché non dice `CALMA`: chiamare `CALMA` è obbligatorio, anche quando
  l'avviso si annulla o la zona viene tolta.
- Lo stato non cambia i tempi dell'avviso (3,5 s): `SPECCHIO` dura quanto dice chi chiama, di regola 0,5 s.
- La luce di lei: `WaterManager.lingua.registra_luce(luce)` quando è sott'acqua, `lascia_luce(luce)` quando esce. Per
  `AcquaDiLei` è automatico; per luci di altri (fossa, tunnel) la chiama chi le crea.
- Regola: mai acqua ferma senza di lei, mai un'uscita senza `SPECCHIO`. Un'eccezione sola e il giocatore non ci crede più.
- Interruttore: `LinguaAcqua.attiva = false`.

`WaterManager.rifai_riflessi()` va chiamata quando cambiano le luci di una stanza (al risveglio e al blackout è già
collegata): l'acqua non riflette più lampade spente.
