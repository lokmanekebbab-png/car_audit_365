import mido,random
exec(open('compose.py').read().split("def lofi")[0])
def trap(note,prog,cc,bars):
    prog(0,1);prog(1,38);prog(2,89);cc(0,91,60);cc(2,7,50)
    ch=[[52,55,59],[48,52,55],[50,53,57],[47,50,55]];bs=[28,24,26,23]
    for b in range(bars):
        t=b*4;c=ch[b%4]
        for k,o in enumerate([0,.75,1.5,2,3,3.5]):note(0,t+o,c[k%3]+12,.35,70)
        for p in c:note(2,t,p,4,35)
        note(1,t,bs[b%4],1.4,120);note(1,t+1.75,bs[b%4],.5,105);note(1,t+2.75,bs[b%4]+12,.6,100)
        for k in(0,1.75,2.75):note(9,t+k,36,.2,115)
        note(9,t+2,39,.2,95);note(9,t+2,38,.2,70)
        # charlestons avec roulements
        k=0
        while k<4:
            if b%2 and k in(3,3.5):
                for r in range(4):note(9,t+k+r*.125,42,.06,55+r*8)
                k+=.5
            else:note(9,t+k,42,.1,60+random.randint(0,15));k+=.5
        if b%4==3:note(9,t+3.75,46,.3,60)
mk('trap.mid',140/2*1.0+0,trap,14)
