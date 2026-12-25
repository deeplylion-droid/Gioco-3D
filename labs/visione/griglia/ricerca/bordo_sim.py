# «Sul bordo»: quante volte chi gioca se ne accorge? Sguardo finto: lavoro (rumore piccolo attorno al bersaglio) + occhiate.
import numpy as np
rng=np.random.default_rng(7); DT=1/60
def evento(dur, ang, ogni, lavoro_sigma=2.5, reaz=0.35, soglia=20., visto=10., tmin=0.15, vel=260.):
    n=int(dur/DT); yaw=0.; meta=0.; prossima=rng.exponential(ogni); t=0; nasconde=None; dentro=0.; ampiezza_tot=0
    for i in range(n+int(1.0/DT)):
        t=i*DT
        if t>=prossima:
            # occhiata: verso un lato a caso, 25-75 gradi, dura 0,5-1,2 s
            meta=rng.choice([-1,1])*rng.uniform(25,75); fine=t+rng.uniform(0.5,1.2); prossima=1e9; ritorno=fine
        if prossima==1e9 and t>ritorno: meta=0.; prossima=t+rng.exponential(ogni)
        passo=np.clip(meta-yaw,-vel*DT,vel*DT); yaw+=passo+rng.normal(0,lavoro_sigma)*np.sqrt(DT)*0.6
        if meta==0.: yaw+=-yaw*DT*3
        d=abs(yaw-ang)
        vivo=(nasconde is None and t<dur) or (nasconde is not None and t<nasconde)
        if not vivo: break
        if nasconde is None and d<soglia: nasconde=t+reaz+0.25   # reagisce, poi impiega un quarto di secondo a sparire
        if d<visto: dentro+=DT
    return dentro>=tmin
for ogni in (4,7,12):
    r=[]
    for k in range(4000): r.append(evento(rng.uniform(2.2,3.5), rng.choice([-1,1])*rng.uniform(33.5,44.5), ogni))
    p=np.mean(r); six=rng.binomial(6,p,100000)
    print(f"un'occhiata ogni {ogni:2d} s: se ne accorge {p*100:4.1f}% a volta | su sei: media {six.mean():.1f}, nessuna {np.mean(six==0)*100:.0f}%, almeno tre {np.mean(six>=3)*100:.0f}%")
