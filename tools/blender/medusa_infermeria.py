"""Animazioni di lei per l'infermeria e le pozze (squadra infermeria, 24 dicembre): la morte «La visita» e i gesti della
mano nelle pozze. Stessa macchina di medusa_inseguimento.py (medusa.glb non cambia); la libreria Godot la fa
godot/tools/medusa_inseguimento_libreria.gd con questi argomenti:
  godot --headless --path godot --script res://tools/medusa_inseguimento_libreria.gd -- infermeria.json \
      res://assets/models/medusa/medusa_infermeria.res
In gioco: "infermeria/<nome>" (LibreriaInfermeria.aggiungi).

  visita (4,9 s; comincia a 1,4 s della scena): sotto le pozze, gli occhi del giocatore stanno a VISO m davanti
    all'occhio di lei (CAM, scritto nel json). Da sotto sale la mano destra, l'indice ti prende il mento (1,3-2,0), la mano
    scende e lei ti guarda, la testa si piega di 12 gradi (2,0-3,3); la mano torna su di fianco al tuo occhio sinistro (il
    pollice davanti all'occhio è un'ombra sullo schermo, MorteVisita) e lei si piega dall'altra parte (3,3-4,1); la pelle
    cede un poco (4,1-4,6), poi la fauce tutta insieme mentre ti viene addosso (4,6-4,9).
  pozza_tasta (3,2 s): la mano appena sbattuta tasta a sinistra, poi a destra, si ferma, ascolta.
  pozza_sandali (5,0 s): trova due sandaletti a SANDALI, li gira punta contro punta, dà due colpetti, li lascia.
  pozza_applaude (3,5 s): le due mani fuori dalla pozza battono tre volte, lente (0,55, 1,50, 2,45 s).
  pozza_offre (ciclo 3,0 s): la mano col palmo in su, sul bordo, che aspetta.
  pozza_offre_chiude (1,4 s): si chiude piano sul niente e torna sotto.
  pozza_offre_scatto (0,9 s): scatta di lato e sbatte dove eri.

Uso: flock -o /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_infermeria.py \
         [--solo nome,nome] [--occhi t,t,...: la visita dagli occhi del giocatore] [--viste nome:t,t  la mano dalla passerella]"""
import json
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
import medusa_inseguimento as M  # noqa: E402
from medusa_inseguimento import (applica, base, busto, campiona, chiavi, dita_piatte, liscio, testa)  # noqa: E402

M.USCITA = os.path.join(M.BUILD, 'infermeria.json')
VISO = 1.05
FAUCE_VISO = 0.62
T_VISITA = 4.9
PIEGA = 12.0


def _corpo_visita(arm, C, Z):
    ins = campiona(C, 'insegue', 0.0)
    applica(arm, base(C, ins, campiona(C, 'fluttua', 0.4), campiona(C, 'statua', 0.0, False)))
    Z.leggi()


_OCCHIO = None


def occhio0(arm, C, Z):
    """L'occhio nella posa ferma: da qui si misura dove sta il giocatore."""
    global _OCCHIO
    if _OCCHIO is None:
        _corpo_visita(arm, C, Z)
        busto(arm, avanti=5)
        testa(arm, su=0)
        Z.segui()
        _OCCHIO = arm.matrix_world @ arm.pose.bones['occhio'].head
        print('VISITA occhio', [round(x, 3) for x in _OCCHIO], flush=True)
    return _OCCHIO


def cam(arm, C, Z):
    return occhio0(arm, C, Z) + Vector((0, -VISO, 0.02))


def fauce_visita(t):
    return chiavi(t, [(4.10, 0.0), (4.25, 0.07), (4.35, 0.07), (4.45, 0.17), (4.52, 0.17), (4.60, 0.30), (4.74, 1.0), (4.9, 1.05)])


