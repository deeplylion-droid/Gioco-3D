# L'àncora in moto: velocità massima fase per fase, prima e dopo

`dondolo_ancora.gd` del collaudo (lavoro/griglia), con in più la velocità di ogni fase: da s 430, 12 punti del dondolo. Metri al secondo, dove la si può vedere. «Strappo»: il salto d'accelerazione più grande in un fotogramma (m/s²). Prima: lavoro/ottantuno 9596318f.

| Caso | | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | Strappo |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| corsa, occhi all'ancora | prima | 4.5 | 4.5 | 4.7 | 4.7 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 207.6 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| corsa, occhi avanti | prima | 4.0 | 4.4 | 4.7 | 4.7 | 4.4 | 3.9 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 10.8 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| passo, occhi all'ancora | prima | 4.1 | 4.1 | 4.1 | 4.2 | 4.1 | 3.9 | 3.8 | 3.8 | 3.9 | 4.0 | 4.0 | 4.1 | 8.5 |
|  | dopo | 2.8 | 2.9 | 2.8 | 2.6 | 2.5 | 2.4 | 2.4 | 2.5 | 2.6 | 2.5 | 2.5 | 2.7 | 0.2 |
| passo, occhi avanti | prima | 4.1 | 4.1 | 4.1 | 4.2 | 4.1 | 3.9 | 3.8 | 3.8 | 3.9 | 4.0 | 4.0 | 4.1 | 8.5 |
|  | dopo | 2.8 | 2.9 | 2.8 | 2.6 | 2.5 | 2.4 | 2.4 | 2.5 | 2.6 | 2.5 | 2.5 | 2.7 | 0.2 |
| corsa, sosta 8 s a 488, occhi all'ancora | prima | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 15.2 |
|  | dopo | 2.8 | 2.7 | 2.7 | 2.7 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 0.2 |
| corsa, sosta 8 s a 488, occhi avanti | prima | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 5.8 | 15.2 |
|  | dopo | 2.8 | 2.7 | 2.7 | 2.7 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 2.8 | 0.2 |
| corsa, sosta 8 s a 500, occhi all'ancora | prima | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 6.2 | 18.6 |
|  | dopo | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 0.2 |
| corsa, sosta 8 s a 500, occhi avanti | prima | 4.1 | 4.4 | 4.7 | 4.7 | 4.4 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 10.8 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| corsa, sosta 20 s a 507, occhi all'ancora | prima | 4.5 | 4.5 | 4.7 | 4.7 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 207.6 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| corsa, sosta 20 s a 507, occhi avanti | prima | 4.0 | 4.4 | 4.7 | 4.7 | 4.4 | 3.9 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 10.8 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| corsa, torna indietro da 498 a 480, occhi all'ancora | prima | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 11.4 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |
| corsa, torna indietro da 498 a 480, occhi avanti | prima | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 5.1 | 11.4 |
|  | dopo | 2.5 | 2.7 | 2.9 | 3.0 | 2.8 | 2.5 | 2.4 | 2.5 | 2.3 | 2.2 | 2.2 | 2.3 | 0.2 |

I 24 giri coi tasti veri (`finale_di_corsa.gd`), dopo: acqua ai piedi e filamento 24 su 24 a sinistra, a destra, con Q tenuto e marciando all'indietro. Prima, marciando all'indietro, il filamento partiva 7 volte su 24.
