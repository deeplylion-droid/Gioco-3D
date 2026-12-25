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

# Ricette pronte per chi ha dell'acqua che scorre

`shaders/acqua_corrente.gdshader`: la stessa ottica delle vasche (rifrazione, riflessi, spessore, luce di lei, stati).

- **Canali dritti** (tunnel): `materials/acqua_canale.tres`, con `corrente` in m/s nel mondo (x, z).
- **Fondo di un tubo** (torre): `materials/acqua_bassa_veloce.tres`. Serve una striscia di mesh 2-6 cm sopra il fondo, con U di
  traverso e V lungo l'acqua; `uv_metri` dice quanti metri valgono 1 di U e 1 di V, `velocita` sono m/s (col segno).
- **Miccia:** `miccia` è la posizione della fascia di luce in metri lungo l'acqua (V in metri, oppure la distanza lungo
  `corrente` dall'origine del mondo). A 12 m/s: `mat.set_shader_parameter(&"miccia", partenza + 12.0 * t)`. Spenta: -100000.
- **`accesa`** 0-1: quanto il canale è di lei. **`cresta`** 0-2: schiuma sulle creste. **`fili`** 0-1: fili bianchi veloci.
- `corpo` (x, z, raggio, altezza): la gobba di chi nuota sotto.
- La mesh va fitta (un quadrato ogni 0,25 m circa) dove si vuole vedere la gobba; per il resto bastano due triangoli.
- Il materiale va messo nel riscaldamento degli shader della zona.

# Il vetro davanti alla camera (menu)

`distanza_vetro`, `pendenza` e `menisco` vanno messi uguali nel materiale di `underwater_post` e in quello del `WaterBody`. Con
`rifrazione_vetro` (di serie 1,333 come l'acqua vera; 1 = niente) sotto la linea tutto è più grande di un terzo a partire dal pelo: le cose
si spezzano sulla linea. Con `distanza_vetro` = 0 non cambia niente.