def pose_visita(arm, C, Z, t):
    P = cam(arm, C, Z)
    _corpo_visita(arm, C, Z)
    # il respiro, e l'affondo finale verso il viso
    af = liscio(0.0, 1.0, 4.58, 4.80, t)
    M.sposta(arm, (0.012 * math.sin(t * 1.3), -(VISO - FAUCE_VISO) * af, 0.02 * math.sin(t * 1.7) + 0.03 * af))
    piega = chiavi(t, [(0, 0), (2.3, 0.0), (3.0, PIEGA), (3.45, PIEGA), (3.95, -PIEGA), (4.5, -PIEGA), (4.75, 0.0)])
    busto(arm, avanti=5 + 6 * af, lato=piega * 0.15)
    testa(arm, su=-1.0 * (1 - af) + 6 * af, piega=piega, collo=0.35)
    # la mano destra (alla sinistra di chi guarda): il polso nel mondo del modello
    # sotto, fuori vista -> l'indice sotto il mento -> giù -> di fianco all'occhio sinistro -> via
    giu = P + Vector((-0.12, 0.34, -0.75))
    mento = P + Vector((-0.035, 0.285, -0.262))
    riposo = P + Vector((-0.30, 0.42, -0.62))
    fianco = P + Vector((-0.33, 0.24, -0.14))
    via = P + Vector((-0.42, 0.30, -0.25))
    pol = Vector(chiavi(t, [(0.0, tuple(giu)), (0.85, tuple(giu)), (1.35, tuple(mento + Vector((0, 0.03, -0.03)))), (1.85, tuple(mento)),
                            (2.0, tuple(mento + Vector((0.01, 0.0, -0.01)))), (2.5, tuple(riposo)), (3.05, tuple(riposo)), (3.42, tuple(fianco)),
                            (4.45, tuple(fianco + Vector((0.004, 0, 0)))), (4.62, tuple(via)), (4.9, tuple(via))]))
    # direzione delle dita e dorso: in su con l'indice sotto il mento; poi di piatto accanto alla tempia
    kf = liscio(0.0, 1.0, 2.9, 3.4, t)
    d, z = M.gira_mano((0.10, -0.93, 0.34), (-0.25, -0.30, -0.92), (0.30, -0.95, 0.42), (-0.55, 0.45, 0.70), kf)
    M.braccio_mondo(arm, '.R', tuple(pol), (0.35, 0.10, -1.4), (0.1, -1, 0), (0, 0, 1))
    W = arm.matrix_world
    M.POSE.orienta(arm, 'mano.R', arm.pose.bones['mano.R'].head.copy(), W.inverted().to_3x3() @ d, W.inverted().to_3x3() @ z)
    M.aggiorna()
    # l'indice teso, le altre raccolte; accanto alla tempia aperte
    dita_piatte(arm, '.R', giu=(8.0, 10.0, 8.0))
    chiuse = 1.0 - kf
    for f, g in (('medio', 40), ('anulare', 52), ('mignolo', 58)):
        pm = arm.pose.bones['mano.R'].matrix.to_3x3()
        ax = pm.col[2].normalized().cross(pm.col[1].normalized())
        for k in (1, 2, 3):
            M.ruota(arm, f'{f}_{k}.R', tuple(W.to_3x3() @ ax), g * chiuse * (0.8 if k == 1 else 1.0))
    # la sinistra resta giù, fuori dall'inquadratura
    M.braccio(arm, '.L', (0.22, -0.10, -0.42), (0.7, 0.4, -0.4), (0.05, -0.25, -1.0), (1.0, 0.1, 0.0))
    M.fauce_mascella(arm, C, fauce_visita(t))
    Z.segui()


# --------------------------------------------------------------------------------------------- la mano nelle pozze

SANDALI = (0.10, -0.46)             # il punto in mezzo ai due sandaletti (x, y del marker: y negativa = passerella)
PALMO = 0.085                       # dal polso al centro del palmo


def _mano_pozza(arm, C, Z, polso, dita, dorso, giu=(4.0, 2.0, 1.5), stringi=0.0, stato=None, gomito=M.POZZA_GOMITO, tent=None, yaw=0.0):
    M.piste_pozza(arm, C, Z)
    st = list(stato or M.POZZA_ATTESA)
    st[2] += yaw
    M.corpo_pozza(arm, C, Z, tuple(st))
    M.polso_pozza(arm, polso, dita, dorso, gomito)
    dita_piatte(arm, '.R', giu=giu, stringi=stringi)
    M.tentacoli_pozza(arm, tent or (lambda nome, lung: lung - M.POZZA_MARGINE_PISTA))


