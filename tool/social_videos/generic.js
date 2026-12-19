// ---------- scènes génériques ----------
const SHOTS={};
function shotImg(n){if(!SHOTS[n]){const im=new Image();im.src='img/shots/'+n;SHOTS[n]=im;}return SHOTS[n];}
const P=()=>CUR_P||{};
function popIn(lt,cx,cy,fn,dl=0){const a=back((lt-dl)/0.45);if(a<=0)return;x.save();x.translate(cx,cy);x.scale(a,a);fn();x.restore();}
function label(s,cx,cy,col=Y,ink=INK,size=30){x.font=`700 ${size}px SG`;const w=x.measureText(s).width+40;rr(cx-w/2,cy-size*.95,w,size*1.9,14);x.fillStyle=col;x.fill();txt(s,cx,cy+1,size,ink,700);}
function smokeFx(sx,sy,col,lt){for(let i=0;i<14;i++){const p=((lt*.6+i/14)%1);const r=20+p*90;x.save();x.globalAlpha=(1-p)*.65;circle(sx-p*260+Math.sin(i*3+lt)*12,sy-p*90-i%3*6,r);x.fillStyle=col;x.fill();x.restore();}}
S.car=(lt,d)=>{const p=P();const drv=p.drive?Math.sin(lt*3)*4:0;
  if(p.frame){rr(110,520,500,380,26);x.fillStyle='#F5F5F2';x.fill();txt(p.frame,W/2,560,24,MUTE,700);}
  if(p.smoke)smokeFx(W/2-275,745,p.smoke,lt);
  if(p.drive){x.strokeStyle='#333';x.lineWidth=6;x.setLineDash([40,30]);x.lineDashOffset=lt*300;x.beginPath();x.moveTo(0,820);x.lineTo(W,820);x.stroke();x.setLineDash([]);}
  car(W/2,720+drv,p.frame?0.85:1.1,p.col||'#3A4048',{gloss:p.gloss?(lt*0.6)%1.4:undefined});
  if(p.gyro){const on=Math.floor(lt*4)%2;x.save();x.globalAlpha=.35;const g=x.createRadialGradient(on?140:580,520,10,on?140:580,520,260);g.addColorStop(0,on?RED:BLUE);g.addColorStop(1,'rgba(0,0,0,0)');x.fillStyle=g;x.fillRect(0,350,W,500);x.restore();}
  if(p.tag&&lt>.6){x.save();x.globalAlpha=seg(lt,.6,.9);label(p.tag,W/2,900);x.restore();}
  if(p.note){label(p.note,W/2,930,'#262626',WHITE,24);}
};
S.vin=(lt,d)=>{const p=P();const vin='VF1RFB00X56789012';const cw=37,sx=W/2-cw*17/2;
  rr(sx-20,600,cw*17+40,110,18);x.fillStyle=PANEL;x.fill();x.strokeStyle=LINE;x.lineWidth=2;x.stroke();
  for(let i=0;i<17;i++){const a=seg(lt,i*.04,i*.04+.3);const on=p.hl&&i>=p.hl[0]&&i<p.hl[1]&&lt>.8;
    if(on){rr(sx+i*cw+2,612,cw-4,86,8);x.fillStyle=Y;x.fill();}
    x.save();x.globalAlpha=a;txt(vin[i],sx+i*cw+cw/2,656+(1-a)*20,40,on?INK:WHITE,700);x.restore();}
  if(!p.hl){for(let i=0;i<17;i++){const k=Math.floor(lt*6)%17;if(i===k){x.strokeStyle=Y;x.lineWidth=3;rr(sx+i*cw+2,612,cw-4,86,8);x.stroke();}}txt('17',W/2,820,90,Y,700);txt('caractères',W/2,890,30,MUTE,500);}
  if(p.hl&&lt>.9){x.save();x.globalAlpha=seg(lt,.9,1.2);const cx=sx+(p.hl[0]+p.hl[1])/2*cw;x.strokeStyle=Y;x.lineWidth=3;x.beginPath();x.moveTo(cx,712);x.lineTo(cx,780);x.stroke();label(p.lab,Math.max(180,Math.min(540,cx)),820);x.restore();}
};
S.quiz=(lt,d)=>{const p=P();S.volant(lt*0.5);
  x.save();x.translate(0,0);
  p.opts.forEach((o,i)=>{const yy=900+i*0;const xx=130+i*230;const a=back((lt-.3-i*.15)/.4);if(a<=0)return;x.save();x.translate(xx,960);x.scale(a,a);
    const ok=p.ans===i&&lt>.8,no=p.ans!==undefined&&p.ans!==i&&lt>.8;
    rr(-105,-40,210,80,16);x.fillStyle=ok?Y:(no?'#222':PANEL);x.fill();x.strokeStyle=ok?Y:LINE;x.lineWidth=3;x.stroke();
    txt(o,0,2,26,ok?INK:(no?'#555':WHITE),700);x.restore();});
  x.restore();
  if(p.ans===undefined){const c=3-Math.floor(lt%3);x.save();x.globalAlpha=.9;circle(W/2,470,0);x.restore();}
};
S.list=(lt,d)=>{const p=P();const n=p.items.length;const step=Math.min(1.6,(d-1)/n);const h=Math.min(110,560/n);const y0=640-h*n/2;
  p.items.forEach((it,i)=>{const t0=.2+i*step;const a=seg(lt,t0,t0+.35);if(a<=0)return;const yy=y0+i*h+h/2;
    x.save();x.globalAlpha=a;x.translate((1-a)*-60,0);rr(70,yy-h/2+8,580,h-16,18);x.fillStyle=PANEL;x.fill();
    check(120,yy,24,!p.bad);
    const L=wrap(it,440,30,600);L.forEach((l,j)=>txt(l,165,yy+(j-(L.length-1)/2)*36,30,WHITE,600,'left'));x.restore();});
};
S.vs=(lt,d)=>{const p=P();const A=[p.a,true],B=[p.b,false];const items=p.flip?[A,B]:[A,B];
  items.forEach(([t,ok],i)=>{const a=back((lt-.2-i*.5)/.45);if(a<=0)return;x.save();x.translate(W/2,560+i*230);x.scale(a,a);
    rr(-280,-90,560,180,24);x.fillStyle=ok?'#1E1E10':'#1E1212';x.fill();x.strokeStyle=ok?Y:RED;x.lineWidth=4;x.stroke();
    check(-210,0,36,ok);const L=wrap(t,360,32,700);L.forEach((l,j)=>txt(l,-150,(j-(L.length-1)/2)*40,32,WHITE,700,'left'));x.restore();});
};
S.stat=(lt,d)=>{const p=P();const a=back(lt/.5);x.save();x.translate(W/2,660);x.scale(a,a);
  circle(0,0,230);x.fillStyle='rgba(255,212,0,0.08)';x.fill();x.strokeStyle=Y;x.lineWidth=6;x.beginPath();x.arc(0,0,230,-Math.PI/2,-Math.PI/2+Math.PI*2*seg(lt,.2,1.4));x.stroke();
  let f=96;x.font=`700 ${f}px SG`;while(x.measureText(p.n).width>400&&f>40){f-=4;x.font=`700 ${f}px SG`;}
  txt(p.n,0,-10,f,Y,700);const L=wrap(p.l,360,26,500);L.forEach((l,j)=>txt(l,0,70+j*32,26,WHITE,500));x.restore();};
