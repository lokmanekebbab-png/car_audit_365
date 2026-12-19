import mido,random,sys
exec(open('compose.py').read().split("def lofi")[0])
def chill(lead,pad,chords,basses,swing,hat_vel,mel=None):
    def f(note,prog,cc,bars):
        prog(0,lead);prog(1,33);prog(2,pad);cc(0,91,75);cc(2,7,55)
        for b in range(bars):
            t=b*4;c=chords[b%len(chords)];bs=basses[b%len(basses)]
            for i,p in enumerate(c):note(0,t+i*0.04,p,3.5,58)
            if mel and b>=2:
                for k,(o,d) in enumerate(mel[b%len(mel)]):note(0,t+o,c[-1]+12+d,.5,48)
            note(2,t,c[0]-12,4,38);note(2,t,c[1],4,32)
            note(1,t,bs,1.4,95);note(1,t+1.75,bs,.3,70);note(1,t+2.5,bs+7,1,85)
            for k in(0,1.75,2.5):note(9,t+k,36,.2,95)
            for k in(1,3):note(9,t+k,38 if b%2 else 40,.2,70)
            for k in range(8):note(9,t+k*.5+(swing if k%2 else 0),42,.1,hat_vel+random.randint(0,12))
            if b%4==3:note(9,t+3.5,49,1,40)
    return f
# T2 : guitare nylon + vibraphone, Dm9 G13 Cmaj9 A7
mk('chill2.mid',80,chill(24,11,[[50,53,57,60,64],[55,59,64,65],[48,52,55,59,62],[57,61,64,67]],[38,43,36,45],.08,40,
   [[(0.5,0),(1,-3),(1.5,-5)],[(2,2),(2.5,0)],[(0.5,-1),(1.5,-3)],[(1,1),(3,-2)]]),15)
# T3 : vibraphone + flûte douce, Em7 Cmaj7 G D/F#
mk('chill3.mid',92,chill(11,73,[[52,55,59,62],[48,52,55,59],[55,59,62,66],[54,57,62,64]],[40,36,43,42],.05,45,
   [[(0,0),(.75,-2),(1.5,-5),(3,-3)],[(1,0),(2,2)],[(0.5,-4),(2.5,-2)],[(0,-1),(1,-3),(2,-5)]]),16)
