import json
O_TOFU="CarAudit 365 vérifie l'historique de la voiture avec son numéro de châssis. Lien en bio."
def out(say=O_TOFU,dz=None): return {"k":"outro","dz":dz or ["تحقق من الطونوبيل","قبل ما تشري"],"say":say}
def sc(k,dz,say,**p): return {"k":k,"dz":dz,"say":say,"p":p}
V={}
V["T4-lire-le-vin"]=[sc("vin",["واش تعرف تقرا","رقم الشاسي؟"],"Ces dix-sept caractères racontent toute la vie de votre voiture."),
 sc("vin",["1. البلاد و الماركة"],"Les trois premiers donnent le pays et le constructeur. V F 1, c'est Renault, en France.",hl=[0,3],lab="Pays + marque"),
 sc("vin",["2. العام"],"Le dixième caractère indique l'année du modèle.",hl=[9,10],lab="Année"),
 sc("icon",["3. وين تلقاه؟"],"On le trouve en bas du pare-brise, sur le montant de la portière et sur la carte grise.",i="windshield",lab="pare-brise · portière · carte grise"),out()]
V["T5-quiz-kilometrage"]=[sc("quiz",["خمن شحال دارت","هاد الطونوبيل"],"Devinez le vrai kilométrage de cette voiture. Volant usé, pédales lisses, siège affaissé. Répondez en commentaire.",opts=["80 000 km","150 000 km","250 000 km"]),
 sc("quiz",["الجواب"],"Réponse : environ 250 000 kilomètres. Le compteur affichait seulement 90 000. Exemple inventé, mais très courant.",opts=["80 000 km","150 000 km","250 000 km"],ans=2),out()]
V["T6-voiture-volee"]=[sc("car",["تقدر تشري طونوبيل مسروقة","بلا ما تعرف"],"On peut acheter une voiture volée sans le savoir.",col="#5A5F66",gyro=True),
 sc("icon",["1. رقم الشاسي محكوك"],"Premier signe : un numéro de châssis gratté, ou une plaque rivetée de travers.",i="scratch"),
 sc("icon",["2. بلاكة و كواغط جداد"],"Deuxième signe : des plaques et des papiers tout neufs sur une vieille voiture.",i="plate"),
 sc("icon",["3. البايع مزروب"],"Troisième signe : un vendeur pressé, qui refuse de vous recevoir chez lui.",i="clock"),
 out("CarAudit 365 vérifie si le véhicule est signalé volé, grâce au numéro de châssis. Lien en bio.")]
V["T7-questions-au-vendeur"]=[sc("icon",["5 أسئلة لازم","تسقسيها للبايع"],"Cinq questions à poser à chaque vendeur.",i="talk",quote="?"),
 sc("list",["سقسي و شوف الوجه"],"Depuis quand l'avez-vous ? A-t-elle eu un accident ? Où sont les factures d'entretien ? Pourquoi la vendez-vous ? Puis-je la montrer à mon mécanicien ?",items=["Depuis quand l'avez-vous ?","A-t-elle eu un accident ?","Où sont les factures ?","Pourquoi la vendez-vous ?","Je peux venir avec mon mécanicien ?"]),
 sc("icon",["إذا تهرب… هرب"],"S'il hésite, ou refuse le mécanicien : partez.",i="warn"),out()]
V["T8-date-des-pneus"]=[sc("icon",["شوف هاد الرقم","فالبنو"],"Ce petit code sur le pneu peut vous sauver la vie.",i="tire"),
 sc("icon",["الأسبوع 24 عام 2017"],"Les quatre chiffres après D O T : la semaine, puis l'année. 2417, c'est la vingt-quatrième semaine de 2017.",i="dot"),
 sc("stat",["أكثر من 6 سنين؟ بدل"],"Après environ six ans, le caoutchouc durcit et accroche moins, même si le pneu paraît neuf.",n="6 ans",l="le caoutchouc durcit"),
 out("Un vendeur qui néglige les pneus a souvent négligé le reste. Vérifiez l'historique avec CarAudit 365.")]
