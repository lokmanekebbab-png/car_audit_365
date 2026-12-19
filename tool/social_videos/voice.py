import json,sys,base64,wave,re,urllib.request,os
K=os.environ['GOOGLE_TTS_KEY'];VOICE='fr-FR-Chirp3-HD-Charon'
import sys
SRC=sys.argv[1] if len(sys.argv)>1 else 'scripts.json';DST=sys.argv[2] if len(sys.argv)>2 else 'timeline.json'
S=json.load(open(SRC));os.makedirs('voice',exist_ok=True)
PAD=.45;LEAD=.35
def tts(text,f):
    body={"input":{"text":text},"voice":{"languageCode":"fr-FR","name":VOICE},"audioConfig":{"audioEncoding":"LINEAR16","sampleRateHertz":24000,"speakingRate":1.08}}
    r=urllib.request.Request(f"https://texttospeech.googleapis.com/v1/text:synthesize?key={K}",json.dumps(body).encode(),{'Content-Type':'application/json'})
    d=json.load(urllib.request.urlopen(r));open(f,'wb').write(base64.b64decode(d['audioContent']))
out=[]
for v in S:
    t=0;tl=[]
    for i,s in enumerate(v['scenes']):
        f=f"voice/{v['id']}_{i}.wav"
        if not os.path.exists(f): tts(s['say'],f)
        w=wave.open(f);dur=w.getnframes()/w.getframerate()
        lead=LEAD if i==0 else .15
        sents=[x for x in re.split(r'(?<=[.!?:])\s+',s['say'].replace('CarAudit 365','CarAudit365')) if x]
        tot=sum(len(x) for x in sents);a=lead;subs=[]
        for x in sents:
            b=a+dur*len(x)/tot;subs.append({'s':x,'a':round(a,3),'b':round(b,3)});a=b
        end=t+lead+dur+PAD+(1.4 if s['k']=='outro' else 0)
        tl.append({'k':s['k'],'dz':s['dz'],'p':s.get('p',{}),'start':round(t,3),'end':round(end,3),'voice':f,'vo':round(t+lead,3),'subs':subs});t=end
    o={'id':v['id'],'total':round(t,2),'tl':tl};out.append(o);print(v['id'],o['total'])
json.dump(out,open(DST,'w'),ensure_ascii=False)
