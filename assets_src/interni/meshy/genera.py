"""Oggetti degli interni della build di stupore: la stoffa («i grandi di asciugamano») e poche cose di bordo.
Meshy text-to-3d (preview + refine PBR). Uso: python3 genera.py [nome ...]"""
import json, os, sys, concurrent.futures as cf
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '../../../tools'))
import meshy

SPUGNA = ' Thick white terry cloth cotton with visible loops, a single thin light-blue stripe near each hem, soft rolled folds. Photorealistic, clean and dry, no text, no logos.'
VECCHIO = ' Realistic, worn, 1990s cruise ship, game asset, no text, no logos.'
OGGETTI = {
    'cigno': ('A bath towel folded into a swan, cruise ship cabin towel animal, elegant long curved neck made of a tightly rolled towel, folded body with layered pleats as wings, no eyes.' + SPUGNA, 9000),
    'testa': ('A human-size mannequin head made only of a white bath towel tightly wrapped into an oval ball, smooth blank front with no facial features, towel folds gathered at the back, neck tied with a cotton bathrobe belt.' + SPUGNA, 6000),
    'lui': ('A headless man-shaped dummy made of rolled white bath towels, lying flat on its back, torso with two arms made of rolled towels folded on the belly, wearing an open hawaiian shirt with big red hibiscus flowers, wrists tied with cotton cords, ends at the waist.' + SPUGNA, 12000),
    'lei': ('A headless woman-shaped dummy made of rolled white bath towels, lying flat on its back, torso with two arms made of rolled towels resting at the sides, wearing a pale pink satin nightgown and a pearl necklace, wrists tied with cotton cords, ends at the waist.' + SPUGNA, 12000),
    'guardiano': ('A person-shaped dummy made of rolled white bath towels sitting upright on an invisible chair, arms made of rolled towels, one forearm resting forward on an invisible desk, round towel head with a smooth blank face, wearing a white sailor lifeguard cap and a red sleeveless vest, joints tied with cotton cords.' + SPUGNA, 16000),
    'figura_meta': ('An unfinished human-shaped dummy made of rolled and folded white bath towels sitting upright, only head, torso and two arms, no legs, one arm ends without a hand, round head with a smooth blank face, wearing a bright orange foam life vest with black straps, some towel ends still loose and unrolled.' + SPUGNA, 16000),
    'mucchio': ('A soft messy heap of several crumpled white bath towels on the floor, damp.' + SPUGNA, 8000),
    'scarpe_lui': ('A pair of brown leather men dress loafers side by side, worn.' + VECCHIO, 6000),
    'scarpe_lei': ('A pair of women dark red leather shoes with low heel side by side, worn.' + VECCHIO, 6000),
    'regalo': ('A bulky present the size of a backpack, wrapped in a soft striped beach towel with wide red and white stripes, gathered at the top and tied with a big yellow ribbon bow, a small blank square paper tag hanging from the ribbon.' + VECCHIO, 10000),
    'telo_terra': ('A crumpled beach towel with wide red and white stripes lying in a loose heap on the floor, with a yellow ribbon untied on top.' + VECCHIO, 8000),
    'mani': ('Two small child hands side by side gripping over the edge of a thin horizontal metal bar from behind, only the four fingers of each hand visible in front curled over the bar, slightly dirty skin, turquoise wax crayon under the short fingernails, hands end at the wrists. Photorealistic, no text, no logos.', 14000),
    'carrello': ('A narrow hotel housekeeping laundry cart, chrome tube frame on four small wheels, off-white canvas bag hanging from the frame, a few folded white towels on the top shelf.' + VECCHIO, 12000),
}


def fai(nome):
    out = os.path.join(QUI, nome + '.glb')
    if os.path.exists(out):
        return nome, 'esiste'
    prompt, poly = OGGETTI[nome]
    pid = meshy.create('text-to-3d', dict(mode='preview', prompt=prompt[:790], ai_model='meshy-7', topology='triangle', target_polycount=poly, should_remesh=True))
    p = meshy.wait('text-to-3d', pid)
    if p['status'] != 'SUCCEEDED':
        return nome, 'preview ' + p['status']
    rid = meshy.create('text-to-3d', dict(mode='refine', preview_task_id=pid, enable_pbr=True, texture_resolution='2k'))
    r = meshy.wait('text-to-3d', rid)
    json.dump(dict(preview=pid, refine=rid, prompt=prompt, status=r['status']), open(os.path.join(QUI, nome + '.json'), 'w'), indent=1)
    if r['status'] != 'SUCCEEDED':
        return nome, 'refine ' + r['status']
    meshy.download(r['model_urls']['glb'], out)
    return nome, 'ok'


if __name__ == '__main__':
    with cf.ThreadPoolExecutor(5) as ex:
        for n, s in ex.map(fai, sys.argv[1:] or list(OGGETTI)):
            print(n, s, flush=True)
