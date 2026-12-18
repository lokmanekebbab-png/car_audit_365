import json,sys,base64,wave,re,urllib.request,os
K=os.environ['GOOGLE_TTS_KEY']
RATE=float(sys.argv[1]) if len(sys.argv)>1 else 1.0
VOICE='fr-FR-Chirp3-HD-Charon'
S=json.load(open('./scripts.json'));PAD=.55;LEAD=.5
os.makedirs('./gvoice',exist_ok=True)
def tts(text,f):
    body={"input":{"text":text},"voice":{"languageCode":"fr-FR","name":VOICE},
          "audioConfig":{"audioEncoding":"LINEAR16","sampleRateHertz":24000,"speakingRate":RATE}}
    r=urllib.request.Request(f"https://texttospeech.googleapis.com/v1/text:synthesize?key={K}",json.dumps(body).encode(),{'Content-Type':'application/json'})
    d=json.load(urllib.request.urlopen(r));open(f,'wb').write(base64.b64decode(d['audioContent']))
    w=wave.open(f);return w.getnframes()/w.getframerate()
out=[]
for n,v in enumerate(S,1):
    t=0;tl=[]
    for i,s in enumerate(v['scenes']):
        say=s['say'].replace('Car Audite','CarAudit 365')
        f=f"./gvoice/{v['id']}_{i}.wav"
        if os.path.exists(f):
            w=wave.open(f);dur=w.getnframes()/w.getframerate()
        else: dur=tts(say,f)
        lead=LEAD if s['k']=='intro' else 0
        sents=[x for x in re.split(r'(?<=[.!?])\s+',s['say'].replace('Car Audite','CarAudit365')) if x]
        tot=sum(len(x) for x in sents);a=lead;subs=[]
        for x in sents:
            b=a+dur*len(x)/tot;subs.append({'s':x,'a':round(a,3),'b':round(b,3)});a=b
        end=t+lead+dur+PAD+(1.2 if s['k'] in('intro','outro') else 0)
        tl.append({'k':s['k'],'cap':s['cap'],'start':round(t,3),'end':round(end,3),'voice':f,'vo':round(t+lead,3),'subs':subs});t=end
    o=dict(v);o['n']=n;o['total']=round(t,2);o['tl']=tl;out.append(o);print(v['id'],o['total'])
json.dump(out,open('./timeline.json','w'),ensure_ascii=False)
