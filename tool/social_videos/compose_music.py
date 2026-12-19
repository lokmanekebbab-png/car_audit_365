import mido,random
random.seed(3)
def mk(name,bpm,build,bars):
    mid=mido.MidiFile(ticks_per_beat=480);tr=[mido.MidiTrack() for _ in range(16)]
    for t in tr: mid.tracks.append(t)
    tr[0].append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(bpm)))
    ev={}  # canal -> liste (temps_beats, msg)
    def note(ch,t,p,d,v=90):
        ev.setdefault(ch,[]).append((t,mido.Message('note_on',channel=ch,note=p,velocity=v)))
        ev.setdefault(ch,[]).append((t+d,mido.Message('note_off',channel=ch,note=p,velocity=0)))
    def prog(ch,pg): ev.setdefault(ch,[]).append((-1,mido.Message('program_change',channel=ch,program=pg)))
    def cc(ch,c,v): ev.setdefault(ch,[]).append((-1,mido.Message('control_change',channel=ch,control=c,value=v)))
    build(note,prog,cc,bars)
    for ch,L in ev.items():
        L.sort(key=lambda e:(e[0],e[1].type=='note_on'));last=0;T=tr[ch+1 if ch<15 else 15]
        for t,m in L:
            t=max(t,0);dt=int(round((t-last)*480));m.time=dt;T.append(m);last=t
    mid.save(name)

def lofi(note,prog,cc,bars):
    prog(0,4);prog(1,33);prog(2,89);cc(0,91,70);cc(2,7,60)
    ch=[[57,60,64,67],[53,57,60,64],[48,52,55,59],[55,59,62,64]];bs=[45,41,36,43]
    for b in range(bars):
        t=b*4;c=ch[b%4]
        for i,p in enumerate(c):note(0,t+i*0.03,p,3.6,62)
        note(0,t+2.5,c[-1]+12,1,45)
        note(2,t,c[0]-12,4,40);note(2,t,c[2],4,35)
        note(1,t,bs[b%4],1.4,95);note(1,t+1.5,bs[b%4],.4,75);note(1,t+2.5,bs[b%4]+7,1,85)
        for k in(0,2.5):note(9,t+k,36,.2,100)
        for k in(1,3):note(9,t+k,38,.2,80)
        for k in range(8):note(9,t+k*.5+(0.06 if k%2 else 0),42,.1,50+random.randint(0,15))
def orient(note,prog,cc,bars):
    prog(0,24);prog(1,38);prog(2,48);cc(0,91,50);cc(2,7,55)
    D=50;sc=[0,1,4,5,7,8,10,12];mel=[7,8,7,5,4,5,4,1,0,1,4,5,7,5,4,0]
    for b in range(bars):
        t=b*4;root=[D,D,D-2,D-5][b%4]
        note(2,t,root,4,45);note(2,t,root+4 if b%4<2 else root+3,4,40);note(2,t,root+7,4,40)
        note(1,t,root-24,.9,110);note(1,t+1.5,root-24,.5,90);note(1,t+3,root-12,.5,90)
        if b>=2:
            for k in range(8):
                i=mel[(b*8+k)%16];note(0,t+k*.5,D+12+sc[sc.index(i) if i in sc else 0] if False else D+12+i,.45,80 if k%2==0 else 65)
        # darbouka : dum (conga grave) tek (bongo aigu)
        for k,p,v in[(0,64,110),(1,62,80),(1.5,62,70),(2,64,105),(2.5,61,75),(3,62,85),(3.5,61,70),(3.75,61,60)]:note(9,t+k,p,.15,v)
        note(9,t,36,.2,90);note(9,t+2,36,.2,80)
        for k in range(4):note(9,t+k+.5,54,.1,45)
def energie(note,prog,cc,bars):
    prog(0,0);prog(1,38);prog(2,50);cc(0,91,40);cc(2,7,50)
    ch=[[57,60,64],[53,57,60],[48,52,55],[55,59,62]];bs=[33,29,36,31]
    for b in range(bars):
        t=b*4;c=ch[b%4]
        for k in(0,.75,1.5,2.5,3.25):
            for p in c:note(0,t+k,p+12,.3,72)
        for p in c:note(2,t,p,4,40)
        for k in range(8):note(1,t+k*.5,bs[b%4]+(12 if k%2 else 0),.4,100)
        for k in range(4):note(9,t+k,36,.2,105)
        for k in(1,3):note(9,t+k,39,.2,85)
        for k in range(4):note(9,t+k+.5,46,.15,55)
mk('lofi.mid',86,lofi,14);mk('orient.mid',96,orient,16);mk('energie.mid',118,energie,18)
