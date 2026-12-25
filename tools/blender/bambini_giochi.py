"""Le animazioni dei giochi (visione «bambini e squalo», 24 dicembre), eseguite da bambini_animazioni.py --giochi. Tutte partono e
finiscono nella posa curva di "fermo", morbide, senza scatti.
  agnellino: saluta (2,4 s), si_copre (0,7), coperto (ciclo 2 s, ride: le spalle sobbalzano), si_scopre (0,45),
             soffia (1,6: il fischietto alla bocca), batte_le_zampe (ciclo 1 s, a velocità variabile), indica (ciclo 4 s),
             tende_lo_zoccolo (1,4, poi resta), zoccolo_teso (ciclo 6 s)
  cubo e coro: per_mano (ciclo 8 s, braccia aperte in giù: le mani stanno dove dice PER_MANO, il gioco mette i vicini lì),
             si_tocca_la_faccia (2,2), accucciato (ciclo 6 s), si_accuccia (0,8), mano_sul_vetro (ciclo 6 s)
Uso: come bambini_animazioni.py; con --provino <foglio.jpg> solo un foglio di pose."""
exec(open(os.path.join(QUI, 'bambini_ik.py')).read())
AGN = 'agnello' in A.nome
SEGNO = {'Left': 1.0, 'Right': -1.0}
_dep = bpy.context.evaluated_depsgraph_get
BRACCIO = {l: (lung(f'{l}Arm', f'{l}ForeArm'), lung(f'{l}ForeArm', f'{l}Hand')) for l in SEGNO}
SPALLA = {l: wa(arm.data.bones[f'{l}Arm'].head_local) for l in SEGNO}
TESTA0 = wa(arm.data.bones['Head'].head_local)
log('giochi: spalle', [tuple(round(c, 3) for c in SPALLA[l]) for l in SEGNO], 'braccia', BRACCIO, 'testa', tuple(round(c, 3) for c in TESTA0))
_vt = [(corpo.matrix_world @ v.co) for v in corpo.data.vertices if (corpo.matrix_world @ v.co).z > TESTA0.z + .02]
T_MIN = Vector((min(v.x for v in _vt), min(v.y for v in _vt), min(v.z for v in _vt))); T_MAX = Vector((max(v.x for v in _vt), max(v.y for v in _vt), max(v.z for v in _vt)))
log('la testa va da', tuple(round(c, 3) for c in T_MIN), 'a', tuple(round(c, 3) for c in T_MAX))
# dove stanno gli occhi rispetto all'osso della testa (i due bottoni dell'agnellino, gli occhi disegnati del cubo)
OCCHI_L = {'Left': Vector((.105, T_MIN.y + (.045 if AGN else .02), 0)), 'Right': Vector((-.105, T_MIN.y + (.045 if AGN else .02), 0))}


def allunga(k):
    """braccia più lunghe spostando le giunture lungo l'osso (con la scala, gli zoccoli si schiacciavano e il guanto del cubo si
    strappava)"""
    for l in SEGNO:
        for o, padre in (('ForeArm', 'Arm'), ('Hand', 'ForeArm')):
            bo, bp = arm.data.bones[l + o], arm.data.bones[l + padre]
            pb_(l + o).location = bo.matrix_local.to_3x3().inverted() @ ((bo.head_local - bp.head_local) * (k - 1))
        for o in ('Arm', 'ForeArm', 'Hand'): pb_(l + o).scale = (1, 1, 1)


def braccio(lato, T, polo=None, k=1.0, verso=None, torci=0.0):
    """La mano di [lato] verso T (mondo), sfumata con k dalla posa che c'è."""
    if k <= 0.001:
        return
    W = wa(pb_(f'{lato}Hand').head); m = W.lerp(Vector(T), k)
    P = polo or (SPALLA[lato] + Vector((SEGNO[lato] * .25, .10, -.25)))
    due_ossa(f'{lato}Arm', f'{lato}ForeArm', f'{lato}Hand', m, P)
    if verso is not None:
        # (la mano resta vicina alla direzione dell'avambraccio: girata del tutto la zampa di stoffa si appiattiva)
        av = (wa(pb_(f'{lato}Hand').head) - wa(pb_(f'{lato}ForeArm').head)).normalized()
        mano_verso(lato, dir_mano(lato).lerp(av.lerp(Vector(verso).normalized(), .45), k), torci * k)


