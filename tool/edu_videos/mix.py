import json,wave,numpy as np,sys
S=json.load(open('timeline.json'));SR=24000
def rd(f):
    w=wave.open(f);a=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768;return a
for v in S:
    n=int((v['total']+.3)*SR);out=np.zeros(n,np.float32)
    for s in v['tl']:
        a=rd(s['voice']);a=a/ (np.abs(a).max()+1e-6)*.85;i=int(s['vo']*SR);out[i:i+len(a)]+=a[:n-i]
    t=np.arange(n)/SR
    # nappe douce : accords Am F C G, 4 s chacun
    ch=[[220,261.6,329.6],[174.6,220,261.6],[130.8,196,261.6],[196,246.9,293.7]]
    pad=np.zeros(n,np.float32)
    for k in range(int(v['total']//4)+1):
        a0=int(k*4*SR);a1=min(n,int((k+1)*4*SR)+SR//2)
        if a0>=n:break
        tt=t[a0:a1]-t[a0];env=np.minimum(1,tt/1.2)*np.minimum(1,(a1/SR-t[a0:a1])/0.8)
        for f in ch[k%4]:
            pad[a0:a1]+=(np.sin(2*np.pi*f*tt)+.3*np.sin(2*np.pi*2*f*tt))*env
    pad=pad/np.abs(pad).max()*.07
    fade=np.minimum(1,np.minimum(t/1.5,(t[-1]-t)/1.5))
    mix=np.clip(out+pad*fade,-1,1)
    w=wave.open(f"out/{v['id']}.wav",'w');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((mix*32767).astype(np.int16).tobytes());w.close()
    print(v['id'],len(mix)/SR)
