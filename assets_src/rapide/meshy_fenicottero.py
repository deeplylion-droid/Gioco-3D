"""Il fenicottero di plastica scolorito (un modello solo; le pose della testa le fa il gioco). python3 assets_src/rapide/meshy_fenicottero.py"""
import os, sys, json
qui = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(qui, '../../tools'))
import meshy
P = ('A vintage plastic lawn flamingo ornament, blow-molded hollow plastic, standing on two thin straight steel rods for legs, long S-curved neck, '
     'head facing forward with small hooked beak, folded wing feathers molded in relief on the body. Realistic prop.')
T = ('sun-bleached faded plastic, almost bone white with a faint warm yellowed tint, chalky surface, fine cracks, mold seam line along the back, salt stains, '
     'dark grey painted beak tip, rusty steel rod legs. No pink colour at all.')
pid = meshy.create('text-to-3d', dict(mode='preview', prompt=P, ai_model='meshy-7.1', target_polycount=12000, should_remesh=True, topology='triangle'))
meshy.wait('text-to-3d', pid)
rid = meshy.create('text-to-3d', dict(mode='refine', preview_task_id=pid, texture_prompt=T, enable_pbr=True))
t = meshy.wait('text-to-3d', rid)
json.dump({'preview': pid, 'refine': rid, 'prompt': P, 'texture': T}, open(os.path.join(qui, 'meshy/fenicottero.json'), 'w'), indent=1)
print(meshy.download(t['model_urls']['glb'], os.path.join(qui, 'meshy/fenicottero_grezzo.glb')))