def sulla_testa(p0):
    """un punto dato nella posa di riposo che segue la testa di adesso (mondo)"""
    pb = pb_('Head'); return wa(pb.matrix @ arm.data.bones['Head'].matrix_local.inverted() @ aw(p0))


def base(t, extra=None, periodo=8.0):
    rot, sp = posa_viva(t, periodo, periodo / 2)
    applica(unisci(posa_curva(t, respiro=periodo / 2, ondeggio=periodo), rot, extra or {}))
    allunga(1.0); metti_anche(sp); piedi_a_terra(); bpy.context.view_layer.update()


def azione(nome, durata, posa):
    nuova_azione(nome); n = int(round(durata * FPS))
    for f in range(n + 1):
        posa(f / FPS, f / n); chiave(f, con_posizione=('Hips', 'LeftForeArm', 'RightForeArm', 'LeftHand', 'RightHand'))
    log(f'giochi: {nome} {n / FPS:.2f} s')


# ---------------------------------------------------------------- il cucù
_z_occhi = TESTA0.z + (T_MAX.z - TESTA0.z) * (.36 if AGN else .42)
def copri(k, t=0.0, ride=0.0, lunghe=1.30):
    """k: quanto sono coperti gli occhi. La testa va incontro alle zampe."""
    r = ride * math.sin(2 * math.pi * 3 * t); g = ride * (.5 + .5 * math.sin(2 * math.pi * t / 2))
    base(t * 1.0, {'Head': [(X, 15 * k + 1.6 * r)], 'neck': [(X, 7 * k)], 'Spine': [(X, 5 * k + 1.2 * r)],
                   'LeftShoulder': [(Y, -7 * k - 3.0 * r)], 'RightShoulder': [(Y, 7 * k + 3.0 * r)]}, periodo=2.0 if ride else 8.0)
    allunga(1 + (lunghe - 1) * k); bpy.context.view_layer.update()
    for l, s in SEGNO.items():
        o = sulla_testa((OCCHI_L[l].x * .80, OCCHI_L[l].y - .035, _z_occhi)); fuori = sulla_testa((OCCHI_L[l].x * 2.6, OCCHI_L[l].y + .02, _z_occhi - .22))
        # la mano arriva da sotto e di lato, il polso resta un poco sotto l'occhio
        W = o + Vector((s * .03, .015, .035)); braccio(l, fuori.lerp(W, liscio(k, .25, 1.0)), SPALLA[l] + Vector((s * .45, -.25, -.12)), liscio(k, 0, .55), Vector((-s * .45, -.10, .9)))


def saluta():
    def p(t, u):
        k = liscio(t, .1, .7) - liscio(t, 1.75, 2.35); w = math.sin(2 * math.pi * 1.6 * (t - .5)) * liscio(t, .5, .8) * (1 - liscio(t, 1.6, 1.9))
        base(t, {'Head': [(Y, 11 * k), (Z, 3 * w)], 'Spine': [(Y, 4 * k)]}); allunga(1 + .12 * k); bpy.context.view_layer.update()
        S = SPALLA['Left']; braccio('Left', S + Vector((.17 + .035 * w, -.09, .20 if AGN else .24)), S + Vector((.5, .05, -.1)), k, Vector((.18 * w, -.1, 1)))
    azione('saluta', 2.4, p)


# ---------------------------------------------------------------- le mani dei vicini
# per mano: le mani a questa distanza dal centro, a questa altezza, un poco avanti (m, mondo di Blender)
PER_MANO = {'x': .315 if not AGN else .33, 'y': -.035, 'z': .52 if not AGN else .485}
def _per_mano(t, periodo=8.0, k=1.0, lati=('Left', 'Right')):
    base(t, {'Head': [(Y, 3 * onda(t, periodo))]}, periodo); allunga(1 + .06 * k); bpy.context.view_layer.update()
    for l in lati:
        s = SEGNO[l]; braccio(l, Vector((s * PER_MANO['x'], PER_MANO['y'], PER_MANO['z'])), SPALLA[l] + Vector((s * .3, .25, -.3)), k, Vector((s * .75, -.05, -.65)))