S.price=(lt,d)=>{const p=P();const tilt=seg(lt,.8,1.6)*0.22;x.save();x.translate(W/2,600);
  x.fillStyle='#333';x.fillRect(-8,0,16,330);rr(-90,320,180,24,8);x.fill();
  x.rotate(-tilt);x.fillStyle=MET;x.fillRect(-260,-6,520,12);
  [[-220,p.a,Y,INK],[220,p.b,RED,WHITE]].forEach(([px,s,c,ink],i)=>{x.save();x.translate(px,0);x.rotate(tilt);x.strokeStyle=MET;x.lineWidth=3;x.beginPath();x.moveTo(0,0);x.lineTo(-60,120);x.moveTo(0,0);x.lineTo(60,120);x.stroke();
    rr(-90,120,180,20,8);x.fillStyle=MET;x.fill();const a=back((lt-.2-i*.4)/.4);if(a>0){x.save();x.translate(0,80);x.scale(a,a);rr(-100,-34,200,68,14);x.fillStyle=c;x.fill();txt(s,0,2,i?30:32,ink,700);x.restore();}x.restore();});
  x.restore();
  txt('rapport',W/2-220,790,24,MUTE,500);txt('réparation',W/2+220,830,24,MUTE,500);};
S.shot=(lt,d)=>{const p=P();const im=shotImg(p.img);const pw=330,ph=640,px=W/2-pw/2,py=330;
  const a=ease(lt/.5);x.save();x.translate(0,(1-a)*80);x.globalAlpha=a;
  rr(px-12,py-12,pw+24,ph+24,44);x.fillStyle='#000';x.fill();x.strokeStyle='#333';x.lineWidth=3;x.stroke();
  x.save();rr(px,py,pw,ph,34);x.clip();
  if(im.complete&&im.naturalWidth){const s=pw/im.naturalWidth,ih=im.naturalHeight*s;const sc=(p.scroll||0)*Math.max(0,ih-ph)*seg(lt,.8,d-.3);x.drawImage(im,px,py-sc,pw,ih);}
  if(p.type){const n=Math.floor(clamp((lt-.6)/1.6)*p.type.length);rr(px+12,py+ph*.715,pw-24,44,10);x.fillStyle='#111';x.fill();x.strokeStyle=Y;x.lineWidth=2;x.stroke();txt(p.type.slice(0,n)+(Math.floor(lt*3)%2?'|':''),W/2,py+ph*.715+23,20,WHITE,500);}
  x.restore();x.restore();
  if(lt>1.2&&!p.type){const k=seg(lt,1.2,1.5);x.save();x.globalAlpha=k;x.translate(W/2+200,py+120);x.rotate(.1);label('CarAudit365',0,0,Y,INK,22);x.restore();}
};
S.spot=(lt,d)=>{const p=P();
  car(W/2,720,1.15,'#3A6EA5');
  // portière avant légèrement différente
  x.save();x.translate(W/2,720);x.scale(1.15,1.15);x.beginPath();x.moveTo(36,-60);x.lineTo(150,-55);x.lineTo(150,25);x.lineTo(36,25);x.closePath();x.fillStyle='rgba(120,170,230,0.16)';x.fill();
  x.fillStyle='#1B2430';x.beginPath();x.moveTo(42,-60);x.lineTo(42,-113);x.lineTo(68,-113);x.quadraticCurveTo(110,-108,140,-60);x.closePath();x.fill();x.restore();
  if(!p.reveal){const c=3-Math.floor(clamp(lt-1,0,2.99));if(lt>1){popIn(lt%1,W/2,960,()=>{circle(0,0,60);x.fillStyle=Y;x.fill();txt(String(c),0,4,70,INK,700);});}}
  else{ring(W/2+108,700,95,lt);if(lt>.6){x.save();x.globalAlpha=seg(lt,.6,.9);label('repeinte',W/2,930,RED,WHITE);x.restore();}}
};
// ---------- icônes ----------
const IC={};
IC.warn=(lt,p)=>warn(0,0,1.8,lt);
IC.windshield=(lt,p)=>{x.fillStyle='#1B2430';x.beginPath();x.moveTo(-240,120);x.lineTo(-170,-120);x.lineTo(170,-120);x.lineTo(240,120);x.closePath();x.fill();x.strokeStyle=MET;x.lineWidth=10;x.stroke();
  rr(-230,90,120,34,6);x.fillStyle='#E8E8E8';x.fill();x.font='700 16px SG';x.fillStyle=INK;x.textAlign='left';x.fillText('VF1RFB00X5…',-222,108);ring(-170,107,70,lt);if(p.lab)label(p.lab,0,240,PANEL,WHITE,24);};
