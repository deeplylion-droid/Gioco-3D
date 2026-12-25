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

- Headless: crolla quasi sempre in pochi secondi, con migliaia di «wrong RID» prima. Il punto del crollo cambia da
  un giro all'altro. A volte è lo stesso della CI (`[2] 3e9207b`, la ricerca). Altre volte è `[2] 3e91384`, cioè
  `RID_Alloc::free`: scrive il validatore `0xffffffff` e mette l'indice nella lista libera. È lo stesso bug, dal lato
  del rilascio. Nella CI si è visto solo `3e9207b`; l'involucro riconosce tutti e due (decisione del coordinatore, 22
  dicembre), sempre insieme alla riga della versione.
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

- rilancia solo se su stderr ci sono tutte e due le righe della firma:
  - `Engine version: Godot Engine v4.7.2.stable.official (ed1daf0bf...`
  - `[2] 3e9207b (main+3a9207b) - godot() [0x3e9207b]` (la ricerca) oppure
    `[2] 3e91384 (main+3a91384) - godot() [0x3e91384]` (il rilascio) oppure un indirizzo fra `3e18780` e `3e18a3f`
    (`RendererDummy::Utilities::free`, dal 25 dicembre: liberando un nodo cerca il suo RID in ogni magazzino con
    `RID_Owner::owns`, che è la stessa ricerca senza lucchetto; vista in CI a `3e1888d`, CI 51807953577, gruppo 11).
    Al posto di `godot()` Godot scrive il percorso con cui è stato lanciato: dall'involucro
    `/home/runner/godot-bin/godot()`. La firma non guarda il percorso. Nel primo push lo guardava, e in CI non
    avrebbe mai riconosciuto il crash; l'ha trovato la prova con la sonda vera passata dall'involucro.
- solo esecuzioni `--headless`; le altre passano diritte con `exec`;
- un solo rilancio, con un `::warning::` che dice il passo (`GITHUB_ACTION`), il comando e la riga della firma;
- ogni altra uscita resta com'è, compreso il codice d'uscita; stdout va diretto, senza pipe (dopo la Build 51039577674, dove un load() aveva superato i 5 ms), e di stderr, che resta stderr, si tiene una copia per cercare la firma.

La prova è `tools/ci/prove/involucro/prova_involucro.sh`, con un godot finto, e gira nella CI a ogni Build.

## Altri due volti dello stesso bug (25 dicembre)

La lista libera rotta rovina il mucchio della memoria, e il crollo arriva anche altrove. Visti nelle CI della 0.8.0:

- `double free or corruption (!prev)`, uscita 134, mentre Godot **si chiude**, a prova già verde (posizionamento, parte 3; prima anche la parte 2);
- `malloc(): unaligned tcache chunk detected`, uscita 134, durante il caricamento da «Continua» (`test_strada_080`, una volta su tre).

Regole aggiunte all'involucro (coordinatore), sempre solo con `--headless` e solo con questa versione di Godot:

- se la prova aveva già un risultato verde, vale quello, con un `::warning::`. Lo dice `tests/run.gd`: quando comincia a chiudersi, con la riga
  RISULTATO verde e nessun controllo caduto, scrive su stderr `PROVA FINITA: verde`;
- se la libreria C si accorge del mucchio rotto a metà prova, un rilancio solo, con un `::warning::`;
- se prima del `signal 11` Godot ha scritto che la tabella dei RID è rotta (`Initializing already initialized RID` o `Attempting to
  initialize the wrong RID`, da `rid_owner.h`), un rilancio solo, dovunque sia crollato: quegli errori li dà solo questa corsa. Visto nella
  CI 51857592445, gruppo 5 (`test_quinte_ripartenza`): gli errori mentre il principale costruiva il deposito dei premi, e il crollo dopo, a
  `3e17b8a`, in un thread del caricamento;
- un `signal 11` a un altro indirizzo, a prova non finita e senza quegli errori, resta rosso: può essere una chiamata su un oggetto liberato
  (`chiamate_su_oggetti_liberati.md`), che nel gioco vero crolla davvero.

## Quando si cambia Godot

Con un'altra versione l'involucro non rilancia più niente: la firma della versione non c'è. Un crollo così torna
rosso, come prima.

Per riconoscerlo di nuovo:
1. Lancia la sonda in headless con la versione nuova. Se crolla ancora, prendi la riga `[2] ...` del backtrace e la
   riga `Engine version:`.
2. Aggiorna `FIRMA_VERSIONE` e `FIRMA_PUNTO` nell'involucro e le stesse righe in
   `tools/ci/prove/involucro/godot_finto.sh`.
3. Se la sonda non crolla più, Godot ha protetto le tabelle del renderer finto: togli l'involucro dalla Build.
