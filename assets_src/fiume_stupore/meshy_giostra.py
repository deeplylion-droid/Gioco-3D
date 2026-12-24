"""Modelli Meshy della giostra del fiume (build di stupore, docs/visione/reparti/risalita_fiume.md).
Uso: python3 assets_src/fiume_stupore/meshy_giostra.py [nomi...]
Preview (meshy-7.1, remesh) + refine con PBR, GLB in assets_src/fiume_stupore/meshy/."""
import concurrent.futures as cf, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools'))
import meshy

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(QUI, 'meshy')
NIENTE = ' No text, no letters, no logos.'
MODELLI = {
    'gambe': dict(
        prompt='A pair of adult human legs only, cut at the waist, sitting with knees bent and legs stretched forward side by side, '
               'slightly apart, as if sitting low in an inflatable tube. Baggy work trousers with deep fabric folds, '
               'heavy rubber rain boots with thick soles. No torso, no arms. Realistic.',
        texture='Soaked dark navy work trousers with water stains and seams, muddy worn olive-black rubber boots with orange '
                'soles, wet, grimy.' + NIENTE, polycount=22000),
    'pupazzo': dict(
        prompt='A scarecrow-like puppet bust: an old small life jacket, bulky foam panels with straps and buckles, stuffed '
               'with foam rubber sticking out of the arm holes, mounted on a vertical wooden broomstick, no head, no arms, no legs. '
               'Realistic.',
        texture='Sun-bleached white-grey canvas life vest, frayed webbing straps, yellowed foam rubber, twine, mildew.' + NIENTE,
        polycount=14000),
    'pupazzo_grande': dict(
        prompt='A scarecrow-like dummy: a large adult life jacket stuffed with foam rubber on a vertical thick wooden pole, with a '
               'dented zinc bucket hanging upside down on top as the head. No arms, no legs. Realistic.',
        texture='Dirty dark grey canvas life vest, frayed straps, dull zinc bucket with rust and dents.' + NIENTE, polycount=16000),
    'letto_ciambella': dict(
        prompt='A child-size makeshift bed: a thick round vinyl inner tube lying flat with a small quilted mattress on top, a '
               'plump little pillow at one end and a patchwork blanket neatly tucked in over a flat empty bed. Realistic.',
        texture='Faded vinyl tube, stained striped mattress, washed-out patchwork blanket with stars and moons, damp, dusty.' + NIENTE,
        polycount=20000),
    'lampada_wood': dict(
        prompt='Old theatre ultraviolet blacklight fixture: a long rectangular black metal housing with one thick dark violet '
               'fluorescent tube and side barn doors, two hanging brackets on top. Realistic.',
        texture='Chipped black painted metal, dust, rust at the edges, dark violet glass tube.' + NIENTE, polycount=8000),
    'barattolo_luce': dict(
        prompt='A footlight made by a child: an open tin can lying tilted on the ground with a small light bulb inside, the wire '
               'coming out of the back, tied with twine to a small wooden block. Realistic.',
        texture='Rusty tin can without label, dull metal, dirty glass bulb, brown twine.' + NIENTE, polycount=6000),
}


def fai(nome):
    m = MODELLI[nome]
    dst = os.path.join(OUT, nome + '.glb')
    if os.path.exists(dst):
        return nome, 'già fatto'
    t = meshy.wait('text-to-3d', meshy.create('text-to-3d', dict(mode='preview', prompt=m['prompt'][:800], ai_model='meshy-7.1',
        should_remesh=True, topology='triangle', target_polycount=m['polycount'])))
    if t['status'] != 'SUCCEEDED':
        return nome, t.get('task_error')
    r = meshy.wait('text-to-3d', meshy.create('text-to-3d', dict(mode='refine', preview_task_id=t['id'], enable_pbr=True,
        texture_prompt=m['texture'][:600])))
    if r['status'] != 'SUCCEEDED':
        return nome, r.get('task_error')
    meshy.download(r['model_urls']['glb'], dst)
    return nome, 'fatto'


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    with cf.ThreadPoolExecutor(6) as ex:
        for q in ex.map(fai, sys.argv[1:] or list(MODELLI)):
            print(*q, flush=True)
    print(meshy.balance()['balance'])
