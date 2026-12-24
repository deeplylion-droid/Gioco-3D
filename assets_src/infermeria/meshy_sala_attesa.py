"""Modelli Meshy della sala d'attesa dell'infermeria («La sala d'attesa», squadra infermeria, 24 dicembre).
Uso: python3 assets_src/infermeria/meshy_sala_attesa.py [nomi...]
Gli stessi passi di meshy_infermeria.py (una forma, una texture PBR), nella stessa cartella meshy/.
I peluche sono senza occhi: i cerotti e l'occhio di gelatina li mette il gioco (sala_attesa.gd)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import meshy_infermeria as b
import concurrent.futures as cf

SENZA = ' The face is blank smooth fabric: absolutely no eyes, no buttons, only a small stitched nose or beak. Realistic.'
MIO = {
    'pel_coniglio': dict(prompt='Worn plush rabbit toy sitting upright on its bottom, legs forward, arms at its sides, two long '
                         'floppy ears, 40 cm, front view.' + SENZA,
                         texture='Faded pale pink plush fur, matted and pilled, white belly, seams, no eyes, grime.',
                         aspetti='N', polycount=9000),
    'pel_papera': dict(prompt='Worn plush duckling toy sitting upright, orange felt feet forward, small wings at its sides, 35 cm.' + SENZA,
                       texture='Faded yellow plush, matted, orange felt beak and feet, no eyes, grime.', aspetti='N', polycount=8000),
    'pel_polpo': dict(prompt='Worn plush octopus toy sitting, big round soft head, eight short stuffed tentacles spread on the '
                      'ground, 32 cm.' + SENZA,
                      texture='Faded mint green plush with pale spots, matted, seams, no eyes, grime.', aspetti='N', polycount=9000),
    'pel_elefante': dict(prompt='Worn plush baby elephant toy sitting upright, legs forward, big soft ears, short trunk, 38 cm.' + SENZA,
                         texture='Faded grey-blue corduroy plush, pink felt inside the ears, no eyes, grime.', aspetti='N', polycount=9000),
    'pel_foca': dict(prompt='Worn plush seal pup toy sitting upright leaning back, chubby, two flippers, 34 cm.' + SENZA,
                     texture='Faded cream white plush, matted, grey flippers, stitched nose, no eyes, grime.', aspetti='N', polycount=8000),
    'bambola_souvenir': dict(prompt='Souvenir cloth rag doll of a cartoon jellyfish lady, sitting: big round head with one single '
                             'huge round cyclops eye in the centre of the face, wavy bob hair made of pale lilac felt with a small '
                             'curl loop on top, simple long-sleeved felt dress with a wide bell-shaped jellyfish skirt with scalloped '
                             'hem, thin pink ribbon tentacles hanging below the skirt, 32 cm. Realistic toy.',
                             texture='Handmade felt toy: pale blue cloth face with embroidered pink iris and dark pupil, lilac hair, '
                             'violet skirt with pink stripes, magenta ribbons, faded, pilled, worn.', aspetti='N', polycount=12000),
    'seggiolina': dict(prompt='Small 1990s kindergarten chair, tubular steel legs and a rounded molded plastic seat and back, '
                       '55 cm tall. Realistic.', texture='Faded scratched plastic seat, white painted steel legs chipped with rust.',
                       aspetti='B', polycount=5000),
    'sedia_attesa': dict(prompt='1990s waiting room chair, tubular steel legs and a rounded molded plastic seat and back, no '
                         'armrests, 85 cm tall, adult size. Realistic.',
                         texture='Faded orange scratched plastic, white painted steel legs chipped with rust.', aspetti='N', polycount=6000),
    'giostrina': dict(prompt='Hanging baby crib mobile: a small wooden ring with six strings of different lengths, hanging from '
                      'them small felt sea animals: fish, starfish, shell, seahorse, whale, moon. 45 cm. Realistic.',
                      texture='Pastel felt animals, faded, wooden ring, cotton strings.', aspetti='N', polycount=9000),
    'sandaletti': dict(prompt='A pair of small children jelly sandals side by side, translucent plastic, 15 cm long. Realistic.',
                       texture='Translucent faded pink jelly plastic, scuffed, dirty.', aspetti='N', polycount=6000),
    'vassoio': dict(prompt='Stainless steel kidney dish tray, shallow rectangular medical tray 28 cm wide, empty. Realistic.',
                    texture='Dented stainless steel, water stains.', aspetti='N', polycount=2500),
}
b.MODELLI.clear(); b.MODELLI.update(MIO)
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(6) as ex:
        for r in ex.map(b.fai, sys.argv[1:] or list(MIO)):
            print(*r, flush=True)
