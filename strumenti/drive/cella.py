#@title 👈 Premi il triangolo qui a sinistra { display-mode: "form" }
import http.client, os, shutil, time, urllib.request
from google.colab import drive

REPO = 'https://github.com/deeplylion-droid/Gioco-3D'
CARTELLA = '/content/drive/MyDrive/Jilly Jubilee'
MB = 1024 * 1024


def scarica(url, dove):
    """Scarica un file grande; se la rete cade riprende da dove era arrivato."""
    with urllib.request.urlopen(url, timeout=60) as r:
        totale = int(r.headers['Content-Length'])
    prove = 0
    while (fatto := os.path.getsize(dove) if os.path.exists(dove) else 0) != totale:
        if fatto > totale:
            os.remove(dove)
            continue
        if prove:
            print(f'\n   La rete è caduta: riprendo da {fatto // MB} MB (prova {prove} di 20).')
            time.sleep(3)
        if prove > 20:
            raise RuntimeError('La rete continua a cadere. Riprova più tardi: premi di nuovo il triangolo.')
        prove += 1
        try:
            chiesta = urllib.request.Request(url, headers={'Range': f'bytes={fatto}-'} if fatto else {})
            with urllib.request.urlopen(chiesta, timeout=60) as r:
                if r.status != 206:      # (il server riparte da capo: anche noi)
                    fatto = 0
                with open(dove, 'ab' if fatto else 'wb') as f:
                    while pezzo := r.read(8 * MB):
                        f.write(pezzo)
                        fatto += len(pezzo)
                        print(f'\r   {fatto // MB} di {totale // MB} MB', end='', flush=True)
        except (OSError, http.client.HTTPException):
            pass
    print()
    return totale


print('1 di 4 · Collego il tuo Google Drive. Nella finestra che si apre scegli il tuo account e dai il permesso.')
drive.mount('/content/drive')

print('2 di 4 · Cerco l’ultima versione e la scarico da GitHub.')
versione = urllib.request.urlopen(REPO + '/releases/latest', timeout=60).geturl().rstrip('/').split('/')[-1]
nome = f'JillyJubilee-windows-{versione}.exe'
print('  ', nome)
qui, la = '/content/' + nome, os.path.join(CARTELLA, nome)
peso = scarica(f'{REPO}/releases/download/{versione}/{nome}', qui)

if os.path.exists(la) and os.path.getsize(la) == peso:
    print('3 di 4 · C’è già, intero: non lo ricopio.')
else:
    print('3 di 4 · Lo copio nel tuo Drive.')
    liberi = shutil.disk_usage('/content/drive').free
    if liberi < peso:
        print(f'   Attenzione: sul tuo Drive sembrano liberi solo {liberi // MB} MB, e ne servono {peso // MB}.')
    os.makedirs(CARTELLA, exist_ok=True)
    shutil.copyfile(qui, la)

print('4 di 4 · Aspetto che Google finisca di salvarlo. Può volerci qualche minuto: non chiudere la pagina.')
drive.flush_and_unmount()
os.remove(qui)
print(f'\nFATTO. Apri Google Drive, cartella «Jilly Jubilee»: dentro c’è {nome} ({peso / 1e9:.1f} GB).')
