#!/usr/bin/env python3
"""Le schede di luce di tutte le zone in una tabella sola: si cambia qui e si rilancia (python3 tools/luce/schede.py).
Scrive godot/scripts/luce/schede/<zona>_<stato>.tres. Una squadra può anche aprire le sue schede nell'editor: quelle che non
sono in tabella non si toccano."""
import os
QUI = os.path.join(os.path.dirname(__file__), "../../godot/scripts/luce/schede")
C, L, B, N = 0, 1, 2, 3
# zona_stato: classe, alto, basso, energia, esposizione, contrasto, nebbia, fuoco, sfuma[, {guadagni per ruolo, grado della LUT}]
SCHEDE = {
    "interni_viva": (L, (.12, .17, .20), (.05, .025, .03), .6, .9, 1.08, .006, 14, 10, {"contro": .9, "chiave": 1.35}),
    "interni_festa": (C, (.30, .36, .38), (.12, .10, .10), 1.0, 1.3, 1.05, .006, 20, 14),
    "interni_morta": (B, (.07, .11, .15), (.05, .015, .02), .7, 1.3, 1.05, .008, 14, 10),
    "lavapiedi_viva": (L, (.10, .15, .17), (.04, .025, .03), .4, 1.0, 1.15, .006, 14, 10),       # una luce sola, dietro il tornello
    "sala_viva": (L, (.10, .16, .24), (.03, .02, .04), .2, .95, 1.22, .003, 45, 25),
    "sala_festa": (C, (.30, .36, .42), (.12, .10, .10), 1.0, 1.3, 1.05, .005, 45, 25),
    "sala_morta": (B, (.07, .12, .20), (.045, .012, .02), .25, .95, 1.22, .004, 45, 25),
    "sala_nera": (N, (.015, .025, .04), (.01, .005, .01), .3, 1.0, 1.05, .006, 45, 25),
    "tecnici_viva": (B, (.08, .14, .18), (.03, .02, .025), .8, 1.35, 1.05, .006, 18, 12),
    "tecnici_festa": (C, (.34, .38, .38), (.14, .12, .10), 1.0, 1.35, 1.05, .004, 30, 15),
    "tecnici_morta": (B, (.06, .10, .13), (.055, .015, .025), .8, 1.4, 1.05, .007, 18, 12),
    "tecnici_nera": (N, (.01, .015, .02), (.01, .005, .008), .5, 1.0, 1.05, .006, 18, 12),
    # Zone della 0.8.0: punto di partenza, da tarare sugli scatti. Un colore (il riempimento, scarso), un buio, un punto solo.
    "rapide_viva": (L, (.20, .12, .10), (.05, .03, .06), .25, 1.0, 1.18, .003, 30, 20, {"grado": "rapide_tramonto"}),        # tramonto finto: arancio dei fondali
    "rapide_notte_viva": (B, (.06, .09, .17), (.03, .015, .03), .22, 1.0, 1.18, .004, 25, 18, {"grado": "rapide_notte"}),
    "rapide_gola_viva": (B, (.03, .06, .08), (.06, .015, .04), .2, 1.05, 1.18, .006, 18, 12, {"grado": "rapide_notte"}),
    "camerini_viva": (C, (.17, .12, .08), (.05, .03, .02), .3, 1.0, 1.1, .002, 14, 10, {"grado": "camerini"}),         # riparo: le lampadine dello specchio
    "teatro_viva": (B, (.06, .06, .10), (.06, .025, .025), .16, 1.0, 1.15, .005, 30, 20, {"grado": "show", "senza_nebbia": 4.0}),
    "vasca_viva": (B, (.03, .07, .09), (.05, .015, .035), .2, 1.0, 1.22, .005, 40, 25, {"grado": "show"}),         # un faro solo, su di lei
    "deposito_viva": (B, (.06, .06, .10), (.05, .025, .03), .2, 1.0, 1.2, .005, 16, 12, {"grado": "deposito", "senza_nebbia": 4.0}),
    "stazione_viva": (B, (.03, .06, .07), (.05, .035, .015), .2, 1.05, 1.18, .005, 22, 14, {"grado": "stazione"}),     # la lanterna gialla per terra
    "torre_viva": (L, (.07, .11, .17), (.02, .04, .03), .25, 1.0, 1.2, .003, 40, 25, {"grado": "torre_scarichi"}),
}


def main():
    os.makedirs(QUI, exist_ok=True)
    for nome, (cl, al, ba, en, es, co, ne, fu, sf, *gu) in SCHEDE.items():
        with open(os.path.join(QUI, nome + ".tres"), "w") as f:
            f.write('[gd_resource type="Resource" script_class="SchedaLuce" format=3]\n\n'
                    '[ext_resource type="Script" path="res://scripts/luce/scheda_luce.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n'
                    "classe = %d\nalto = Color(%g, %g, %g, 1)\nbasso = Color(%g, %g, %g, 1)\nenergia = %g\nesposizione = %g\ncontrasto = %g\n"
                    "nebbia = %g\nfuoco = %g\nfuoco_sfuma = %g\n" % (cl, *al, *ba, en, es, co, ne, fu, sf)
                    + "".join("%s = %s\n" % (k, '&"%s"' % v if isinstance(v, str) else "%g" % v) for g in gu for k, v in g.items()))
    print(len(SCHEDE), "schede")


if __name__ == "__main__":
    main()
