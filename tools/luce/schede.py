#!/usr/bin/env python3
"""Le schede di luce di tutte le zone in una tabella sola: si cambia qui e si rilancia (python3 tools/luce/schede.py).
Scrive godot/scripts/luce/schede/<zona>_<stato>.tres. Una squadra può anche aprire le sue schede nell'editor: quelle che non
sono in tabella non si toccano."""
import os
QUI = os.path.join(os.path.dirname(__file__), "../../godot/scripts/luce/schede")
C, L, B, N = 0, 1, 2, 3
# zona_stato: classe, alto, basso, energia, esposizione, contrasto, nebbia, fuoco, sfuma[, {guadagni per ruolo}]
SCHEDE = {
    "interni_viva": (L, (.12, .17, .20), (.05, .025, .03), .6, 1.12, 1.08, .006, 14, 10, {"contro": .9, "chiave": 1.35}),
    "interni_festa": (C, (.30, .36, .38), (.12, .10, .10), 1.0, 1.3, 1.05, .006, 20, 14),
    "interni_morta": (B, (.07, .11, .15), (.05, .015, .02), .7, 1.3, 1.05, .008, 14, 10),
    "sala_viva": (L, (.10, .16, .24), (.03, .02, .04), .2, .95, 1.22, .003, 45, 25),
    "sala_festa": (C, (.30, .36, .42), (.12, .10, .10), 1.0, 1.3, 1.05, .005, 45, 25),
    "sala_morta": (B, (.07, .12, .20), (.045, .012, .02), .25, .95, 1.22, .004, 45, 25),
    "sala_nera": (N, (.015, .025, .04), (.01, .005, .01), .3, 1.0, 1.05, .006, 45, 25),
    "tecnici_viva": (B, (.08, .14, .18), (.03, .02, .025), .8, 1.35, 1.05, .006, 18, 12),
    "tecnici_festa": (C, (.34, .38, .38), (.14, .12, .10), 1.0, 1.35, 1.05, .004, 30, 15),
    "tecnici_morta": (B, (.06, .10, .13), (.055, .015, .025), .8, 1.4, 1.05, .007, 18, 12),
    "tecnici_nera": (N, (.01, .015, .02), (.01, .005, .008), .5, 1.0, 1.05, .006, 18, 12),
}


def main():
    os.makedirs(QUI, exist_ok=True)
    for nome, (cl, al, ba, en, es, co, ne, fu, sf, *gu) in SCHEDE.items():
        with open(os.path.join(QUI, nome + ".tres"), "w") as f:
            f.write('[gd_resource type="Resource" script_class="SchedaLuce" format=3]\n\n'
                    '[ext_resource type="Script" path="res://scripts/luce/scheda_luce.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n'
                    "classe = %d\nalto = Color(%g, %g, %g, 1)\nbasso = Color(%g, %g, %g, 1)\nenergia = %g\nesposizione = %g\ncontrasto = %g\n"
                    "nebbia = %g\nfuoco = %g\nfuoco_sfuma = %g\n" % (cl, *al, *ba, en, es, co, ne, fu, sf)
                    + "".join("%s = %g\n" % q for g in gu for q in g.items()))
    print(len(SCHEDE), "schede")


if __name__ == "__main__":
    main()
