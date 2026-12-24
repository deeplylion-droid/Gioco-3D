#!/usr/bin/env python3
"""Sceglie le viste della griglia dalla strada registrata (godot/tests/griglia/registra_strada.gd) e scrive
docs/griglia/viste.json. Le viste NON si cambiano fra una build e l'altra, se no il prima e dopo non vale: se una zona
cambia pianta se ne aggiungono di nuove con un altro nome.
Uso: python3 tools/griglia/fai_viste.py docs/griglia/strada_061.txt"""
import json, sys
R = [[float(x) for x in l.split()] for l in open(sys.argv[1]) if l.strip()]
V = {}
def m(nome, zona, carica, stato, x, y, z, yaw, cart=False, **k):
    V[nome] = dict(zona=zona, carica=carica, stato=stato, pos=[x, y, z], yaw=yaw, **({"cartolina": True} if cart else {}), **k)
def righe(zona, carica, stato, quali, cart, pref=None):
    for i, n in enumerate(quali):
        x, y, z, yaw = R[n - 1]
        m("%s_%02d" % (pref or zona, i + 1), zona, carica, stato, x, y, z, yaw, n == cart)
righe("interni", "interni", "viva", [1, 2, 3, 4, 5, 6, 7, 8, 9], 1)
righe("sala", "sala", "viva", [11, 12], 0)
m("sala_ingresso", "sala", "sala", "viva", 0, 1.6, 18.6, 0, True, pitch=-3)      # la stessa di luce, cartoline.json
for i, (x, z, yaw) in enumerate([(-9, 13, -40), (9, 13, 40), (-17, 6, -60), (-10, -12, -120), (10, -12, 120)]):
    m("sala_%02d" % (i + 3), "sala", "sala", "viva", x, 1.6, z, yaw)
m("sala_ingresso_lampo", "sala", "sala", "lampo", 0, 1.6, 18.6, 0, pitch=-3)
m("piscina_bordo", "piscina", "sala", "viva", 0, 1.6, 9.5, 0, True, pitch=-15)
m("piscina_lato", "piscina", "sala", "viva", -8, 1.6, 0, -90, pitch=-15)
m("piscina_fondo", "piscina", "sala", "viva", 0, -0.6, 3.25, 4)
righe("pompe", "tecnici", "viva", [16, 18, 20, 22, 24, 26, 28, 30], 26)
m("pompe_morta_1", "pompe", "tecnici", "morta", *R[25]); m("pompe_morta_2", "pompe", "tecnici", "morta", *R[28])
righe("raccordo", "tecnici", "morta", [32, 34, 36, 38, 40, 124, 126, 128, 130], 126)
righe("raccordo", "risalita", "morta", [42, 44, 46, 49, 52, 56, 60], 49, "corridoio")
righe("fiume", "risalita", "morta", [62, 66, 71, 77, 83, 89, 95, 101, 106], 71)
righe("infermeria", "risalita", "morta", [110, 111, 112, 113, 114], 112)
righe("pozze", "risalita", "morta", [115, 116, 117, 118], 116)
righe("infermeria", "risalita", "morta", [119, 121], 0, "scala")
righe("sala_buio", "acquari", "morta", [133, 135, 137, 139, 141, 143], 0)
m("sala_buio_ingresso", "sala_buio", "sala", "morta", 0, 1.6, 18.6, 0, True, pitch=-3)
m("sala_buio_ovest", "sala_buio", "sala", "morta", -17, 1.6, 6, -60)
righe("acquari", "acquari", "morta", [145, 147, 149, 152, 154, 155], 154)
B = lambda x, y, z: (x, z, -y)       # dalle coordinate di Blender dei dati
import math
def verso(nome, zona, carica, da, a, cart=False, pitch=-8, **k):
    p, q = B(*da), B(*a)
    m(nome, zona, carica, "morta", round(p[0], 2), round(p[1], 2), round(p[2], 2), round(math.degrees(math.atan2(-(q[0] - p[0]), -(q[2] - p[2])))), cart, pitch=pitch, **k)
T = [((22.4, 15, 1.6), (30, 18, 0)), ((37.5, 19, -1.4), (38.4, 16.1, -3)), ((35, 8.5, -4.4), (32.1, 7.6, -6)), ((24.6, 11, -7.4), (23.5, 13.9, -9)),
     ((27, 21.4, -10.4), (29.9, 22.5, -12)), ((37.4, 19, -13.4), (38.5, 16.1, -15)), ((37.9, 14.8, -18.4), (31, 15, -20))]
for i, (a, b) in enumerate(T): verso("torre_%02d" % (i + 1), "torre", "torre", a, b, i == 0, -20 if i == 0 else -10)
I = [((51.4, 15, -21.0), (55, 16.4, -21)), ((57.6, 17.7, -22.6), (60.5, 21, -23)), ((64, 28.6, -24), (66.5, 25, -24)), ((71.6, 16.7, -26.0), (70.5, 11, -27)),
     ((69.5, 5, -27), (66.5, 3.6, -27.5)), ((60.4, 8.5, -30.7), (50.8, 6.5, -32)), ((48.6, 6.5, -32.4), (42.5, 4, -32.4)), ((44, 4.4, -32.4), (51, 7.5, -32.4))]
for i, (a, b) in enumerate(I): verso("condotte_%02d" % (i + 1), "condotte", "inseguimento", a, b, i == 2, -5)
for i, s in enumerate([4, 40, 90, 125, 160, 199, 262, 330, 400, 476, 538]):
    V["tunnel_%02d" % (i + 1)] = dict(zona="tunnel", carica="sottomarino", stato="morta", s=s, lato=[-1, 1][i % 2], yaw=0, **({"cartolina": True} if s == 40 else {}))
# al confine con una parte che nel giro non è caricata: si fotografa, ma non si giudica (griglia.py la salta)
for n in ["interni_09"]: V[n]["confine"] = True
json.dump(V, open("docs/griglia/viste.json", "w"), indent=0, ensure_ascii=False)
from collections import Counter
print(len(V), Counter(v["carica"] for v in V.values()))
