import mido,random,sys,json
exec(open('compose.py').read().split("def lofi")[0])
def style(kind,key,seed):
    R=random.Random(seed)
    maj=[[0,4,7,11],[9,12,16,19],[5,9,12,16],[7,11,14,17]];minr=[[0,3,7,10],[8,12,15,19],[3,7,10,14],[10,14,17,20]]
    prog=R.choice([maj,minr,[maj[0],maj[2],maj[1],maj[3]],[minr[0],minr[3],minr[1],minr[2]]])
    def f(note,prg,cc,bars):
        base=48+key
        inst={'chill':(4,33,89),'acoustique':(25,32,48),'pop':(0,38,50),'electro':(81,38,90),'afro':(11,33,88),'cinema':(48,43,49),'hiphop':(1,38,89),'orient':(24,38,48),'funk':(17,36,61),'piano':(0,32,49)}[kind]
        prg(0,inst[0]);prg(1,inst[1]);prg(2,inst[2]);cc(0,91,60);cc(2,7,50)
        sc=[0,1,4,5,7,8,10] if kind=='orient' else ([0,3,5,7,10] if prog is minr else [0,2,4,7,9])
        for b in range(bars):
            t=b*4;ch=[base+i for i in prog[b%4]];root=ch[0]-12
            for p in ch[:3]:note(2,t,p,4,36)
            if kind in('chill','piano','cinema'):
                for i,p in enumerate(ch):note(0,t+i*0.05,p,3.4,58)
                for k in range(4 if kind!='cinema' else 2):note(0,t+k*(1 if kind!='cinema' else 2)+.5,ch[R.randrange(4)]+12,.6,45)
            elif kind in('acoustique',):
                for k,o in enumerate([0,.5,1,1.5,2,2.5,3,3.5]):
                    for i,p in enumerate(ch[:3]):note(0,t+o+i*.015,p+(12 if k%2 else 0),.45,70 if k%2==0 else 50)
            elif kind=='funk':
                for o in(0,.75,1.5,2.25,3,3.5):
                    for p in ch:note(0,t+o,p+12,.18,70)
            else:
                pat=R.choice([[0,.75,1.5,2.5,3.25],[0,1,1.5,2.5,3],[.5,1.5,2.5,3.5]])
                for o in pat:
                    for p in ch[:3]:note(0,t+o,p+12,.3,62)
            if b>=2 and kind in('pop','electro','afro','orient','hiphop','funk'):
                for k in range(8):
                    if R.random()<.55:note(0,t+k*.5,base+24+sc[R.randrange(len(sc))],.4,55)
            # basse
            bp={'hiphop':[0,1.75,2.75],'afro':[0,1.5,3],'electro':[.5,1.5,2.5,3.5],'funk':[0,.75,1.5,2,3,3.5]}.get(kind,[0,2,2.5])
            for o in bp:note(1,t+o,root-(12 if kind in('hiphop','electro') else 0),.5,100)
            # batterie
            if kind=='cinema':
                note(9,t,47,.5,70);note(9,t+2,45,.5,60)
                if b%2:note(9,t+3.5,49,1,45)
            elif kind=='afro':
                for o in(0,1,2,3):note(9,t+o,36,.2,100)
                for o in(.75,1.5,2.75,3.5):note(9,t+o,38,.2,80)
                for k in range(8):note(9,t+k*.5,70,.1,60)
            elif kind=='electro':
                for o in(0,1,2,3):note(9,t+o,36,.2,110)
                for o in(1,3):note(9,t+o,39,.2,80)
                for o in(.5,1.5,2.5,3.5):note(9,t+o,46,.2,60)
            elif kind=='orient':
                for o,p,v in[(0,64,110),(1,62,80),(1.5,62,70),(2,64,105),(2.5,61,75),(3,62,85),(3.5,61,70)]:note(9,t+o,p,.15,v)
                note(9,t,36,.2,80)
            elif kind=='piano':
                pass
            else:
                kp={'hiphop':[0,1.75,2.75],'funk':[0,1.5,2.75]}.get(kind,[0,2.5])
                for o in kp:note(9,t+o,36,.2,100)
                for o in(1,3):note(9,t+o,38 if kind!='chill' else 40,.2,78)
                st=.25 if kind in('hiphop',) else .5
                k=0
                while k<4:note(9,t+k,42,.08,50+R.randint(0,18));k+=st
            if b%4==3 and kind!='piano':note(9,t+3.5,49,1,40)
    return f
TEMPO={'chill':84,'acoustique':100,'pop':112,'electro':122,'afro':104,'cinema':76,'hiphop':72,'orient':96,'funk':108,'piano':80}
if __name__=='__main__':
    plan=json.load(open(sys.argv[1]))
    for name,(kind,key,seed) in plan.items():
        bpm=TEMPO[kind]+random.Random(seed).randint(-6,6)
        bars=int(45/(240/bpm))+1
        mk(f'{name}.mid',bpm,style(kind,key,seed),bars);print(name,kind,bpm)
