"""Le pose dei bambini nelle zone della 0.8.0, eseguite da bambini_giochi.py (stesse funzioni). Nessuna fa male a nessuno: sono giochi.
  cubo e coro: tira_catena (ciclo 2,4 s: appeso alla catena del sole con tutto il peso; scivola e ritira), catena_rotta (ciclo 4 s: in
               piedi, la catena in mano), manovella (ciclo 2 s: dietro il seguipersona, gira la manovella e guarda nella lente),
               seduto_dondola (ciclo 2,5 s = quattro battiti della sigla: l'origine è il piano del sedile, le gambe penzolano)
  agnellino: seduto (ciclo 6 s, quasi fermo: un peluche su uno scaffale, l'origine è il piano), seduto_respira (ciclo 1,6 s),
             salta_giu (0,7 s, da seduto a in piedi un passo avanti e SALTO_GIU m più in basso: la discesa la fa il gioco), ruba (0,8 s: strappa e
             stringe al petto), corre_stretto (la corsa con la sinistra al petto)"""
def gambe(piedi, polo, piatti=True):
    for l, s in SEGNO.items():
        A0 = wa(pb_(f'{l}UpLeg').head); due_ossa(f'{l}UpLeg', f'{l}Leg', f'{l}Foot', Vector(piedi(l, s)), A0 + Vector(polo(s)))
        if piatti:
            pf = pb_(f'{l}Foot'); m = arm.data.bones[f'{l}Foot'].matrix_local.to_3x3().to_4x4(); m.translation = pf.head; pf.matrix = m
        bpy.context.view_layer.update()


ANCA_Z = wa(arm.data.bones['LeftUpLeg'].head_local).z
PIEDE = {l: wa(arm.data.bones[f'{l}Foot'].head_local) for l in SEGNO}


def corpo_giu(rot, t, sposta, periodo=6.0, k=1.0):
    applica(unisci(posa_curva(t, respiro=periodo / 2, ondeggio=periodo, curva=1.0 - .7 * k), rot)); allunga(1.0); metti_anche(Vector(sposta)); bpy.context.view_layer.update()


PIANO = .165 if AGN else 0.0       # (il sedere di stoffa sta 16 cm sotto l'anca: l'origine è il piano su cui è seduto)
def siedi(t, k=1.0, penzola=False, extra=None, periodo=6.0, dondola=0.0):
    giu = ANCA_Z - (.085 if AGN else .075) - PIANO
    corpo_giu(extra or {}, t, (.035 * dondola, .02 * k, -giu * k), periodo, k)
    if penzola:
        gambe(lambda l, s: PIEDE[l].lerp(Vector((s * .075, -.245 + .02 * math.sin(2 * math.pi * t / periodo + s), -.20)), k), lambda s: (s * .05, -.6, .25))
    else:
        gambe(lambda l, s: PIEDE[l].lerp(Vector((s * .115, -.30, .075 + PIANO)), k), lambda s: (s * .10, -.3, .5), piatti=False)


if AGN:
    def peluche(t, respira=0.0, k=1.0):
        r = respira * (.5 - .5 * math.cos(2 * math.pi * t / 1.6))
        siedi(t, k, extra={'Spine02': [(X, (7 - 4 * r) * k)], 'Spine01': [(X, -3 * r * k)], 'Head': [(X, (4 + 3 * r) * k)]}, periodo=1.6 if respira else 6.0)
        for l, s in SEGNO.items():
            braccio(l, SPALLA[l] + Vector((s * .10, -.13, -.17 - (ANCA_Z - .085 - PIANO) * k)), SPALLA[l] + Vector((s * .4, .1, -.5)), k, Vector((s * .2, -.6, -.7)))
    azione('seduto', 6.0, lambda t, u: peluche(0.0))
    azione('seduto_respira', 1.6, lambda t, u: peluche(t, 1.0))

    def salta(t, u):
        # si raccoglie, stacca, atterra: le ginocchia ammortizzano (l'origine scende col gioco)
        k = 1 - liscio(u, .15, .55); aria = math.sin(math.pi * min(1, max(0, (u - .15) / .55)))
        if k > .001: siedi(t, k, extra={'Spine02': [(X, 7 * k + 16 * aria)], 'Head': [(X, -12 * aria)]})
        else:
            m = liscio(u, .6, .72) - liscio(u, .72, 1.0); base(t, {'Spine02': [(X, 18 * m)], 'Head': [(X, -10 * m)]})
            if m > .001: metti_anche(Vector((0, .03 * m, -.075 * m))); bpy.context.view_layer.update(); gambe(lambda l, s: PIEDE[l], lambda s: (s * .1, -.6, 0))
        allunga(1 + .04 * aria); bpy.context.view_layer.update()
        for l, s in SEGNO.items(): braccio(l, SPALLA[l] + Vector((s * .25, -.08, .02 * aria - .10)), SPALLA[l] + Vector((s * .3, .3, -.2)), aria)
    azione('salta_giu', .7, salta)

    AL_PETTO = Vector((.045, T_MIN.y * .35 - .155, SPALLA['Left'].z - .10))
    def ruba(t, u):
        p = liscio(t, 0, .16) * (1 - liscio(t, .22, .45)); q = liscio(t, .22, .5)
        base(t, {'Spine02': [(X, 16 * p + 5 * q)], 'Head': [(X, -14 * p + 8 * q), (Z, 16 * q)]}); allunga(1 + .10 * p); bpy.context.view_layer.update()
        S = SPALLA['Left']; T = (S + Vector((.01, -.27, -.01))).lerp(AL_PETTO, q); braccio('Left', T, S + Vector((.35, 0, -.3)), max(p, q), Vector((-.6 * q, -.8, .1)))
    azione('ruba', .8, ruba)

    # la corsa di sempre, con la sinistra che stringe la tessera al petto (stessi tempi: i passi di Bambino valgono)
    fr = bpy.data.actions['corsa'].frame_range; pose = []
    for f in range(int(fr[0]), int(fr[1]) + 1):
        arm.animation_data.action = bpy.data.actions['corsa']; sc.frame_set(f); pose.append({pb.name: (pb.matrix_basis.copy()) for pb in arm.pose.bones})
    nuova_azione('corre_stretto')
    for i, po in enumerate(pose):
        for n, m in po.items(): pb_(n).matrix_basis = m
        bpy.context.view_layer.update(); S = wa(pb_('LeftArm').head)
        braccio('Left', S + (AL_PETTO - SPALLA['Left']), S + Vector((.35, 0, -.3)), 1.0, Vector((-.6, -.6, .3))); chiave(i, con_posizione=('Hips',))
    log('zone: corre_stretto', len(pose))
