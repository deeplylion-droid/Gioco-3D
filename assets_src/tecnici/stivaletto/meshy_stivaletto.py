"""Lo stivaletto di gomma da bambino della fila davanti al cuore (sei paia, una tinta per bambino).
Uso: python3 assets_src/tecnici/stivaletto/meshy_stivaletto.py  -> grezzo.glb (poi rifinisci_stivaletto.py)"""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '../../../tools'))
import meshy
QUI = os.path.dirname(os.path.abspath(__file__))
P = ("a single small child's rubber rain boot, wellington boot for a five year old, plain glossy white rubber, short shaft, "
     "wide round toe, thick ribbed sole, raised rim at the top opening, hollow open shaft, small pull loop at the back, slightly "
     "worn and scuffed, wet, realistic game prop, standing upright, one boot only, no text, no logo")
t = meshy.create('text-to-3d', {'mode': 'preview', 'prompt': P, 'ai_model': 'latest', 'topology': 'triangle',
                                'target_polycount': 12000, 'should_remesh': True})
r = meshy.wait('text-to-3d', t)
print('anteprima', r['status'], r.get('task_error'))
t2 = meshy.create('text-to-3d', {'mode': 'refine', 'preview_task_id': t, 'enable_pbr': True,
                                 'texture_prompt': 'plain white glossy rubber, light scuffs and dirty water marks near the sole, no text'})
r = meshy.wait('text-to-3d', t2)
print('texture', r['status'], r.get('task_error'))
json.dump({'preview': t, 'refine': t2, 'prompt': P}, open(os.path.join(QUI, 'meshy.json'), 'w'), indent=1)
meshy.download(r['model_urls']['glb'], os.path.join(QUI, 'grezzo.glb'))
meshy.download(r['thumbnail_url'], os.path.join(QUI, 'anteprima.png'))
