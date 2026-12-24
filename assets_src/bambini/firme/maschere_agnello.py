"""La firma dell'agnellino: le chiazze del pelo scelte dall'autore il 18 ottobre (assets_src/agnello_fluo/maschere.py), più le
cuciture accese e i due bottoni neri (dal buio si leggono due buchi). Uso: python maschere_agnello.py (scrive in godot/assets/models/bambini/firme)."""
import os, cv2, numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..')); B = os.path.join(R, 'godot/assets/models/bambini')
# i bottoni nella texture 2048 del calmo; nel rivelato li copre già il colore scuro della texture
for nome, occhi in (('calmo', [(427, 1251), (435, 1461)]), ('rivelato', [])):
    pelo = cv2.imread(f'{B}/proposte_fluo/{nome}_pelo.png', 0).astype(np.float32) / 255
    cuc = cv2.imread(f'{B}/proposte_fluo/{nome}_cuciture.png', 0).astype(np.float32) / 255
    k = pelo.shape[0] / 2048
    buchi = np.zeros(pelo.shape, np.float32)
    for x, y in occhi:
        cv2.circle(buchi, (int(x * k), int(y * k)), int(50 * k), 1.0, -1)
        cv2.circle(cuc, (int(x * k), int(y * k)), int(60 * k), 0.0, -1)
    buchi = cv2.GaussianBlur(buchi, (0, 0), 7 * k)
    alone = cv2.GaussianBlur(cuc, (0, 0), 6 * k) * 0.8
    m = np.clip(pelo * 0.8 + cuc * 0.7 + alone, 0, 1) * (1 - np.clip(buchi * 1.4, 0, 1))
    r = lambda a: cv2.resize(a, (1024, 1024), interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{B}/firme/firma_agnello_{nome}.png', (np.dstack([r(m) * 0, r(m), r(m)]) * 255).astype(np.uint8))
