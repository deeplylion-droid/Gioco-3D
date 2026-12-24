#!/usr/bin/env python3
"""Scrive godot/assets/lei/specchi.json: la nave come la vede lei. Le coordinate sono quelle vere della sala principale
(controllale con godot/tools/mente/elenca_specchi.gd). Le zone costruite dal codice aggiungono i loro con Lei.specchio()."""
import json, math, os
QUI = os.path.dirname(os.path.abspath(__file__))
S = []
def specchio(id, zona, tipo, posto, vicini=None, ripari=()):
    S.append(dict(id=id, zona=zona, tipo=tipo, posto=posto, vicini=vicini or {}, ripari=[list(r) for r in ripari]))
# Sala al buio: la VascaArrivo (7x10 m, centro -12.5, 2), un'uscita per lato 2,4 m dentro il bordo; la strada le passa a ovest
P = -0.22
ovest = [(-18.2, 0.0, z) for z in (-4.0, -1.0, 2.0, 5.0, 8.0, 11.0)]
nord = [(x, 0.0, 9.6) for x in (-16.0, -12.5, -9.0)]
est = [(-6.8, 0.0, z) for z in (-1.0, 2.0, 5.0)]
sud = [(x, 0.0, -4.6) for x in (-16.0, -9.0)]
tutti = ovest + nord + est + sud
specchio("sala_est", "sala", "intera", [-11.4, P, 2.0], {"sala_ovest": 2.2, "sala_sud": 2.8, "sala_nord": 2.8}, tutti)
specchio("sala_ovest", "sala", "intera", [-13.6, P, 2.0], {"sala_nord": 2.8, "sala_sud": 2.8}, tutti)
specchio("sala_nord", "sala", "intera", [-12.5, P, 4.6], {}, tutti)
specchio("sala_sud", "sala", "intera", [-12.5, P, -0.6], {"sala_fossa": 8.0}, tutti)
specchio("sala_fossa", "sala", "solo_luce", [-13.5, 0.3, -7.0], {"sala_bimbi1": 2.8})
specchio("sala_bimbi1", "sala", "solo_luce", [-12.6, 0.3, -9.6], {"sala_bimbi2": 9.1})
specchio("sala_bimbi2", "sala", "solo_luce", [-9.6, 0.2, -18.2])
out = os.path.join(QUI, "..", "..", "godot", "assets", "lei", "specchi.json")
json.dump({"_nota": "La nave come la vede lei: posto (mondo), tipo (intera, mano, vetro, solo_luce), vicini in metri di tubo (negativo: grata, di lì non passa), ripari. Scritto da tools/mente/specchi.py.", "specchi": S}, open(out, "w"), ensure_ascii=False, indent=1)
print(len(S), "specchi")
