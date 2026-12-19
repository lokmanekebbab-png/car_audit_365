import json,wave,numpy as np
S=json.load(open('timeline.json'));SR=24000
def rd(f):
    w=wave.open(f);return np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768
rng=np.random.default_rng(1)
for v in S:
    n=int((v['total']+.2)*SR);voice=np.zeros(n,np.float32);t=np.arange(n)/SR
    for s in v['tl']:
        a=rd(s['voice']);a=a/(np.abs(a).max()+1e-6)*.9;i=int(s['vo']*SR);voice[i:i+len(a)]+=a[:n-i]
    bpm=104;beat=60/bpm;mus=np.zeros(n,np.float32)
    k_len=int(.25*SR);kt=np.arange(k_len)/SR;kick=np.sin(2*np.pi*(50+90*np.exp(-kt*30))*kt)*np.exp(-kt*12)
    h_len=int(.05*SR);hat=rng.standard_normal(h_len)*np.exp(-np.arange(h_len)/SR*90);hat=np.diff(np.concatenate([[0],hat]))
    nb=int(v['total']/beat)+1
    for b in range(nb):
        i=int(b*beat*SR)
        if i+k_len<n: mus[i:i+k_len]+=kick*.9
        j=int((b+.5)*beat*SR)
        if j+h_len<n: mus[j:j+h_len]+=hat*.25
    # basse + accords (Am F C G)
    roots=[110,87.3,130.8,98];bar=beat*4
    for k in range(int(v['total']/bar)+1):
        a0=int(k*bar*SR);a1=min(n,int((k+1)*bar*SR))
        if a0>=n:break
        tt=t[a0:a1]-t[a0];f=roots[k%4]
        env=np.minimum(1,tt/.05)*np.exp(-((tt%beat))*3)
        mus[a0:a1]+=.35*np.sign(np.sin(2*np.pi*f*tt))*env*.5
        for m in(2,2.52,3):mus[a0:a1]+=.12*np.sin(2*np.pi*f*m*tt)*np.minimum(1,tt/.3)
    # whoosh aux transitions
    for s in v['tl'][1:]:
        i=int(s['start']*SR);L=int(.35*SR)
        if i+L<n:
            w=rng.standard_normal(L)*np.hanning(L);w=np.convolve(w,np.ones(12)/12,'same');mus[i-L//2:i+L//2]+=w*.5
    mus=mus/np.abs(mus).max()
    # ducking sous la voix
    envv=np.convolve(np.abs(voice),np.ones(2400)/2400,'same');duck=1-.6*np.clip(envv*12,0,1)
    fade=np.minimum(1,np.minimum(t/.3,(t[-1]-t)/1.2))
    mix=voice+mus*.32*duck*fade
    mix=np.clip(mix/np.abs(mix).max()*.95,-1,1)
    w=wave.open(f"out/{v['id']}.wav",'w');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((mix*32767).astype(np.int16).tobytes());w.close();print(v['id'])
