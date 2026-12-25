# Innesti: aggiungere qualcosa alla zona di un altro

Nessuno modifica la scena di un'altra squadra. Si lascia qui un file e la zona lo monta da sola:

`innesti/<zona>/<ordine>_<squadra>_<cosa>.tscn`, per esempio `innesti/sala/20_luce_fari.tscn`

- **Zone:** `menu`, `spot`, `sala`, `interni`, `tecnici`, `fiume`, `infermeria`, `pozze`, `torre`, `condotte`, `tunnel`. Una zona nuova si
  aggiunge a `Innesti.ZONE` (`scripts/zone/innesti.gd`) e chiama `Innesti.monta(self, &"nome")` alla fine della costruzione (o `Innesti.monta_dopo` nel `_ready`).
- **Ordine:** due cifre. 10 materiali e acqua, 20 luce e atmosfera, 30 oggetti, 40 personaggi, 50 regia. Chi serve a un altro viene prima.
- **Posizione:** le coordinate della radice della zona. Nella sala sono quelle del mondo.
- **I nodi della zona:** `get_parent()` è la zona, già costruita. Cerca con `get_node_or_null` e, se non c'è, non fare niente: chi possiede la
  zona può cambiarla.
- La morte ricarica la sala: l'innesto rinasce con lei. Lo stato da ricordare va in `GameState`, come per tutti.
- Le zone dopo la sala si costruiscono mentre si gioca, un innesto per fotogramma: il tuo `_ready` deve stare sotto gli 8 ms.
- Un materiale fatto da codice lascia un campione in `riscaldamento/<squadra>/` (`riscaldamento/LEGGIMI.md`).

Per capire chi rompe qualcosa: `godot --path godot -- --senza-innesti=20_luce_fari` (più nomi con la virgola, `tutti` li spegne tutti).