def _verso(x, y):
    """Le dita verso il punto (x, y) della passerella dal polso."""
    return Vector((x, y, -0.12))


def pose_tasta(arm, C, Z, t):
    S = Vector(M.POZZA_SLAM[0])
    # palmate: si alza di 4-6 cm, si sposta, si appoggia; sinistra, sinistra, destra, destra, ferma
    punti = [(0.0, (0, 0)), (0.30, (0, 0)), (0.55, (0.20, -0.02)), (0.80, (0.20, -0.02)), (1.02, (0.30, -0.12)), (1.35, (0.30, -0.12)),
             (1.75, (-0.18, -0.06)), (1.98, (-0.18, -0.06)), (2.20, (-0.30, -0.14)), (2.45, (-0.30, -0.14)), (2.75, (-0.05, -0.05)), (3.2, (0, 0))]
    x, y = chiavi(t, punti)
    alza = 0.0
    for (a, pa), (b, pb) in zip(punti, punti[1:]):
        if a < t < b and pa != pb:
            alza = math.sin(math.pi * (t - a) / (b - a)) * 0.055
    pol = S + Vector((x, y, alza))
    d = Vector((x * 0.9, -1.0, -0.15 + alza * 4)).normalized()
    # le dita tamburellano mentre è appoggiata: cerca
    tamb = t if alza < 0.004 else 0.0
    M.piste_pozza(arm, C, Z)
    st = list(M.POZZA_ATTESA)
    st[2] += 16 * x
    M.corpo_pozza(arm, C, Z, tuple(st))
    M.polso_pozza(arm, tuple(pol), tuple(d), M.POZZA_SLAM[2], (-0.35 * x, 0.85, -0.53))
    dita_piatte(arm, '.R', giu=(3.0 - 90 * alza, 1.5, 1.0), tamburo=tamb)
    M.tentacoli_pozza(arm, lambda nome, lung: lung - M.POZZA_MARGINE_PISTA + 0.10 * math.sin(math.pi * min(t / 3.2, 1.0)) ** 2,
                      alza=0.012 * math.sin(6.28 * t / 1.6) ** 2)


def pose_sandali(arm, C, Z, t):
    S = Vector(M.POZZA_SLAM[0])
    sx, sy = SANDALI
    su = Vector((sx - 0.02, sy + 0.29, 0.13))        # (dal polso alla punta del medio ci sono 37 cm: li prende con le dita)
    k = chiavi(t, [(0.0, tuple(S)), (0.25, tuple(S)), (0.75, tuple(S + Vector((0.12, -0.05, 0.05)))), (1.05, tuple(S + Vector((0.16, -0.10, 0.02)))),
                   (1.45, tuple(su + Vector((0.05, 0.02, 0.01)))), (1.9, tuple(su + Vector((0.045, 0, 0)))), (2.35, tuple(su + Vector((-0.045, 0, 0)))),
                   (2.8, tuple(su + Vector((-0.03, 0, 0.005)))), (3.05, tuple(su + Vector((0, 0, 0.055)))),
                   (3.18, tuple(su + Vector((0, 0, 0.0)))), (3.38, tuple(su + Vector((0, 0, 0.055)))), (3.52, tuple(su)), (3.9, tuple(su + Vector((0, 0.02, 0.02)))),
                   (4.5, tuple(S + Vector((0.03, 0.0, 0.03)))), (5.0, tuple(S))])
    giro = chiavi(t, [(1.2, 0.0), (1.5, 0.45), (1.9, 0.0), (2.35, -0.45), (2.8, 0.0)])
    d = Vector((k[0] * 0.6 + giro, -1.0, chiavi(t, [(0.25, -0.15), (1.4, -0.45), (4.0, -0.40), (4.6, -0.15)]))).normalized()
    prende = chiavi(t, [(1.2, 0.0), (1.5, 0.30), (1.88, 0.30), (2.0, 0.10), (2.3, 0.30), (2.75, 0.30), (2.95, 0.0)])
    _mano_pozza(arm, C, Z, k, tuple(d), M.POZZA_SLAM[2], stringi=prende, yaw=14 * k[0])


