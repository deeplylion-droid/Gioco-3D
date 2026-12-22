# Il crash del renderer finto nella CI (signal 11, «water_manager.gd:111»)

Ambienti-1, 22 dicembre. Lavoro tecnico chiesto dal coordinatore dopo la Build 50957206860 (passo 22, `test_menu`).

## Cosa si vede

Un test senza schermo (`godot --headless`) crolla con `signal 11` mentre si carica una scena a thread. Lo stack
GDScript indica `addons/acqua/scripts/water_manager.gd:111`, `RenderingServer.global_shader_parameter_set("water_time")`.
Il backtrace C++ di Godot 4.7.2 (eseguibile ufficiale, senza simboli) ha sempre
`[2] 3e9207b (main+3a9207b) - godot() [0x3e9207b]` e `[3] 4f7e67`.

È raro. Nelle Build della CI dal 20 novembre al 22 dicembre, compresi i primi tentativi di quelle rilanciate, c'è
un solo caso. `test_menu` in locale gira 50 volte su 50 senza crollare.

## La causa (sorgente di Godot 4.7.2)

- `water_manager.gd` non c'entra. Nel renderer finto (`servers/rendering/dummy`) `global_shader_parameter_set` è
  vuoto.
- Ogni chiamata al RenderingServer dal thread principale prima svuota la coda dei comandi messi dagli altri thread
  (`servers/server_wrap_mt_common.h`, `FUNC2`: `command_queue.flush_if_pending()`). `water_manager._process` è
  solo la prima chiamata del fotogramma, quindi esegue lui i comandi lasciati dal thread di caricamento.
- `3e9207b` è `RID_Alloc::get_or_null` senza lucchetto (`core/templates/rid_owner.h`): legge il puntatore del
  blocco e poi il validatore (il bit `0x80000000` è «in costruzione»).
- Il thread di caricamento alloca i RID sul suo thread (`FUNCRIDSPLIT`: `mesh_allocate`, `material_allocate`...),
  mentre il principale ne libera e ne cerca nella stessa tabella. Nel renderer finto le tabelle non sono protette:
  `RID_Owner<DummyMesh>`, `<DummyMultiMesh>`, `<DummyShader>`, `<DummyMaterial>`, senza `true`. Allocare e liberare
  insieme rompe la lista libera. Prima arrivano gli `ERROR: Attempting to initialize the wrong RID`, poi il crollo.
- Nel gioco vero questo non succede:
  - Forward+/Vulkan (`renderer_rd`) ha `RID_Owner<Mesh, true>`, `<Material, true>`, `<Shader, true>`,
    `<Texture, true>`;
  - anche OpenGL/Compatibility (`drivers/gles3`) li ha tutti con `true`.
  Il bug tocca solo l'headless, cioè la CI, non i giocatori.

## Le prove

La sonda è `godot/tests/sonde/corsa_rid.gd`, uno strumento a mano. Un thread crea mesh col RenderingServer; il
principale, a ogni fotogramma, le libera e cerca una mesh fissa.

- Headless: crolla 3 volte su 3 in pochi secondi, con gli stessi indirizzi della CI e migliaia di «wrong RID» prima.
- Vulkan (llvmpipe, xvfb): 3 volte su 3 nessun crollo, con circa 10 milioni di mesh create e liberate in 20 s.

In un progetto vuoto parte in pochi secondi anche con Vulkan. Il progetto del gioco, su llvmpipe, ci mette minuti.
Per esempio, con un `project.godot` minimo e lo script copiato accanto:

```
godot --headless --path <vuoto> --script res://corsa_rid.gd -- 20
xvfb-run -a godot --path <vuoto> --rendering-driver vulkan --resolution 320x200 --script res://corsa_rid.gd -- 20
```

Nel codice del gioco non c'è un rimedio vero:
- fermare le scritture dell'acqua non serve, perché la coda la svuota qualunque chiamata al RenderingServer,
  anche quelle del motore a ogni fotogramma;
- caricare senza thread in headless toglierebbe alla CI la prova del caricamento a thread.

## Il rimedio nella CI: l'involucro di godot

`tools/ci/godot_involucro.sh`: la Build del gioco lo mette in `$HOME/godot-involucro/godot`, davanti al godot vero
nel PATH. Regole decise dal coordinatore il 22 dicembre:

- rilancia solo se nell'uscita ci sono tutte e due le righe della firma:
  - `Engine version: Godot Engine v4.7.2.stable.official (ed1daf0bf...`
  - `[2] 3e9207b (main+3a9207b) - godot() [0x3e9207b]`
- solo esecuzioni `--headless`; le altre passano diritte con `exec`;
- un solo rilancio, con un `::warning::` che dice il passo (`GITHUB_ACTION`), il comando e la riga della firma;
- ogni altra uscita resta com'è, compreso il codice d'uscita; stdout e stderr restano separati.

La prova è `tools/ci/prove/involucro/prova_involucro.sh`, con un godot finto, e gira nella CI a ogni Build.

## Quando si cambia Godot

Con un'altra versione l'involucro non rilancia più niente: la firma della versione non c'è. Un crollo così torna
rosso, come prima.

Per riconoscerlo di nuovo:
1. Lancia la sonda in headless con la versione nuova. Se crolla ancora, prendi la riga `[2] ...` del backtrace e la
   riga `Engine version:`.
2. Aggiorna `FIRMA_VERSIONE` e `FIRMA_PUNTO` nell'involucro e le stesse righe in
   `tools/ci/prove/involucro/godot_finto.sh`.
3. Se la sonda non crolla più, Godot ha protetto le tabelle del renderer finto: togli l'involucro dalla Build.