saluta() if AGN else None
azione('per_mano', 8.0, lambda t, u: _per_mano(t))
if AGN:
    azione('si_copre', .7, lambda t, u: copri(liscio(u, 0, 1), t))
    azione('coperto', 2.0, lambda t, u: copri(1.0, t, ride=1.0))
    azione('si_scopre', .45, lambda t, u: copri(1 - liscio(u, 0, 1) * .999, t))

    def soffia(t, u):
        k = liscio(t, 0, .4) - liscio(t, 1.15, 1.6); f = liscio(t, .42, .52) - liscio(t, .95, 1.1)
        base(t, {'Head': [(X, 6 * k - 7 * f)], 'Spine': [(X, -4 * k + 7 * f)], 'LeftShoulder': [(Y, -5 * k + 5 * f)], 'RightShoulder': [(Y, 5 * k - 5 * f)]})
        allunga(1 + .15 * k); bpy.context.view_layer.update()
        braccio('Right', sulla_testa((-.03, T_MIN.y - .03, TESTA0.z + (T_MAX.z - TESTA0.z) * .16)) + Vector((-.04, 0, -.04)), SPALLA['Right'] + Vector((-.4, -.1, -.2)), k, Vector((.6, -.2, .75)))
    azione('soffia', 1.6, soffia)

    def batte(t, u):
        c = abs(math.cos(math.pi * t)) ** 1.5                 # 1 aperte, 0 a contatto a metà ciclo
        base(t, {'Head': [(Y, 5 * math.sin(2 * math.pi * t))], 'Spine': [(X, 2 * (1 - c))]}, periodo=1.0); allunga(1.12); bpy.context.view_layer.update()
        for l, s in SEGNO.items():
            braccio(l, Vector((s * (.055 + .15 * c), T_MIN.y * .5 - .15, SPALLA[l].z - .05)), SPALLA[l] + Vector((s * .45, 0, -.25)), 1.0, Vector((-s * .35, -.75, .35)))
    azione('batte_le_zampe', 1.0, batte)

    def indica(t, u):
        base(t, {'Head': [(Z, 26), (Y, 6)], 'Spine': [(Z, 8)]}, periodo=4.0); allunga(1.18); bpy.context.view_layer.update()
        S = SPALLA['Left']; braccio('Left', S + Vector((.24, -.16, .07 + .008 * onda(t, 2.0))), S + Vector((.2, .3, -.3)), 1.0, Vector((.8, -.55, .22)))
    azione('indica', 4.0, indica)

    def tende(k, t):
        # lo zoccolo sinistro verso chi guarda, in su; il destro è già nella mano del vicino
        _per_mano(t, 6.0, lati=('Right',))
        for asse, g, o in ((X, -8, 'neck'), (X, -10, 'Head'), (Y, 9, 'Head')):
            ruota_mondo(pb_(o), Quaternion(Vector(asse), math.radians(g * k)), wa(pb_(o).head))
        allunga(1 + .18 * k); bpy.context.view_layer.update(); S = SPALLA['Left']
        # (nel cerchio guarda il centro: chi deve prendergli la mano sta davanti a lui, alla sua sinistra)
        braccio('Left', S + Vector((.235, -.185, .015 + .006 * onda(t, 3.0))), S + Vector((.30, .20, -.35)), k, Vector((.76, -.58, .28)))
    azione('tende_lo_zoccolo', 1.4, lambda t, u: tende(liscio(u, 0, 1), t))
    azione('zoccolo_teso', 6.0, lambda t, u: tende(1.0, t))
