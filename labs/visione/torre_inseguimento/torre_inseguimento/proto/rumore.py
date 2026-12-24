import numpy as np, struct, zlib
rng=np.random.default_rng(7); N=512
f=np.zeros((N,N))
fx=np.fft.fftfreq(N)[:,None]*N; fy=np.fft.fftfreq(N)[None,:]*N
r=np.sqrt(fx**2+fy**2); r[0,0]=1
sp=(rng.normal(size=(N,N))+1j*rng.normal(size=(N,N)))/r**1.25; sp[0,0]=0; sp[r<4]=0
f=np.real(np.fft.ifft2(sp)); f=(f-f.mean())/f.std(); f=np.clip(0.5+f*0.19,0,1)
a=(f*255).astype(np.uint8)
raw=b''.join(b'\0'+a[i].tobytes() for i in range(N))
def ch(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
open('rumore.png','wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',N,N,8,0,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b''))
