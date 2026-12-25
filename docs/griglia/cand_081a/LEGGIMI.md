# Collaudo della 0.8.1a (03d86376), 25 dicembre 2026

Esito: nessun difetto del gioco che blocca. La CI 51792920105 ha il gruppo 5 rosso per un falso rosso del test (vedi sotto).

| Prova | Come | Esito |
|---|---|---|
| Àncora da ferma e in corsa | `dondolo_ancora.gd`, `ancora_in_moto.gd` | moto continuo, al massimo 3 m/s (4 dopo una sosta di 8 s a s 500), nessuna sosta agli estremi; colpo con lui a s 507-508; catena attaccata in ogni posa vista |
| Fuga coi tasti veri | `finale_di_corsa.gd`, senza schermo | sinistra 24/24, destra 24/24, Q tenuto 24/24, marcia indietro 24/24 |
| Filamento | scatti | da destra si vede bene; da sinistra (alto e basso) sopra la lancia, in parte coperto |
| «Continua» e rinascita | `appena_aperto.gd`, senza schermo | sala al buio, rapide, torre, tunnel, deposito: a schermo aperto è tutto al suo posto |
| Sala in partita nuova, a pezzi e intera | `sala_a_pezzi.gd` | cambiano solo gocce, porte che respirano e un lettore audio che si sposta da solo |
| Risveglio, 24,5 s | scatti, preset basso | uguale alla 0.8.0 |

Gli scatti dell'àncora e del filamento sono schiariti per leggerli, quelli in corsa sono fatti col giocatore mosso a mano.

Falso rosso: `test_ripartenza_identica` mette in ordine alfabetico i pezzi senza nome. Il gommone che galleggia sposta due pezzi di 5 cm, l'ordine cambia e il test confronta fra loro due pezzi diversi.

Non visto a occhio: la ripartenza. Due tentativi di scatto nel tunnel (15 e 19 minuti, llvmpipe) non sono arrivati al primo fotogramma aperto.