else:
    def catena(t, u):
        """le mani una sopra l'altra sulla catena che scende davanti a lui, il corpo buttato indietro, i talloni puntati"""
        giu = .5 - .5 * math.cos(2 * math.pi * min(1, u / .62)) if u < .62 else 0.0        # tira
        scappa = liscio(u, .62, .70) - liscio(u, .78, 1.0)                                       # la catena gli scivola di 7 cm
        P = 1.0 + .25 * giu; trema = .004 * math.sin(2 * math.pi * 10 * u) * giu
        corpo_giu({'Hips': [(X, -17 * P + 6 * scappa)], 'Spine02': [(X, -5 * P)], 'neck': [(X, 6)], 'Head': [(X, 16 + 7 * giu - 20 * scappa), (Y, 8 * giu)]}, t, (trema, .20 * P - .05 * scappa, -.085 * P + .03 * scappa), 2.4)
        gambe(lambda l, s: PIEDE[l] + Vector((s * .045, -.075 if l == 'Left' else .02, 0)), lambda s: (s * .2, -.6, .1)); allunga(1.12); bpy.context.view_layer.update()
        z = SPALLA['Left'].z + .10 - .055 * giu + .07 * scappa
        for l, dz in (('Left', .10), ('Right', 0.0)): braccio(l, Vector((CATENA_X + SEGNO[l] * .012 + trema, CATENA_Y, z + dz)), SPALLA[l] + Vector((SEGNO[l] * .35, .1, -.35)), 1.0, Vector((-SEGNO[l] * .3, -.4, .8)))
    CATENA_X, CATENA_Y = -.13, .03                             # (di lato: davanti copriva la faccia; il gioco appende lì la catena)
    azione('tira_catena', 2.4, catena)

    def rotta(t, u):
        base(t, {'Head': [(X, 10), (Z, -14), (Y, 5 * onda(t, 4.0))], 'Spine': [(X, 3)]}, 4.0); allunga(1.05); bpy.context.view_layer.update(); S = SPALLA['Right']
        braccio('Right', S + Vector((-.08, -.20, -.09 + .006 * onda(t, 2.0))), S + Vector((-.35, .15, -.3)), 1.0, Vector((-.1, -.9, .1)))
    azione('catena_rotta', 4.0, rotta)

    def manovella(t, u):
        a = 2 * math.pi * u; c = Vector((-.20, -.27, SPALLA['Right'].z - .11)); base(t, {'Spine02': [(X, 7 + 3 * math.sin(a))], 'Head': [(X, -6), (Y, 4)]}, 2.0); allunga(1.10); bpy.context.view_layer.update()
        braccio('Right', c + Vector((0, .075 * math.cos(a), .075 * math.sin(a))), SPALLA['Right'] + Vector((-.4, .15, -.3)), 1.0, Vector((.2, -.9, .1)))
        braccio('Left', SPALLA['Left'] + Vector((.03, -.27, .05)), SPALLA['Left'] + Vector((.4, .1, -.3)), 1.0, Vector((-.1, -.9, .2)))
    azione('manovella', 2.0, manovella)

    def dondola(t, u):
        w = math.sin(2 * math.pi * u)
        siedi(t, penzola=True, periodo=2.5, dondola=w, extra={'Spine02': [(Y, 6 * w), (X, 4)], 'Spine01': [(Y, 4 * w)], 'Head': [(Y, 7 * math.sin(2 * math.pi * u - .5))]})
        for l, s in SEGNO.items(): G_ = wa(pb_(f'{l}Leg').head); braccio(l, G_ + Vector((-s * .015, .05, .05)), wa(pb_(f'{l}Arm').head) + Vector((s * .4, .1, -.3)), 1.0, Vector((-s * .1, -.8, -.4)))
    azione('seduto_dondola', 2.5, dondola)
