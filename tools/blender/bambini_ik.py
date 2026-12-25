"""Le misure e la IK delle braccia usate da bambini_giochi.py (le stesse di bambini_storia.py). Si esegue con exec dentro
bambini_animazioni.py: usa arm, corpo e le funzioni di lì."""
# ---------------------------------------------------------------- misure (mondo di Blender: X di lato, -Y avanti, Z su)
MW = arm.matrix_world
MWI = MW.inverted()
SU_A = (MWI.to_3x3() @ Vector((0, 0, 1))).normalized()       # il su del mondo nello spazio dell'armatura
AV_W = Vector((0, -1, 0))                                     # avanti nel mondo
CX = 0.035                                                    # il centro del corpo (fra le anche) di lato
CY = 0.042                                                    # e in profondità
H_FOGLIO = A.foglio_altezza
FOGLIO_AVANTI = 0.31                                          # dal centro del corpo al centro del foglio (m)
A4 = (0.21, 0.297)


def aw(v):
    """Punto del mondo -> spazio dell'armatura."""
    return MWI @ Vector(v)


def wa(v):
    return MW @ v


def pb_(n):
    return arm.pose.bones[n]


def lung(a, b):
    return (wa(pb_(b).head) - wa(pb_(a).head)).length


L_COSCIA = {l: lung(f'{l}UpLeg', f'{l}Leg') for l in ('Left', 'Right')}
L_STINCO = {l: lung(f'{l}Leg', f'{l}Foot') for l in ('Left', 'Right')}
# la direzione della mano a riposo (dal polso verso le dita: come l'avambraccio), nello spazio dell'armatura
D_MANO = {l: (arm.data.bones[f'{l}Hand'].head_local - arm.data.bones[f'{l}ForeArm'].head_local).normalized()
          for l in ('Left', 'Right')}
MATITA = (0.05, 0.135)     # il pastello lungo la mano: dal polso, dove comincia e dove ha la punta (m)


def dir_mano(lato):
    """Dove va la mano adesso (dal polso verso le dita), nel mondo."""
    b = arm.data.bones[f'{lato}Hand']
    r = pb_(f'{lato}Hand').matrix.to_3x3() @ b.matrix_local.to_3x3().inverted()
    return (MW.to_3x3() @ (r @ D_MANO[lato])).normalized()


def punta_matita():
    w = wa(pb_('RightHand').head)
    return w + dir_mano('Right') * MATITA[1]


def ruota_mondo(pb, q_w, perno_w):
    """_ruota con la rotazione e il perno nel mondo."""
    m3 = MWI.to_3x3() @ q_w.to_matrix() @ MW.to_3x3()
    _ruota(pb, m3.to_quaternion(), MWI @ perno_w)


def due_ossa(sup, inf, fine, T_w, polo_w, giri=3):
    """IK a due ossa nel mondo: sup e inf girano perché la testa di fine arrivi in T_w, col gomito (o ginocchio) verso
    polo_w."""
    for _ in range(giri):
        S, E, W = wa(pb_(sup).head), wa(pb_(inf).head), wa(pb_(fine).head)
        a, b = (E - S).length, (W - E).length
        d = (T_w - S).length
        d = max(abs(a - b) + 1e-4, min(d, a + b - 1e-4))
        u = (T_w - S).normalized()
        x = (a * a - b * b + d * d) / (2 * d)
        h = math.sqrt(max(a * a - x * x, 0.0))
        pv = polo_w - S
        pv = (pv - u * pv.dot(u))
        pv = pv.normalized() if pv.length > 1e-6 else Vector((0, 0, 1))
        E_voluto = S + u * x + pv * h
        ruota_mondo(pb_(sup), (E - S).rotation_difference(E_voluto - S), S)
        E2, W2 = wa(pb_(inf).head), wa(pb_(fine).head)
        ruota_mondo(pb_(inf), (W2 - E2).rotation_difference(T_w - E2), E2)


def punta(osso, figlio, verso_w):
    """Gira l'osso intorno alla sua testa perché il figlio vada nella direzione verso_w."""
    H, C = wa(pb_(osso).head), wa(pb_(figlio).head)
    ruota_mondo(pb_(osso), (C - H).rotation_difference(verso_w), H)


def mano_verso(lato, verso_w, torci=0.0):
    """Gira la mano intorno al polso perché vada nella direzione verso_w (e poi la torce intorno a sé)."""
    W = wa(pb_(f'{lato}Hand').head)
    ruota_mondo(pb_(f'{lato}Hand'), dir_mano(lato).rotation_difference(verso_w.normalized()), W)
    if torci:
        ruota_mondo(pb_(f'{lato}Hand'), Quaternion(verso_w.normalized(), math.radians(torci)), W)