def pose_applaude(arm, C, Z, t):
    """Le due mani sopra il bordo, i palmi uno contro l'altro: tre battute lente e molli."""
    M.piste_pozza(arm, C, Z)
    dentro = liscio(0.0, 1.0, 0.0, 0.42, t) * (1 - liscio(0.0, 1.0, 2.95, 3.5, t))
    M.corpo_pozza(arm, C, Z, (0.0, -10.0, 8.0, (-0.25, 0.62, -1.5), 0.0, 0.0))
    ap = 1.0
    for tb in (0.55, 1.50, 2.45):
        ap = min(ap, chiavi(abs(t - tb), [(0.0, 0.0), (0.10, 0.10), (0.42, 1.0)]) if t < tb else chiavi(t - tb, [(0.0, 0.0), (0.16, 0.0), (0.55, 1.0)]))
    z = -0.75 + 1.02 * dentro
    W = arm.matrix_world
    Wi = W.inverted()
    for suf, s in (('.R', -1), ('.L', 1)):
        x = s * (0.030 + 0.125 * ap)
        P = Vector((x, 0.42 - 0.04 * ap, z))
        dm = Vector((-s * 0.10 + s * 0.22 * ap, -0.32, 1.0)).normalized()
        dz = Vector((s * 1.0, 0.0, 0.1)).normalized()
        L2 = M.POSE.lunghezza(arm, 'avambraccio' + suf)
        E = P + Vector((s * (0.10 + 0.10 * ap), 0.18, -1.0)).normalized() * L2
        sp = arm.pose.bones['braccio' + suf].head.copy()
        M.POSE.orienta(arm, 'braccio' + suf, sp, Wi @ E - sp)
        M.POSE.orienta(arm, 'avambraccio' + suf, Wi @ E, Wi @ P - Wi @ E)
        M.POSE.orienta(arm, 'mano' + suf, Wi @ P, dm, dz)
        M.aggiorna()
        dita_piatte(arm, suf, giu=(4.0 + 8 * ap, 3.0 + 6 * ap, 2.0))
    M.tentacoli_pozza(arm, lambda nome, lung: 0.35)


OFFRE = (0.02, 0.02, 0.075)


def _offre(arm, C, Z, polso, d, dorso, giu, stringi=0.0):
    M.piste_pozza(arm, C, Z)
    M.corpo_pozza(arm, C, Z, M.POZZA_ATTESA)
    M.polso_pozza(arm, polso, d, dorso, (0.05, 0.85, -0.50))
    dita_piatte(arm, '.R', giu=giu, stringi=stringi)
    M.tentacoli_pozza(arm, lambda nome, lung: 0.30)


def pose_offre(arm, C, Z, t):
    """Il palmo in su, le dita un poco piegate: ogni tanto ti fanno segno."""
    u = t / 3.0
    r = math.sin(2 * math.pi * u)
    cenno = max(0.0, math.sin(2 * math.pi * (u * 2 - 0.2))) ** 3 if u > 0.4 else 0.0
    _offre(arm, C, Z, (OFFRE[0], OFFRE[1], OFFRE[2] + 0.006 * r), (0.0, -1.0, 0.10 + 0.02 * r), (0.0, -0.05, -1.0), (10 + 26 * cenno, 13 + 20 * cenno, 10.0))


def pose_offre_chiude(arm, C, Z, t):
    k = liscio(0.0, 1.0, 0.0, 0.75, t)
    g = liscio(0.0, 1.0, 0.70, 1.4, t)
    _offre(arm, C, Z, (OFFRE[0], OFFRE[1] + 0.45 * g, OFFRE[2] + 0.02 * k - 0.75 * g), (0.0, -1.0 + 0.9 * g, 0.12 + 0.9 * g), (0.0, -0.05, -1.0), (10 + 28 * k, 13 + 40 * k, 10 + 30 * k), 0.0)


def pose_offre_scatto(arm, C, Z, t):
    k = liscio(0.0, 1.0, 0.0, 0.16, t)
    g = liscio(0.0, 1.0, 0.42, 0.9, t)
    p = Vector(OFFRE).lerp(Vector((-0.34, -0.26, 0.10)), k)
    p = p.lerp(Vector((-0.05, 0.45, -0.70)), g)
    d, z = M.gira_mano((0.0, -1.0, 0.10), (0.0, -0.05, -1.0), (-0.75, -0.7, -0.1), (0.0, 0.0, 1.0), k)
    _offre(arm, C, Z, tuple(p), tuple(d), tuple(z), (10 - 6 * k, 13 - 10 * k, 10 - 8 * k), 0.55 * liscio(0.0, 1.0, 0.18, 0.30, t))