else:
    def tocca(t, u):
        k = liscio(t, .15, .75) - liscio(t, 1.55, 2.15); cerca = math.sin(2 * math.pi * 1.1 * t) * k
        base(t, {'Head': [(X, 9 * k), (Y, 4 * cerca)], 'neck': [(X, 4 * k)]}); allunga(1 + .08 * k); bpy.context.view_layer.update()
        braccio('Right', sulla_testa((-.015 + .035 * cerca, T_MIN.y - .012, TESTA0.z + (T_MAX.z - TESTA0.z) * .27)) + Vector((-.05, -.01, -.085)), SPALLA['Right'] + Vector((-.45, -.05, -.25)), k, Vector((.42, .12, .9)))
    azione('si_tocca_la_faccia', 2.2, tocca)

    CAV = {l: wa(arm.data.bones[f'{l}Foot'].head_local) for l in SEGNO}
    def accuccia(k, t):
        """giù sui talloni, le mani sulle ginocchia, la testa su a guardare"""
        applica(unisci(posa_curva(t, respiro=3.0, ondeggio=6.0), {'Spine02': [(X, 14 * k)], 'Spine01': [(X, 10 * k)], 'Spine': [(X, 6 * k)], 'neck': [(X, -12 * k)], 'Head': [(X, -16 * k)]})); allunga(1.0)
        z0 = wa(arm.data.bones['LeftUpLeg'].head_local).z
        metti_anche(Vector((0, .10 * k, -(z0 - .235) * k))); bpy.context.view_layer.update()
        for l, s in SEGNO.items():
            A0 = wa(pb_(f'{l}UpLeg').head); due_ossa(f'{l}UpLeg', f'{l}Leg', f'{l}Foot', CAV[l], A0 + Vector((s * .16 * k, -.6, .25)))
            # il piede resta piatto com'è a riposo
            pf = pb_(f'{l}Foot'); m = arm.data.bones[f'{l}Foot'].matrix_local.to_3x3().to_4x4(); m.translation = pf.head; pf.matrix = m; bpy.context.view_layer.update()
        for l, s in SEGNO.items():
            G_ = wa(pb_(f'{l}Leg').head); braccio(l, G_ + Vector((-s * .01, -.045, .035)), SPALLA[l] + Vector((s * .4, .1, -.4)), liscio(k, .3, 1), Vector((-s * .3, -.6, -.6)))
    azione('si_accuccia', .8, lambda t, u: accuccia(liscio(u, 0, 1), t))
    azione('accucciato', 6.0, lambda t, u: accuccia(1.0, t))

    def vetro(t, u):
        base(t, {'Head': [(X, -14)], 'neck': [(X, -6)]}, periodo=6.0); allunga(1.10); bpy.context.view_layer.update(); S = SPALLA['Right']
        braccio('Right', S + Vector((.02, -.27, .20)), S + Vector((-.35, .05, -.3)), 1.0, Vector((0, -.12, 1)))
    azione('mano_sul_vetro', 6.0, vetro)

ZONE = ('tira_catena', 'catena_rotta', 'manovella', 'seduto_dondola', 'seduto', 'seduto_respira', 'salta_giu', 'ruba', 'corre_stretto')
exec(open(os.path.join(QUI, 'bambini_zone.py')).read())

GIOCHI = [a.name for a in bpy.data.actions if (not os.environ.get('SOLO') or a.name in os.environ['SOLO'].split(',')) and a.name in ZONE + ('saluta', 'per_mano', 'si_copre', 'coperto', 'si_scopre', 'soffia', 'batte_le_zampe', 'indica', 'zoccolo_teso',
                                                          'si_tocca_la_faccia', 'accucciato', 'mano_sul_vetro')]


def provino(uscita):
    from PIL import Image
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 6; sc.cycles.use_denoising = True; sc.render.resolution_x = 300; sc.render.resolution_y = 380
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[1].default_value = 3.0
    for o in bpy.context.scene.objects:
        if o not in (arm, corpo): o.hide_render = True
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 88
    l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 2.5; l.rotation_euler = (math.radians(50), 0, math.radians(-30)); sc.collection.objects.link(l)
    pose = [(n, f) for n in GIOCHI for f in ({'saluta': (22,), 'si_copre': (8,), 'coperto': (0,), 'si_scopre': (6,), 'soffia': (14,), 'batte_le_zampe': (0, 12), 'si_tocca_la_faccia': (24,), 'tira_catena': (0, 17, 41), 'manovella': (0, 24), 'seduto_dondola': (15, 45), 'salta_giu': (5, 9, 12), 'ruba': (4, 14), 'corre_stretto': (0, 6)}.get(n, (0,)))]
    g = Image.new('RGB', (300 * len(pose), 760))
    for i, (n, f) in enumerate(pose):
        arm.animation_data.action = bpy.data.actions[n]; sc.frame_set(f); print('POSA', i, n, f, 'mani', [tuple(round(c, 3) for c in wa(pb_(x + 'Hand').head)) for x in SEGNO])
        for j, pos in enumerate(((.5, -3.3, 1.0), (3.2, -.6, .9))):
            cam.location = pos; cam.rotation_euler = (Vector((0, -.05, .62)) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = os.path.join(bpy.app.tempdir, 'p.png'); bpy.ops.render.render(write_still=True); g.paste(Image.open(sc.render.filepath).convert('RGB'), (300 * i, 380 * j))
    g.save(uscita, quality=88)