V["T9-fumee-echappement"]=[sc("car",["دخان زرق؟","ما تشريش"],"La couleur de la fumée vous dit combien la voiture va vous coûter.",smoke="#8A8F96"),
 sc("car",["1. زرق = زيت"],"Fumée bleue : le moteur brûle de l'huile. Segments ou turbo fatigués.",smoke="#6F8FC8"),
 sc("car",["2. بيض = ماء"],"Fumée blanche, épaisse et continue : de l'eau dans le moteur. Joint de culasse possible.",smoke="#F0F0F0"),
 sc("car",["3. كحل = مازوط"],"Fumée noire : trop de carburant. Injecteurs ou filtre à air.",smoke="#1E1E1E"),out()]
V["T10-moteur-froid"]=[sc("icon",["قول للبايع","ما يسخنش الموتور"],"Demandez toujours à démarrer le moteur à froid.",i="engine",cold=True),
 sc("icon",["1. حط يدك على الكابو"],"Posez la main sur le capot. S'il est déjà chaud, le vendeur cache peut-être un démarrage difficile.",i="thermo"),
 sc("icon",["2. سمع الصوت"],"Écoutez les premières secondes : un claquement ou une chaîne qui gratte s'entend surtout à froid.",i="engine",noise=True),
 sc("car",["3. شوف الشكمان"],"Et regardez l'échappement au démarrage.",smoke="#DADADA"),out()]
V["T11-bouchon-huile"]=[sc("icon",["حل غطا الزيت","شفت هاد الكريمة؟"],"Ouvrez le bouchon d'huile avant d'acheter.",i="oilcap"),
 sc("icon",["1. كريمة بيضا"],"Une sorte de mayonnaise blanche dessous ? De l'eau se mélange à l'huile.",i="oilcap",mayo=True),
 sc("icon",["2. جوان كولاس؟"],"Cela peut annoncer un joint de culasse : une réparation qui coûte très cher.",i="engine",bad=True),
 sc("vs",["عادي ولا مشكل؟"],"Un peu de condensation en hiver, sur des petits trajets, peut être normal. En cas de doute, faites contrôler.",a="Huile brune, propre",b="Dépôt crémeux blanc"),out()]
V["T12-vitres"]=[sc("icon",["الزجاج","يكشف الضربة"],"Les vitres d'une voiture racontent son passé.",i="glass"),
 sc("icon",["1. شوف العام المكتوب"],"Chaque vitre porte un petit marquage avec son année de fabrication.",i="glasscode"),
 sc("vs",["2. وحدة مختلفة؟"],"Si une vitre porte une année différente, elle a été changée. Parfois pour un caillou, parfois après un accident.",a="Toutes : 2016",b="Pare-brise : 2021"),out()]
V["T13-carte-grise-chassis"]=[sc("papiers",["الكارط غريز","ماشي كيما الشاسي؟"],"Comparez toujours le numéro de la carte grise avec celui de la voiture."),
 sc("vin",["1. قارن 17 حرف"],"Les dix-sept caractères doivent être identiques, un par un.",hl=[0,17],lab="17 / 17"),
 sc("icon",["2. في 3 بلايص"],"Vérifiez-le à trois endroits : le pare-brise, la portière et le châssis.",i="windshield",lab="pare-brise · portière · châssis"),
 sc("icon",["حرف واحد يتبدل؟ هرب"],"Un seul caractère différent ? N'achetez pas.",i="warn"),out()]
V["T14-voiture-importee"]=[sc("icon",["جاية من الخارج…","شوف تاريخها"],"Une voiture importée a déjà vécu une première vie à l'étranger.",i="ship"),
 sc("list",["كيلومترات، ضربات، رابيل"],"Kilométrage, dommages, rappels du constructeur : beaucoup d'informations sont enregistrées là-bas.",items=["Kilométrage relevé","Dommages signalés","Rappels constructeur"]),
 sc("car",["التاريخ مربوط بالشاسي"],"Et elles suivent le numéro de châssis.",col="#7A2E2E",tag="Europe → Algérie"),
 out("CarAudit 365 interroge plusieurs bases internationales avec ce numéro. Lien en bio.")]