IC.scratch=(lt,p)=>{rr(-260,-60,520,120,14);x.fillStyle=MET;x.fill();txt('VF1RFB00X56789012',0,4,44,INK,700);const k=seg(lt,.4,1.4);x.strokeStyle='#5B6168';x.lineWidth=7;for(let i=0;i<9;i++){const xx=-90+i*24;x.beginPath();x.moveTo(xx,-50);x.lineTo(xx+40*k,50*k);x.stroke();}ring(20,0,120,lt);};
IC.plate=(lt,p)=>{rr(-250,-70,500,140,14);x.fillStyle=WHITE;x.fill();x.strokeStyle=INK;x.lineWidth=6;x.stroke();txt('00125 120 16',0,4,62,INK,700);if(lt>.8){x.save();x.globalAlpha=seg(lt,.8,1.1);x.rotate(-.2);label('NEUVE',190,-90,Y,INK,26);x.restore();}rr(-170,130,340,200,12);x.fillStyle='#E9E4D0';x.fill();for(let i=0;i<4;i++){x.fillStyle='#BDB7A0';x.fillRect(-140,160+i*36,280,10);} };
IC.clock=(lt,p)=>{circle(0,0,190);x.fillStyle=PANEL;x.fill();x.strokeStyle=Y;x.lineWidth=12;x.stroke();for(let i=0;i<12;i++){const a=i*Math.PI/6;x.fillStyle=MUTE;circle(Math.cos(a)*160,Math.sin(a)*160,7);x.fill();}
  x.strokeStyle=WHITE;x.lineCap='round';x.lineWidth=12;x.beginPath();x.moveTo(0,0);x.lineTo(Math.cos(lt*.5-1.5)*90,Math.sin(lt*.5-1.5)*90);x.stroke();x.lineWidth=7;x.strokeStyle=Y;x.beginPath();x.moveTo(0,0);x.lineTo(Math.cos(lt*6-1.5)*140,Math.sin(lt*6-1.5)*140);x.stroke();};
