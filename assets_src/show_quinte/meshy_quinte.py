"""Gli oggetti delle quinte fatti con Meshy (testo -> 3D). Uso: python3 assets_src/show_quinte/meshy_quinte.py [nomi]
I GLB grezzi restano in assets_src/show_quinte/meshy/; riduci.py li porta in godot/assets/show_quinte/ (texture 1024)."""
import concurrent.futures as cf
import json
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', '..', 'tools'))
import meshy  # noqa: E402

OUT = os.path.join(QUI, 'meshy')
VECCHIO = 'realistic, old, water damaged, stained, faded colors, worn edges, no text, no letters, no logos'
MODELLI = {
    'scarpine': dict(prompt='A pair of small worn toddler sneakers with velcro straps, placed side by side, soles flat on the floor',
                     texture='faded canvas, grey rubber soles, ' + VECCHIO, polycount=5000),
    'tutu': dict(prompt='A child theater costume on a wire hanger: a ballet tutu dress shaped like a jellyfish, dome shaped stiff skirt with long ribbon strips hanging down, empty costume, nobody inside',
                 texture='faded magenta and pale pink plastic and tulle, ' + VECCHIO, polycount=7000),
    'macchina_del_sole': dict(prompt='Homemade spotlight machine built by children: an upside down bicycle frame with pedal hand crank and chain driving a dynamo, a big round theater spotlight tied with rope on top of the frame',
                              texture='rusty steel, peeling red bicycle paint, brass spotlight, rope and tape, ' + VECCHIO, polycount=9000),
    'grancassa': dict(prompt='An old orchestra bass drum lying on its side, wooden hoops, rope tensioners, round drum skin',
                      texture='faded red lacquer, cream drum skin with water stains, wooden hoops, ' + VECCHIO, polycount=5000),
    'lavagna_luminosa': dict(prompt='Vintage school overhead projector with flat square glass table and an arm with a tilted lens head, on small metal cart',
                             texture='beige painted metal, dusty glass, rust, ' + VECCHIO, polycount=7000),
    'pupazzo_polpo': dict(prompt='A foam theater mascot head of a cute octopus, empty costume head sitting on the floor, big round eyes',
                          texture='worn foam and felt, faded teal and orange, ' + VECCHIO, polycount=6000),
}


def fai(nome):
    m = MODELLI[nome]
    glb = os.path.join(OUT, nome + '.glb')
    if os.path.exists(glb):
        return nome, 'già fatto'
    pid = meshy.create('text-to-3d', dict(mode='preview', prompt=m['prompt'], ai_model='meshy-7.1', should_remesh=True, topology='triangle',
                                          target_polycount=m['polycount'], target_formats=['glb']))
    t = meshy.wait('text-to-3d', pid)
    if t['status'] != 'SUCCEEDED':
        return nome, 'preview fallita: %s' % t.get('task_error')
    rid = meshy.create('text-to-3d', dict(mode='refine', preview_task_id=pid, enable_pbr=True, texture_prompt=m['texture'], texture_resolution='2k',
                                          target_formats=['glb']))
    t = meshy.wait('text-to-3d', rid)
    if t['status'] != 'SUCCEEDED':
        return nome, 'refine fallita: %s' % t.get('task_error')
    meshy.download(t['model_urls']['glb'], glb)
    if t.get('thumbnail_url'):
        meshy.download(t['thumbnail_url'], os.path.join(OUT, nome + '_anteprima.png'))
    with open(os.path.join(OUT, nome + '.json'), 'w') as f:
        json.dump(dict(preview=pid, refine=rid, prompt=m['prompt'], texture=m['texture']), f, indent=1)
    return nome, 'ok'


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    with cf.ThreadPoolExecutor(6) as ex:
        for nome, esito in ex.map(fai, sys.argv[1:] or list(MODELLI)):
            print(nome, esito, flush=True)