V["T15-pov-vendeur"]=[sc("icon",["POV: البايع يقولك","ما ضربت حتى ضربة"],"Le vendeur vous le jure : jamais d'accident.",i="talk",quote="Jamais touchée !"),
 sc("ecart",["بصح…"],"Mais l'écart entre les portières n'est pas régulier."),
 sc("joint",["و هاذي؟"],"Et il y a de la peinture sur les joints."),
 sc("icon",["الطونوبيل ما تكذبش"],"La voiture, elle, ne ment pas.",i="magnifier"),out()]
V["T16-rouille-cachee"]=[sc("car",["شوف تحت الطونوبيل","قبل ما تشريها"],"La rouille se cache là où personne ne regarde.",col="#4C5A3E"),
 sc("icon",["1. تحت البيبان"],"D'abord le bas de caisse, sous les portières.",i="rust",lab="bas de caisse"),
 sc("icon",["2. فوق الرويضة"],"Ensuite les passages de roue.",i="rust",lab="passage de roue"),
 sc("icon",["3. الشاسي"],"Et surtout les longerons : rouillés, ils rendent la voiture dangereuse en cas de choc.",i="rust",lab="longeron",bad=True),out()]
V["T17-voyants"]=[sc("icon",["الضو هذا","ما يطفاش؟"],"Au démarrage, tous les voyants doivent s'allumer, puis s'éteindre.",i="dash"),
 sc("icon",["1. ضو الإيرباغ"],"Si le voyant airbag ne s'allume jamais, l'ampoule a peut-être été retirée pour cacher un problème.",i="dash",hl="airbag"),
 sc("icon",["2. ضو الموتور"],"Même chose pour le voyant moteur.",i="dash",hl="engine"),out()]
V["T18-essai-routier"]=[sc("car",["قبل ما تشري","دير هاد التيستات"],"Pendant l'essai, faites ces quatre tests.",col="#2E3A4A",drive=True),
 sc("list",["4 تيستات"],"Un freinage franc, sans vibration. Une voiture qui roule droit. Des vitesses qui passent sans craquer. Et aucun bruit bizarre.",items=["Freinage franc","Roule droit","Vitesses sans craquer","Aucun bruit bizarre"]),
 sc("icon",["ما يخليكش تسوق؟"],"Si le vendeur refuse l'essai, c'est mauvais signe.",i="warn"),out()]
V["T19-scenario-arnaque"]=[sc("car",["شرا كليو…","و من بعد؟"],"Histoire inventée, mais elle arrive tous les jours. Karim trouve une Clio à un bon prix.",col="#8A1F1F",note="Histoire fictive"),
 sc("icon",["خلص في نهار"],"Il paie le jour même, sans rien vérifier.",i="handshake"),
 sc("icon",["شهر من بعد…"],"Un mois plus tard, le moteur lâche. La voiture avait 300 000 kilomètres, pas 120 000.",i="engine",bad=True),
 sc("price",["كان يقدر يتفادى"],"Un rapport à 5 000 dinars lui aurait évité une réparation hors de prix.",a="5 000 DA",b="300 000 DA"),out()]
V["T20-mythe-propre"]=[sc("car",["نظيفة من برا","ماشي صحيحة"],"Une voiture propre n'est pas forcément une voiture saine.",col="#C9CED6",gloss=True),
 sc("vs",["شوف الداخل"],"Un lavage et un polish cachent beaucoup de choses. Ce qui compte : le moteur, le châssis et l'historique.",a="Moteur, châssis, historique",b="Lavage, polish, parfum",flip=True),out()]
V["T21-embrayage"]=[sc("icon",["الكلاتش","فيه مشكل؟"],"Un test simple pour savoir si l'embrayage est fatigué.",i="clutch"),
 sc("icon",["1. يشد فوق بزاف"],"S'il accroche tout en haut de la pédale, il arrive en fin de vie.",i="clutch",high=True),
 sc("icon",["2. الموتور يطلع بلا ما تزيد"],"En côte, si le régime monte sans que la voiture accélère, il patine.",i="rpm"),
 sc("icon",["حسبها فالسومة"],"Négociez le prix en conséquence.",i="money"),out()]