IC.talk=(lt,p)=>{rr(-250,-170,500,280,40);x.fillStyle=WHITE;x.fill();x.beginPath();x.moveTo(-120,105);x.lineTo(-170,200);x.lineTo(-40,105);x.fill();
  const q=p.quote||'?';let f=q.length>3?54:180;txt(q,0,-30,f,INK,700);};
IC.tire=(lt,p)=>{x.save();x.rotate(lt*.4);circle(0,0,220);x.fillStyle='#151515';x.fill();for(let i=0;i<24;i++){x.save();x.rotate(i*Math.PI/12);x.fillStyle='#262626';x.fillRect(-12,-222,24,40);x.restore();}circle(0,0,130);x.fillStyle=MET;x.fill();circle(0,0,40);x.fillStyle='#555';x.fill();for(let i=0;i<5;i++){x.save();x.rotate(i*Math.PI*2/5);rr(-14,-120,28,70,8);x.fillStyle='#7C848D';x.fill();x.restore();}x.restore();
  rr(40,-200,170,56,10);x.fillStyle=PANEL;x.fill();txt('DOT 2417',125,-171,26,Y,700);ring(125,-171,95,lt);};
IC.dot=(lt,p)=>{rr(-280,-90,560,180,24);x.fillStyle='#1A1A1A';x.fill();txt('DOT',-170,0,60,MUTE,700);const a=seg(lt,.4,.8),b=seg(lt,1.4,1.8);
  rr(-60,-60,130,120,14);x.fillStyle=a>0?'rgba(255,212,0,'+a+')':'#333';x.fill();txt('24',5,4,64,a>.5?INK:WHITE,700);
  rr(90,-60,130,120,14);x.fillStyle=b>0?'rgba(255,212,0,'+b+')':'#333';x.fill();txt('17',155,4,64,b>.5?INK:WHITE,700);
  if(a>0){x.save();x.globalAlpha=a;txt('semaine',5,140,28,WHITE,600);x.restore();}if(b>0){x.save();x.globalAlpha=b;txt('année 2017',155,190,28,WHITE,600);x.restore();}};