ANIMAZIONI = {
    'visita': (T_VISITA, False, pose_visita),
    'pozza_tasta': (3.2, False, pose_tasta),
    'pozza_sandali': (5.0, False, pose_sandali),
    'pozza_applaude': (3.5, False, pose_applaude),
    'pozza_offre': (3.0, True, pose_offre),
    'pozza_offre_chiude': (1.4, False, pose_offre_chiude),
    'pozza_offre_scatto': (0.9, False, pose_offre_scatto),
}


def _scena(res=(480, 270)):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 8
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.world = bpy.data.worlds.new('w')
    sc.world.use_nodes = True
    sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0.6
    s = bpy.data.objects.new('sole', bpy.data.lights.new('sole', 'SUN'))
    s.data.energy = 3.0
    s.rotation_euler = (0.8, 0, 0.5)
    sc.collection.objects.link(s)
    c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    sc.collection.objects.link(c)
    c.data.clip_start = 0.02
    c.data.sensor_fit = 'VERTICAL'
    c.data.angle = math.radians(62)
    sc.camera = c
    return sc, c


def _foglio(files, out, col=3):
    from PIL import Image
    ims = [Image.open(f).convert('RGB') for f in files]
    w, h = ims[0].size
    G = Image.new('RGB', (w * col, h * ((len(ims) + col - 1) // col)))
    for i, m in enumerate(ims):
        G.paste(m, ((i % col) * w, (i // col) * h))
    G.save(out, quality=88)
    print('FOGLIO', out, flush=True)


def prove(cosa, uscita):
    arm = M.carica()
    tutte = [b.name for b in arm.data.bones]
    M.TENTACOLI = [n for n in tutte if n.startswith('tentacolo') and not n.startswith(M.ZAMPE)]
    M.DITA_OSSA = [n for n in tutte if n.startswith(M.DITA)]
    M.CORPO = [n for n in tutte if n not in M.TENTACOLI and n not in M.DITA_OSSA]
    M.mesh_attive(False)
    C = M.campioni(arm)
    Z = M.Zampe(arm)
    sc, c = _scena()
    files = []
    for voce in cosa.split('/'):
        nome, tt = voce.split(':')
        fn = ANIMAZIONI[nome][2]
        if nome != 'visita':
            for n, ce, dim in (('grig', (0, -0.6, -0.02), (4, 1.2, 0.04)), ('acqua', (0, 0.6, -0.06), (1, 1, 0.01))):
                bpy.ops.mesh.primitive_cube_add(size=1, location=ce)
                bpy.context.object.dimensions = dim
        for t in [float(x) for x in tt.split(',')]:
            M.mesh_attive(False)
            fn(arm, C, Z, t)
            M.mesh_attive(True)
            if nome == 'visita':
                P = cam(arm, C, Z)
                M.mesh_attive(False); fn(arm, C, Z, t); M.mesh_attive(True)
                c.location = P
                tgt = occhio0(arm, C, Z) - Vector((0, 0, 0.24 * liscio(0, 1, 4.55, 4.75, t)))
            else:
                c.location = (0.55, -1.35, 1.5)
                tgt = Vector((0, -0.05, 0.05))
            c.rotation_euler = (Vector(tgt) - Vector(c.location)).to_track_quat('-Z', 'Y').to_euler()
            f = os.path.join(uscita, f'_{nome}_{t:.2f}.png')
            sc.render.filepath = f
            bpy.ops.render.render(write_still=True)
            files.append(f)
    _foglio(files, os.path.join(uscita, 'prove.jpg'))


if __name__ == '__main__':
    if '--prove' in sys.argv:
        i = sys.argv.index('--prove')
        prove(sys.argv[i + 1], sys.argv[i + 2])
    else:
        M.ANIMAZIONI = ANIMAZIONI
        M.FAUCE = {'visita': fauce_visita}
        M.main()
