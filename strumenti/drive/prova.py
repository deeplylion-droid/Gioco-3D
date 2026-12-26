# prova la cella con un finto Colab e un finto GitHub che fa cadere la linea
import hashlib, http.server, json, os, sys, tempfile, threading, types, contextlib, io, shutil
DATI = os.urandom(45 * 1024 * 1024 + 123)
cadute = {'n': 0, 'quante': 0}; richieste = []
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        richieste.append((self.path, self.headers.get('Range')))
        if self.path == '/r/releases/latest':
            self.send_response(302); self.send_header('Location', '/r/releases/tag/v9.9.9'); self.send_header('Content-Length', '0'); self.end_headers(); return
        if self.path == '/r/releases/tag/v9.9.9':
            self.send_response(200); self.send_header('Content-Length', '2'); self.end_headers(); self.wfile.write(b'ok'); return
        if self.path == '/r/releases/download/v9.9.9/JillyJubilee-windows-v9.9.9.exe':
            self.send_response(302); self.send_header('Location', '/oggetto?firma=1'); self.send_header('Content-Length', '0'); self.end_headers(); return
        if self.path.startswith('/oggetto'):
            da = 0; R = self.headers.get('Range')
            if R: da = int(R.split('=')[1].rstrip('-'))
            if da >= len(DATI): self.send_response(416); self.send_header('Content-Length', '0'); self.end_headers(); return
            self.send_response(206 if R else 200); self.send_header('Content-Length', str(len(DATI) - da)); self.end_headers()
            fine = len(DATI)
            if cadute['n'] < cadute['quante'] and (R or cadute['n'] > 0 or cadute.get('letta')):
                cadute['n'] += 1; fine = min(len(DATI), da + 11 * 1024 * 1024)
            cadute['letta'] = True
            try: self.wfile.write(DATI[da:fine])
            except OSError: pass
            self.close_connection = True; return
        self.send_response(404); self.end_headers()
s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H); threading.Thread(target=s.serve_forever, daemon=True).start()
os.environ['no_proxy'] = '127.0.0.1'
nb = json.load(open('drive.ipynb', encoding='utf-8')); codice = ''.join(nb['cells'][1]['source'])
assert codice.rstrip('\n') == open('cella.py', encoding='utf-8').read().rstrip('\n')
def giro(nome, quante=0, prima=None, liberi=None):
    T = tempfile.mkdtemp(); fatti = []
    drive = types.SimpleNamespace(mount=lambda p: (os.makedirs(p + '/MyDrive', exist_ok=True), fatti.append('mount')), flush_and_unmount=lambda: fatti.append('flush'))
    g = types.ModuleType('google'); c = types.ModuleType('google.colab'); c.drive = drive; g.colab = c
    sys.modules['google'] = g; sys.modules['google.colab'] = c
    cadute.update(n=0, quante=quante, letta=False); richieste.clear()
    k = codice.replace('https://github.com/deeplylion-droid/Gioco-3D', f'http://127.0.0.1:{s.server_port}/r').replace('/content', T).replace('time.sleep(3)', 'time.sleep(0)')
    if liberi is not None: k = k.replace("shutil.disk_usage(", "(lambda _p: types.SimpleNamespace(free=%d))(" % liberi); k = 'import types\n' + k
    if prima: prima(T)
    o = io.StringIO()
    with contextlib.redirect_stdout(o): exec(compile(k, 'cella', 'exec'), {})
    f = T + '/drive/MyDrive/Jilly Jubilee/JillyJubilee-windows-v9.9.9.exe'
    ok = os.path.exists(f) and open(f, 'rb').read() == DATI and fatti == ['mount', 'flush'] and not os.path.exists(T + '/JillyJubilee-windows-v9.9.9.exe')
    print('ok ' if ok else 'NO ', nome, '| richieste all\'oggetto:', sum(1 for r in richieste if r[0].startswith('/oggetto')), '| cadute:', cadute['n'])
    if '-v' in sys.argv: print(o.getvalue().replace('\r', '\n'))
    shutil.rmtree(T); return o.getvalue()
giro('tutto liscio'); a = giro('la linea cade tre volte', 3); assert 'riprendo da' in a
def gia(T): os.makedirs(T + '/drive/MyDrive/Jilly Jubilee'); open(T + '/drive/MyDrive/Jilly Jubilee/JillyJubilee-windows-v9.9.9.exe', 'wb').write(DATI)
assert 'C’è già' in giro('già nel Drive', prima=gia)
def meta(T): open(T + '/JillyJubilee-windows-v9.9.9.exe', 'wb').write(DATI)
giro('scaricato intero da un giro interrotto', prima=meta)
def mezzo(T): open(T + '/JillyJubilee-windows-v9.9.9.exe', 'wb').write(DATI[:20_000_000])
giro('scaricato a metà da un giro interrotto', prima=mezzo)
assert 'Attenzione' in giro('Drive pieno: avvisa', liberi=1000)