IC.engine=(lt,p)=>{const sh=p.noise?Math.sin(lt*40)*3:0;x.save();x.translate(sh,0);
  rr(-200,-110,400,220,24);x.fillStyle='#2B2B2B';x.fill();for(let i=0;i<4;i++){rr(-160+i*90,-170,60,70,10);x.fillStyle='#3A3A3A';x.fill();}rr(200,-40,60,80,10);x.fillStyle='#333';x.fill();rr(-260,-30,60,60,10);x.fill();
  circle(0,0,60);x.fillStyle='#1A1A1A';x.fill();x.drawImage(logo,-30,-30,60,60);x.restore();
  if(p.cold){for(let i=0;i<3;i++){x.save();x.translate(-150+i*150,-240+Math.sin(lt*2+i)*8);x.strokeStyle='#9CC7FF';x.lineWidth=6;for(let k=0;k<3;k++){x.rotate(Math.PI/3);x.beginPath();x.moveTo(-30,0);x.lineTo(30,0);x.stroke();}x.restore();}}
  if(p.noise){for(let k=0;k<3;k++){const r=(lt*1.5+k/3)%1;x.save();x.globalAlpha=1-r;x.strokeStyle=Y;x.lineWidth=6;x.beginPath();x.arc(270,0,40+r*120,-.7,.7);x.stroke();x.restore();}}
  if(p.bad){x.save();x.globalAlpha=.5+.5*pulse(lt,1.5);x.strokeStyle=RED;x.lineWidth=10;rr(-215,-185,430,310,30);x.stroke();x.restore();for(let i=0;i<6;i++){const q=(lt*.7+i/6)%1;x.save();x.globalAlpha=(1-q)*.6;circle(-120+i*50,-200-q*160,20+q*40);x.fillStyle='#777';x.fill();x.restore();}}};
IC.thermo=(lt,p)=>{rr(-260,-40,520,90,30);x.fillStyle='#3A6EA5';x.fill();txt('capot',0,4,28,WHITE,600);
  x.save();x.translate(0,-90+Math.sin(lt*2)*10);x.fillStyle='#E0B48A';rr(-60,-80,120,110,40);x.fill();x.restore();
  rr(200,-260,44,200,22);x.fillStyle=WHITE;x.fill();circle(222,-50,40);x.fill();const h=seg(lt,.4,1.6)*150;x.fillStyle=RED;rr(212,-70-h,20,h+20,10);x.fill();circle(222,-50,28);x.fill();};
IC.oilcap=(lt,p)=>{rr(-220,0,440,200,20);x.fillStyle='#2B2B2B';x.fill();const op=seg(lt,.3,1.0);
  x.save();x.translate(op*170,-op*150);x.rotate(op*.6);circle(0,0,90);x.fillStyle=Y;x.fill();txt('OIL',0,4,40,INK,700);
  if(p.mayo&&op>.5){x.save();x.globalAlpha=seg(lt,1,1.5);x.scale(1,.4);circle(0,180,70);x.fillStyle='#EDE6C8';x.fill();x.restore();}x.restore();
  circle(0,0,70);x.fillStyle='#111';x.fill();if(p.mayo){x.save();x.globalAlpha=seg(lt,1,1.5);circle(0,0,60);x.fillStyle='#E8DFC0';x.fill();x.restore();ring(0,0,100,lt);}};
IC.glass=(lt,p)=>{IC.windshield(lt,{});};
IC.glasscode=(lt,p)=>{rr(-260,-200,520,400,30);x.fillStyle='#1B2430';x.fill();const k=ease(lt/.6);x.save();x.translate(-120,90);x.scale(1+k,1+k);rr(-80,-40,160,80,10);x.fillStyle='rgba(255,255,255,0.12)';x.fill();
  x.font='700 14px SG';x.fillStyle=WHITE;x.textAlign='center';x.fillText('SECURIT',0,-12);x.fillText('• • • 6',0,10);x.fillText('DOT 43',0,28);x.restore();ring(-120,90,150,lt);};
