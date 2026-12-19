import json,wave,numpy as np,sys
S=json.load(open(sys.argv[4] if len(sys.argv)>4 else 'timeline.json'));SR=24000
vid,mus_name,out=sys.argv[1],sys.argv[2],sys.argv[3]
def rd(f):
    w=wave.open(f);a=np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768
    return a.reshape(-1,w.getnchannels()).mean(1)
v=[s for s in S if s['id']==vid][0]
n=int((v['total']+.2)*SR);voice=np.zeros(n,np.float32);t=np.arange(n)/SR
for s in v['tl']:
    a=rd(s['voice']);a=a/(np.abs(a).max()+1e-6)*.9;i=int(s['vo']*SR);voice[i:i+len(a)]+=a[:n-i]
m=rd(f'music/{mus_name}.wav');m=np.tile(m,int(n/len(m))+1)[:n];m=m/(np.abs(m).max()+1e-6)
envv=np.convolve(np.abs(voice),np.ones(2400)/2400,'same');duck=1-.55*np.clip(envv*12,0,1)
fade=np.minimum(1,np.minimum(t/.2,(t[-1]-t)/1.5))
mix=voice+m*.38*duck*fade;mix=np.clip(mix/np.abs(mix).max()*.95,-1,1)
w=wave.open(out,'w');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((mix*32767).astype(np.int16).tobytes());w.close()