V["T22-erreur-numero-1"]=[sc("icon",["الغلطة لي يديروها","بزاف ناس"],"L'erreur que font beaucoup d'acheteurs.",i="clock"),
 sc("icon",["يشري في نهار"],"Acheter le jour même, sous la pression : quelqu'un d'autre est intéressé, c'est maintenant ou jamais.",i="handshake"),
 sc("list",["خذ وقتك"],"Prenez vingt-quatre heures. Vérifiez le numéro de châssis. Revenez avec un mécanicien.",items=["Prendre 24 heures","Vérifier le VIN","Venir avec un mécanicien"]),out()]
V["T23-historique"]=[sc("vin",["الطونوبيل عندها تاريخ","تعرفو؟"],"Chaque voiture a un passé, un peu comme un casier."),
 sc("list",["كلش مربوط برقم الشاسي"],"Kilométrage, dommages, vol, rappels du constructeur : tout est lié au numéro de châssis.",items=["Kilométrage relevé","Dommages signalés","Signalement de vol","Rappels constructeur"]),
 sc("shot",["تحقق في 30 ثانية"],"Avec CarAudit 365, vous le consultez en trente secondes.",img="apercu.png"),out()]
V["T24-courroie"]=[sc("icon",["سقسي على الكورويا","قبل كلش"],"Première question : quand la courroie de distribution a-t-elle été changée ?",i="belt"),
 sc("icon",["تتقطع = موتور مكسور"],"Si elle casse, les soupapes frappent les pistons. Le moteur peut être détruit.",i="engine",bad=True),
 sc("icon",["طلب الفاتورة"],"Demandez la facture. Sans preuve, comptez son remplacement dans le prix.",i="doc",lab="FACTURE"),out()]
V["T25-avant-apres"]=[sc("car",["قبل و بعد…","الفرق كبير"],"Sur l'annonce, elle était parfaite.",col="#B8BDC4",gloss=True,frame="Annonce"),
 sc("list",["الحقيقة"],"En vrai : peinture refaite, compteur baissé, et pneus de 2015.",items=["Peinture refaite","Compteur baissé","Pneus de 2015"],bad=True),out()]
V["T26-defi-3-secondes"]=[sc("spot",["عندك 3 ثواني","تشوف الغلطة"],"Vous avez trois secondes pour trouver le défaut. Trois, deux, un."),
 sc("spot",["الجواب"],"La portière avant n'a pas la même teinte : elle a été repeinte.",reveal=True),out()]
V["T27-procuration"]=[sc("icon",["البايع ماشي","مول الطونوبيل؟"],"Le vendeur n'est pas le propriétaire ? Prudence.",i="doc",lab="PROCURATION"),
 sc("icon",["1. وكالة برك"],"Une simple procuration peut être révoquée, ou fausse.",i="warn"),
 sc("list",["2. تأكد"],"Rencontrez le vrai propriétaire, faites vérifier la procuration, et contrôlez le numéro de châssis.",items=["Voir le vrai propriétaire","Vérifier la procuration","Contrôler le VIN"]),out()]
OM="L'expert CarAudit 365 vous conseille : vérifiez toujours l'historique avant d'acheter. Lien en bio."
def model(hook,col,l1,s1,l2,s2,tip,tsay):
    return [sc("car",hook,"Vous voulez l'acheter d'occasion ? Voici les points à vérifier.",col=col),
     sc("list",["النقاط المهمة"],s1,items=l1),sc("list",["زيد شوف"],s2,items=l2),
     sc("icon",[tip],tsay,i="doc",lab="FACTURES"),sc("shot",["تحقق من التاريخ"],"Puis vérifiez son historique avec le numéro de châssis.",img="apercu.png"),
     out(OM,["خبير CarAudit365","ينصحك"])]