IC.ship=(lt,p)=>{const b=Math.sin(lt*2)*6;x.save();x.translate(0,b);x.fillStyle='#2E2E2E';x.beginPath();x.moveTo(-260,40);x.lineTo(260,40);x.lineTo(200,140);x.lineTo(-220,140);x.closePath();x.fill();
  ['#B03A2E',Y,'#3B5B7A','#6B6F75',Y,'#B03A2E'].forEach((c,i)=>{rr(-210+i*70,-30-(i%2)*60,64,60,6);x.fillStyle=c;x.fill();});x.restore();
  x.strokeStyle='#2F7DE1';x.lineWidth=6;for(let i=0;i<3;i++){x.beginPath();for(let xx=-300;xx<=300;xx+=20)x.lineTo(xx,170+i*24+Math.sin(xx/30+lt*3+i)*6);x.stroke();}
  label('Europe → Algérie',0,-170,Y,INK,26);};
IC.magnifier=(lt,p)=>{const m=Math.sin(lt*1.5)*60;car(0,60,.9,'#3A4048');x.save();x.translate(m,-10);x.strokeStyle=Y;x.lineWidth=16;circle(0,0,110);x.stroke();x.lineCap='round';x.lineWidth=24;x.beginPath();x.moveTo(80,80);x.lineTo(170,170);x.stroke();x.restore();};
IC.rust=(lt,p)=>{rr(-260,-120,520,240,16);x.fillStyle='#3A6EA5';x.fill();const k=seg(lt,.3,1.6);let s=11;for(let i=0;i<70;i++){s=(s*9301+49297)%233280;const rx=-240+(s/233280)*480;s=(s*9301+49297)%233280;const ry=30+(s/233280)*85;if(i/70<k){circle(rx,ry,6+(i%5)*3);x.fillStyle=i%3?'#8B4A1C':'#A45A22';x.fill();}}
  if(p.lab)label(p.lab,0,200,p.bad?RED:PANEL,WHITE,26);};
IC.dash=(lt,p)=>{rr(-280,-150,560,300,40);x.fillStyle='#101010';x.fill();x.strokeStyle=LINE;x.lineWidth=3;x.stroke();
  const on=lt<1.2||Math.floor(lt*2)%2;const ic=[['airbag',-180],['engine',-60],['oil',60],['bat',180]];
  ic.forEach(([n,xx])=>{const hl=p.hl===n;const lit=hl?(n==='airbag'?false:on):lt<1.2;x.save();x.translate(xx,0);circle(0,0,46);x.fillStyle=lit?(n==='oil'||n==='bat'?RED:'#F2A900'):'#222';x.fill();
    txt(n==='airbag'?'AIR':n==='engine'?'ENG':n==='oil'?'OIL':'BAT',0,3,22,lit?INK:'#555',700);if(hl){ring(0,0,62,lt);}x.restore();});
  if(p.hl==='airbag'&&lt>1.2){label('jamais allumé ?',-60,110,RED,WHITE,24);}};
IC.handshake=(lt,p)=>{const k=Math.sin(lt*6)*8;x.save();x.translate(0,k);x.fillStyle='#E0B48A';rr(-260,-40,240,80,40);x.fill();x.fillStyle='#C99A6E';rr(20,-40,240,80,40);x.fill();x.fillStyle='#E0B48A';rr(-60,-50,140,100,40);x.fill();x.restore();
  rr(-130,90,260,120,14);x.fillStyle='#2F7A3E';x.fill();txt('DA',0,152,56,WHITE,700);};
IC.clutch=(lt,p)=>{const hi=p.high;const y=hi?-60+Math.sin(lt*2)*10:-20+Math.sin(lt*2)*60;x.fillStyle='#111';rr(-14,-240,28,y+240,6);x.fill();rr(-90,y,180,200,20);x.fillStyle='#2A2A2A';x.fill();
  x.strokeStyle='#3A3A3A';x.lineWidth=6;for(let k=1;k<6;k++){x.beginPath();x.moveTo(-74,y+k*33);x.lineTo(74,y+k*33);x.stroke();}
  if(hi){x.strokeStyle=Y;x.lineWidth=5;x.setLineDash([12,10]);x.beginPath();x.moveTo(-170,-40);x.lineTo(170,-40);x.stroke();x.setLineDash([]);label('ça accroche ici',0,-110,Y,INK,24);}};
