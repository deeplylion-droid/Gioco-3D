# Il corpo del giocatore

`corpo_cc0.blend`: il corpo maschile di «Human Base Meshes» 1.4.1 di Blender Studio, licenza CC0
(https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip). Ha tre livelli di
scultura: unghie, nocche, tendini e pieghe delle mani sono suoi.

Come si rifanno le mani (un comando alla volta, tutti con `/home/user/tools/blender-venv/bin/python`; L è una cartella di lavoro):

1. `tools/blender/mani_modelli.py assets_src/corpo/corpo_cc0.blend L/mani.blend`: le due mani, lo scheletro, i pesi
2. `tools/blender/mani_cuoci.py L/mani.blend L/mappe`: posizione, cavità, occlusione
3. `tools/blender/mani_dipingi.py L/mani.blend L/mappe L/uscita [pelle,guanto]`: le texture
4. `tools/blender/mani_maniche.py L/mani.blend L/uscita`: le maniche simulate, le texture della cerata, i due GLB e `mani_completo.blend`
5. `tools/blender/mani_presa.py L/mani_completo.blend lancia godot/assets/models/corpo/pose_oggetti.json`: la presa sulla lancia

L'uscita va in `godot/assets/models/corpo/`. `mani_completo.blend` è il risultato con scheletri e pesi, per fare altre prese.