V["M1-symbol-clio"]=model(["حاب تشري سامبول","ولا كليو؟"],"#B03A2E",
 ["Courroie de distribution","Train avant et silentblocs","Embrayage et boîte"],"Sur une Symbol ou une Clio, regardez d'abord la courroie de distribution, le train avant et ses silentblocs, puis l'embrayage et la boîte de vitesses.",
 ["Électricité : vitres, capteurs","Rouille des bas de caisse"],"Testez toute l'électricité, vitres et capteurs, et regardez les bas de caisse.",
 "طلب الفواتير","Demandez les factures : une Renault bien entretenue se revend facilement.")
V["M2-logan-sandero"]=model(["لوغان مستعملة؟","هاذو نقاط الضعف"],"#3B5B7A",
 ["Amortisseurs et rotules","Injecteurs du 1.5 dCi","Courroie de distribution"],"Sur une Logan ou une Sandero, vérifiez les amortisseurs et les rotules, souvent fatigués par nos routes, les injecteurs du moteur diesel 1.5 dCi, et la courroie.",
 ["Fuites sous la boîte","Bruits intérieurs"],"Cherchez des traces de fuite sous la boîte, et écoutez les bruits de l'habitacle sur une route abîmée.",
 "سقسي على الكورويا","Demandez la date du dernier changement de courroie, facture à l'appui.")
V["M3-golf-polo"]=model(["غولف ولا بولو؟","واش لازم تعرف"],"#2F5D8A",
 ["Boîte DSG : à-coups","Chaîne des 1.2 et 1.4 TSI","Pompe à eau"],"Sur une Golf ou une Polo, testez la boîte automatique DSG : pas d'à-coups au démarrage. Écoutez la chaîne de distribution des moteurs 1.2 et 1.4 TSI à froid, et vérifiez la pompe à eau.",
 ["Voyants et électronique","Entretien complet"],"Contrôlez les voyants et l'électronique, et exigez un historique d'entretien complet.",
 "لازم الكارني","Sans carnet d'entretien, négociez fort.")
V["M4-accent-i10"]=model(["أكسنت ولا i10؟","المشاكل المعروفة"],"#6B6F75",
 ["Bruits de suspension","Embrayage","Niveau d'huile"],"Sur une Hyundai Accent ou une i10, écoutez la suspension avant, testez l'embrayage, et surveillez le niveau d'huile entre deux vidanges.",
 ["Climatisation","Rouille légère"],"Vérifiez que la climatisation refroidit bien, et regardez la rouille sur les anciens modèles.",
 "شوف الفيدانج","Demandez quand la dernière vidange a été faite.")
V["M5-208-301"]=model(["208 ولا 301؟","هاذي النقاط"],"#D9D9D9",
 ["Courroie du 1.2 PureTech","Injecteurs du 1.6 HDi","Écran et électronique"],"Sur une 208 ou une 301, le moteur essence 1.2 PureTech a une courroie qui baigne dans l'huile : elle doit être contrôlée. Sur le diesel 1.6 HDi, regardez les injecteurs. Testez aussi l'écran.",
 ["Train avant","Boîte automatique"],"Vérifiez le train avant, et sur une boîte automatique, l'absence d'à-coups.",
 "الكورويا مراقبة؟","Demandez la preuve du contrôle de la courroie.")
V["M6-voitures-chinoises"]=model(["الطونوبيلات الشينوا","واش تعرف عليهم؟"],"#2E2E2E",
 ["Pièces et garages en Algérie","Électronique et écrans","Valeur de revente"],"Avant d'acheter une Chery, une Geely ou une autre marque chinoise, renseignez-vous sur les pièces et les garages près de chez vous, testez l'électronique, et pensez à la revente.",
 ["Garantie restante","Rappels constructeur"],"Vérifiez la garantie restante et les rappels du constructeur.",
 "شوف الضمان","La garantie peut valoir plus qu'une remise.")
