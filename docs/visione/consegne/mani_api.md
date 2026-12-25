# Le mani: come si usano (per le altre squadre)

Il corpo del giocatore è un nodo solo, `Corpo`, sotto `Player/Head/Camera3D`. Lavora da solo: tiene la lancia, la abbassa,
la stringe quando corri, dondola col peso dell'acqua. Voi chiedete solo quando una mano deve fare qualcosa di vostro.

```gdscript
var c := Corpo.di(player)          # null se il livello non ha il corpo: controllate sempre
var sin := c.mano(Corpo.SINISTRA)  # la nuda; Corpo.DESTRA è quella col guanto
sin.vai(dove, &"aperta", 0.35)     # va lì in 0,35 s e ci resta attaccata, anche se «dove» si muove
await sin.arrivata                 # il contatto: qui parte la vostra logica
sin.posa(&"pugno")                 # cambia solo le dita (ognuna parte un filo dopo l'altra)
sin.lascia(0.45)                   # torna lungo il corpo
```

`dove` è un `Node3D`, una `Transform3D` del mondo, una `Callable` che la restituisce, oppure (quarto argomento `true`) una
`Transform3D` rispetto alla camera.

## La cornice della mano
Uguale per le due mani: **origine nel polso, -Z verso le dita, +Y esce dal dorso**. `Corpo.base_mano(verso_le_dita, dorso)` la
costruisce. Per appoggiare il palmo a un muro con normale `n` nel punto `p`:
`Transform3D(Corpo.base_mano(Vector3.UP, n), p + n * 0.024 - Vector3.UP * 0.075)`: la mano è lunga 18 cm, il palmo sta 2,4 cm
sotto il polso.

Il braccio arriva a 52 cm dalla spalla; oltre, il busto si sporge da solo e nessuno lo vede. Le cose lontane più di 75 cm dagli
occhi però sembrano prese con un braccio di gomma: prima avvicinate il giocatore.

## Le pose
`riposo` `tesa` (sta per toccare) `aperta` (vetro, muro) `appoggio` `difesa` `pugno` `pinza` (rotelle, nastro, tessera) `foglio` (carta, foto)
`barra` (pioli, maniglie da 3-4 cm) `uncino` (dentro una maniglia) `indica` `lancia`. Una posa sono 21 gradi
(`scripts/player/mani_pose.gd`). Per un oggetto preciso ditemelo: `tools/blender/mani_presa.py` chiude le dita sul modello vero,
falange per falange, e niente ci entra dentro.

## La lancia
`c.lancia(Corpo.Lancia.APPESA)` mani libere; `UNA_MANO` bassa a destra; `MIRA`, `RIPOSO`, `CORSA`; `AUTO` ridà il comando al corpo.
Se la sinistra è impegnata la lancia va da sola in `UNA_MANO`. Il getto e la mira non cambiano mai.
A schermo la lancia è identica a prima, ma è disegnata più piccola e più vicina (0,68): chi attacca qualcosa a `view_model` ne tenga conto.

## Il segno (i puntini rosa al polso sinistro)
Dorme (0,04) e batte da solo quando lei si avvicina (`AcquaDiLei.distanza_lei`). In una scena:
`c.segno_vai(0.8, 0.2)` lo tiene; `c.segno_lampo(1.0, 0.5)` lampeggia e si spegne; `c.segno_batti()` un battito dal polso alle dita;
`c.segno_riposo()` lo ridà al corpo. Massimo 1,2. Non è una lampada.

## Il resto
- `c.paura = 0..1`: tremano le mani, mai la camera. `c.bagnato = 0..1`: pelle e guanto si bagnano.
- `c.attacca(camera)` e `c.stacca()`: le mani in un filmato con un'altra camera.
- Le mani stanno sul livello di rendering 2 come la lancia e hanno la profondità schiacciata (0,35): non bucano i muri. Le cose
  che tengono in mano devono avere lo stesso: `LanceRig.materiale_vicino(materiale)`.
- `Corpo.attivo = false` rimette tutto com'era nella 0.6.1.

## Gesti sugli oggetti (0.8.0)

`o.gesto = &"carta|maniglia|fischietto|specchio|fiocco|telo|paperella|volantino"` e `o.mano_su = nodo` (la cosa vera, se non è
figlia dell'Interactable): la mano la segue finché si muove. `interact()` parte al contatto, come sempre.

Volantino: `nodo.set_meta(&"asse", Vector3.RIGHT)` (asse di rotazione nel nodo, di serie Z) e `set_meta(&"raggio", 0.17)`.
A mano: `Corpo.di(p).scala.su_volantino(nodo, raggio, asse, da_solo)`; con `da_solo` le mani lasciano quando la ruota si
ferma, se no con `lascia_volantino()`. Funziona anche con i comandi spenti.

Paura: `Corpo.di(p).spavento(forza, secondi)`. Posa &"abbandonata" e `Corpo.di(p).guarda_dorso(0.5)` per la destra.

`telo`: la mano prende il bordo del telo (`mano_su`), lo alza di una spanna, si ferma, poi lo tira via. `interact()` arriva
alla presa; da lì il gesto dura 0,85 s (sale fino a 0,30, fermo fino a 0,53, via fino a 0,85): il telo lo anima chi ha la scena.

Il corpo che tradisce: `Corpo.di(p).tradisce.avvisa()`, `.scrolla()`, `.a_vuoto()`, `.smetti()`; di solito partono da soli.