IC.rpm=(lt,p)=>{circle(0,40,230);x.fillStyle=PANEL;x.fill();x.strokeStyle='#333';x.lineWidth=16;x.beginPath();x.arc(0,40,190,Math.PI*.8,Math.PI*2.2);x.stroke();
  x.strokeStyle=RED;x.beginPath();x.arc(0,40,190,Math.PI*1.9,Math.PI*2.2);x.stroke();const a=Math.PI*.8+Math.PI*1.4*(.3+.6*seg(lt,.4,1.8));
  x.strokeStyle=Y;x.lineWidth=10;x.lineCap='round';x.beginPath();x.moveTo(0,40);x.lineTo(Math.cos(a)*170,40+Math.sin(a)*170);x.stroke();txt('tr/min',0,140,28,MUTE,500);txt('km/h = 40',0,200,30,WHITE,700);};
IC.money=(lt,p)=>{for(let i=0;i<4;i++){const a=back((lt-i*.15)/.4);if(a<=0)continue;x.save();x.translate(-90+i*60,-40+i*-20);x.rotate(-.15+i*.1);x.scale(a,a);rr(-150,-70,300,140,14);x.fillStyle='#2F7A3E';x.fill();x.strokeStyle='#8FD19E';x.lineWidth=4;x.stroke();txt('DA',0,4,56,WHITE,700);x.restore();}label('−',0,170,Y,INK,60);};
IC.belt=(lt,p)=>{const g=[[-130,-110,80],[130,-110,80],[0,140,60]];x.strokeStyle='#111';x.lineWidth=26;x.beginPath();x.moveTo(-210,-110);x.lineTo(-60,140);x.lineTo(60,140);x.lineTo(210,-110);x.arc(130,-110,80,0,Math.PI,true);x.lineTo(-50,-110);x.arc(-130,-110,80,0,Math.PI,true);x.stroke();
  g.forEach(([gx,gy,r],i)=>gear(gx,gy,r,16,lt*(i%2?1.5:-1.5),i==2?MET:Y));
  x.strokeStyle='#2A2A2A';x.lineWidth=18;x.setLineDash([10,8]);x.lineDashOffset=-lt*60;x.beginPath();x.moveTo(-210,-110);x.lineTo(-60,140);x.lineTo(60,140);x.lineTo(210,-110);x.stroke();x.setLineDash([]);};
function gear(cx,cy,r,n,rot,col){x.save();x.translate(cx,cy);x.rotate(rot);x.fillStyle=col;x.beginPath();for(let i=0;i<n*2;i++){const a=i*Math.PI/n,r2=i%2?r:r*.84;x.lineTo(Math.cos(a)*r2,Math.sin(a)*r2)}x.closePath();x.fill();x.fillStyle=INK;circle(0,0,r*.3);x.fill();x.restore();}
IC.doc=(lt,p)=>{x.save();x.rotate(-.05);rr(-180,-230,360,460,18);x.fillStyle='#F2EFE6';x.fill();txt(p.lab||'DOCUMENT',0,-180,30,INK,700);for(let i=0;i<7;i++){x.fillStyle='#C9C3AE';x.fillRect(-140,-120+i*40,i%3==2?180:280,12);}
  if(lt>.8){const a=back((lt-.8)/.4);x.save();x.translate(90,150);x.rotate(-.3);x.scale(a,a);x.strokeStyle=Y;x.lineWidth=8;circle(0,0,60);x.stroke();txt('?',0,4,60,Y,700);x.restore();}x.restore();};
S.icon=(lt,d)=>{const p=P();const f=IC[p.i]||IC.warn;x.save();x.translate(W/2,680);const a=back(lt/.5);x.scale(a,a);f(lt,p);x.restore();
  if(p.lab&&!['windshield','rust','doc'].includes(p.i)){label(p.lab,W/2,960,PANEL,WHITE,26);} };
