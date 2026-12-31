# Strumenti del collaudo dal blackout al finale (0.9.0)

| File | Che cosa fa |
|---|---|
| `fine_strada.gd` | la strada intera di `test_strada_080.gd` guardata dagli occhi di chi gioca, uno scatto ogni tot secondi (`fine_guarda.gd` disegna e segna chi compare o sparisce) |
| `fine_ripartenze.gd` | ogni partenza e ogni checkpoint: «Continua», una morte, la ripartenza; quando si vede, quando ci sono i comandi, dove si è |
| `fine_aria.gd` | l'ambiente (cielo, nebbia, tonalità) dopo «Continua» e dopo una morte: deve essere lo stesso |
| `fine_sala.gd`, `fine_vivo.gd`, `fine_zona.gd` | sala, lei e zone coi materiali veri |
| `fine_geometria.gd` | la geometria di una zona, senza schermo |
| `../regole_guarda.gd`, `../regole_strada_guardata.gd`, `../regole_suoni.py` | i film e i suoni di confronto con la 0.6.1 |

Con gli scatti «svelti» i materiali sono semplificati: buoni per vedere che cosa c'è e dove, non per giudicare il buio.