OB="Téléchargez CarAudit 365. Lien en bio."
V["B1-demo-application"]=[sc("shot",["شوف كيفاش تتحقق","من طونوبيل في 30 ثانية"],"Voici comment vérifier une voiture en trente secondes.",img="verifier.png"),
 sc("shot",["1. كتب رقم الشاسي"],"Tapez le numéro de châssis, ou scannez-le avec la caméra.",img="verifier.png",type="VF15R0J0H62012345"),
 sc("shot",["2. المعلومات الأولى مجانا"],"L'aperçu du véhicule est gratuit.",img="apercu.png",scroll=.5),
 sc("shot",["3. الرابور الكامل"],"Le rapport complet montre le kilométrage, les photos, le vol et les rappels.",img="rapport_km.jpg",scroll=.4),
 out(OB,["حمل التطبيق","الرابط فالبيو"])]
V["B2-5000-contre-arnaque"]=[sc("price",["5000 دج","ولا تخسر 50 مليون؟"],"Cinq mille dinars pour un rapport, ou cinq cent mille dinars de réparation après l'achat ?",a="5 000 DA",b="500 000 DA"),
 sc("list",["واش كاين فالرابور"],"Le rapport vérifie le kilométrage, les dommages signalés, le vol et les rappels.",items=["Kilométrage","Dommages signalés","Vol","Rappels constructeur"]),
 sc("shot",["الرابور فالتيليفون"],"Et vous le gardez en PDF dans votre téléphone.",img="rapport_km.jpg",scroll=.6),out(OB,["حمل التطبيق","الرابط فالبيو"])]
V["B3-pack-5-rapports"]=[sc("icon",["راك تقلب على طونوبيل؟","هادا ليك"],"Vous cherchez une voiture depuis des semaines ?",i="magnifier"),
 sc("stat",["5 رابورات"],"Le pack de cinq rapports coûte 22 000 dinars, soit 4 400 dinars le rapport.",n="22 000 DA",l="5 rapports · 4 400 DA le rapport"),
 sc("list",["واش تربح"],"Les rapports sont à utiliser dans les six mois, en PDF partageable, et vous payez par Edahabia ou CIB.",items=["Valables 6 mois","PDF partageable","Edahabia ou CIB"]),out(OB,["حمل التطبيق","الرابط فالبيو"])]
V["B4-diagnostic-ia"]=[sc("shot",["الطونوبيل فيها مشكل؟","اسقسي التطبيق"],"Une panne ? Décrivez-la, prenez une photo, ou enregistrez le bruit du moteur.",img="diag_form.png"),
 sc("shot",["الأسباب و الحلول"],"L'intelligence artificielle vous donne les causes probables, et quoi faire.",img="diag_result.png",scroll=.3),
 sc("stat",["غير 150 دج"],"Seulement 150 dinars le diagnostic.",n="150 DA",l="le diagnostic IA"),out(OB,["حمل التطبيق","الرابط فالبيو"])]
V["B5-carnet-entretien"]=[sc("shot",["دفتر الصيانة تاعك","فالتيليفون"],"Le carnet d'entretien de votre voiture, dans votre téléphone.",img="carnet.png",scroll=.3),
 sc("list",["كلش منظم"],"Une note de santé, des rappels de vidange et de contrôle, et le suivi de consommation gratuit.",items=["Note de santé","Rappels vidange et contrôles","Suivi conso gratuit"]),
 sc("stat",["30 يوم بلاش"],"Trente jours gratuits, puis 500 dinars par an.",n="30 jours",l="gratuits, puis 500 DA par an"),out(OB,["حمل التطبيق","الرابط فالبيو"])]
V["B6-faq"]=[sc("icon",["واش هو CarAudit365؟","نجاوبوك"],"Vos questions sur CarAudit 365, nos réponses.",i="talk",quote="?"),
 sc("vs",["منين الداتا؟"],"D'où viennent les données ? De plusieurs bases internationales, reliées au numéro de châssis.",a="Bases internationales",b="Données inventées",qa=True),
 sc("list",["كيفاش نخلص؟"],"Comment payer ? Par carte Edahabia ou CIB. Sur quel appareil ? Sur Android, et sur le site caraudit365 point com.",items=["Edahabia ou CIB","Android","www.caraudit365.com"]),out(OB,["حمل التطبيق","الرابط فالبيو"])]
L=[{"id":k,"scenes":v} for k,v in V.items()]
json.dump(L,open('scripts_all.json','w'),ensure_ascii=False,indent=0);print(len(L))
