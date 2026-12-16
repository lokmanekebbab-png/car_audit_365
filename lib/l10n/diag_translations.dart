import 'l10n.dart';

/// Traductions du diagnostic de panne par IA (ar, en, zh).
const Map<String, Tr> kDiagTranslations = {
  'Diagnostic IA': Tr('التشخيص بالذكاء الاصطناعي', 'AI diagnosis', 'AI 故障诊断'),
  'Mes diagnostics': Tr('تشخيصاتي', 'My diagnoses', '我的诊断'),
  'Aucun diagnostic pour le moment.':
      Tr('لا يوجد تشخيص حتى الآن.', 'No diagnosis yet.', '暂无诊断。'),
  'Nouveau diagnostic': Tr('تشخيص جديد', 'New diagnosis', '新的诊断'),
  'Que se passe-t-il ?': Tr('ماذا يحدث؟', 'What is happening?', '发生了什么？'),
  'Le moteur coupe': Tr('المحرك ينطفئ', 'Engine cuts out', '发动机熄火'),
  'Ne démarre pas': Tr('لا تشتغل', "Won't start", '无法启动'),
  'Voyant allumé': Tr('ضوء تحذير مشتعل', 'Warning light on', '故障灯亮'),
  'Bruit anormal': Tr('صوت غير عادي', 'Strange noise', '异响'),
  'Fumée': Tr('دخان', 'Smoke', '冒烟'),
  'Surchauffe': Tr('ارتفاع الحرارة', 'Overheating', '过热'),
  'Vibrations': Tr('اهتزازات', 'Vibrations', '抖动'),
  'Perte de puissance': Tr('ضعف في القوة', 'Loss of power', '动力不足'),
  'Freins': Tr('الفرامل', 'Brakes', '刹车'),
  'Électricité / batterie': Tr('الكهرباء / البطارية', 'Electrics / battery', '电路 / 电瓶'),
  'Fuite': Tr('تسرب', 'Leak', '漏液'),
  'Odeur anormale': Tr('رائحة غير عادية', 'Strange smell', '异味'),
  'Boîte / embrayage': Tr('علبة السرعات / الكلاتش', 'Gearbox / clutch', '变速箱 / 离合器'),
  'Climatisation': Tr('المكيف', 'Air conditioning', '空调'),
  'Direction': Tr('المقود', 'Steering', '转向'),
  'Véhicule': Tr('المركبة', 'Vehicle', '车辆'),
  'Date': Tr('التاريخ', 'Date', '日期'),
  'Photo': Tr('صورة', 'Photo', '拍照'),
  'Galerie': Tr('المعرض', 'Gallery', '相册'),
  'Photos': Tr('الصور', 'Photos', '照片'),
  'Supprimer': Tr('حذف', 'Delete', '删除'),
  'Écouter': Tr('استماع', 'Listen', '播放'),
  'Acheter': Tr('شراء', 'Buy', '购买'),
  'Continuer': Tr('متابعة', 'Continue', '继续'),
  'Résumé': Tr('الملخص', 'Summary', '摘要'),
  'Ajouter un véhicule': Tr('إضافة مركبة', 'Add a vehicle', '添加车辆'),
  'Décris la panne avec tes mots (français, arabe ou darija). Ex. : le moteur coupe d’un coup quand il fait chaud, puis redémarre après 10 minutes.':
      Tr('صف العطل بكلماتك (بالفرنسية أو العربية أو الدارجة). مثال: المحرك ينطفئ فجأة عندما يكون الجو حارًا ثم يشتغل بعد 10 دقائق.',
          'Describe the problem in your own words. E.g.: the engine suddenly cuts out when it is hot, then restarts after 10 minutes.',
          '用你自己的话描述故障。例如：天热时发动机突然熄火，10 分钟后又能启动。'),
  'Photos (facultatif, 3 au plus)':
      Tr('صور (اختياري، 3 كحد أقصى)', 'Photos (optional, up to 3)', '照片（可选，最多 3 张）'),
  'Voyant du tableau de bord, fuite, fumée, pièce abîmée…': Tr(
      'ضوء لوحة القيادة، تسرب، دخان، قطعة تالفة…',
      'Dashboard light, leak, smoke, damaged part…',
      '仪表盘故障灯、漏液、冒烟、损坏的零件…'),
  'Son du moteur (facultatif)':
      Tr('صوت المحرك (اختياري)', 'Engine sound (optional)', '发动机声音（可选）'),
  'Moteur allumé, capot ouvert si possible, téléphone à 30 cm du moteur (jamais près des pièces qui tournent). 15 à 30 secondes, sans parler.':
      Tr('المحرك يعمل، والغطاء مفتوح إن أمكن، والهاتف على بعد 30 سم من المحرك (وليس قرب الأجزاء الدوارة أبدًا). من 15 إلى 30 ثانية، دون كلام.',
          'Engine running, bonnet open if possible, phone 30 cm from the engine (never near moving parts). 15 to 30 seconds, without talking.',
          '发动机运转，尽量打开引擎盖，手机距发动机 30 厘米（切勿靠近转动部件）。录 15 到 30 秒，不要说话。'),
  'Appuie pour enregistrer le moteur': Tr('اضغط لتسجيل صوت المحرك',
      'Tap to record the engine', '点击录制发动机声音'),
  'Enregistrement… {s} s / {max} s':
      Tr('جارٍ التسجيل… {s} ث / {max} ث', 'Recording… {s} s / {max} s', '录音中… {s} 秒 / {max} 秒'),
  'Son enregistré ({s} s)':
      Tr('تم تسجيل الصوت ({s} ث)', 'Sound recorded ({s} s)', '已录音（{s} 秒）'),
  'Micro indisponible : autorise le micro dans les réglages du téléphone.': Tr(
      'الميكروفون غير متاح: اسمح باستخدامه في إعدادات الهاتف.',
      'Microphone unavailable: allow the microphone in the phone settings.',
      '麦克风不可用：请在手机设置中允许使用麦克风。'),
  'Lancer le diagnostic (1 crédit)': Tr('ابدأ التشخيص (رصيد واحد)',
      'Start diagnosis (1 credit)', '开始诊断（1 次额度）'),
  'Pré-diagnostic établi par intelligence artificielle : à confirmer par un professionnel.':
      Tr('تشخيص أولي بالذكاء الاصطناعي: يجب أن يؤكده مختص.',
          'Preliminary diagnosis by artificial intelligence: to be confirmed by a professional.',
          '人工智能初步诊断：需由专业人员确认。'),
  'Fumée, odeur d’essence, freins qui lâchent ou voyant rouge : arrête-toi en sécurité, coupe le moteur et appelle une dépanneuse (Protection civile : 14).':
      Tr('دخان، رائحة بنزين، فرامل لا تعمل أو ضوء أحمر: توقف في مكان آمن، أطفئ المحرك واتصل بشاحنة الجر (الحماية المدنية: 14).',
          'Smoke, smell of fuel, failing brakes or a red warning light: stop safely, switch off the engine and call a tow truck (Civil protection: 14).',
          '冒烟、汽油味、刹车失灵或红色警告灯：请安全停车，关闭发动机并呼叫拖车（民防：14）。'),
  'Ajoute d’abord ta voiture dans le carnet d’entretien : l’IA s’appuie sur le modèle, le moteur et l’historique.':
      Tr('أضف سيارتك أولًا إلى دفتر الصيانة: يعتمد الذكاء الاصطناعي على الطراز والمحرك والسجل.',
          'First add your car to the maintenance log: the AI uses the model, the engine and the history.',
          '请先把你的车加入保养手册：AI 会参考车型、发动机和保养记录。'),
  'Réservé au carnet payant': Tr('مخصص للدفتر المدفوع', 'Paid log only', '仅限付费保养手册'),
  'Abonne-toi au carnet ({price} par an pour {n} véhicules) : ton premier diagnostic IA est offert.':
      Tr('اشترك في الدفتر ({price} سنويًا لـ {n} مركبات): أول تشخيص بالذكاء الاصطناعي مجاني.',
          'Subscribe to the log ({price} per year for {n} vehicles): your first AI diagnosis is free.',
          '订阅保养手册（每年 {price}，可用于 {n} 辆车）：首次 AI 诊断免费。'),
  'S’abonner au carnet': Tr('الاشتراك في الدفتر', 'Subscribe to the log', '订阅保养手册'),
  '{n} diagnostic(s) disponible(s)':
      Tr('{n} تشخيص متاح', '{n} diagnosis(es) available', '可用诊断 {n} 次'),
  '{n} diagnostic(s) IA': Tr('{n} تشخيص بالذكاء الاصطناعي', '{n} AI diagnosis(es)', '{n} 次 AI 诊断'),
  'Crédits diagnostic IA': Tr('رصيد التشخيص بالذكاء الاصطناعي', 'AI diagnosis credits', 'AI 诊断额度'),
  'Paiement réussi ! Tu as {n} diagnostic(s) IA.': Tr(
      'تم الدفع بنجاح! لديك {n} تشخيص بالذكاء الاصطناعي.',
      'Payment successful! You have {n} AI diagnosis(es).',
      '支付成功！你有 {n} 次 AI 诊断。'),
  'Analyse en cours…': Tr('جارٍ التحليل…', 'Analysing…', '正在分析…'),
  'L’IA étudie ta description, les photos et le son. Cela peut prendre jusqu’à une minute.':
      Tr('يدرس الذكاء الاصطناعي وصفك والصور والصوت. قد يستغرق ذلك دقيقة.',
          'The AI is studying your description, photos and sound. This can take up to a minute.',
          'AI 正在分析你的描述、照片和声音，最多可能需要一分钟。'),
  'Quelques questions pour affiner':
      Tr('بعض الأسئلة للتدقيق', 'A few questions to narrow it down', '再回答几个问题'),
  'Touche la réponse qui correspond, ou écris-la.': Tr(
      'اختر الإجابة المناسبة أو اكتبها.',
      'Tap the matching answer, or type it.',
      '点选符合的答案，或自行填写。'),
  'Autre réponse…': Tr('إجابة أخرى…', 'Other answer…', '其他答案…'),
  'Passer et voir le résultat':
      Tr('تخطَّ واعرض النتيجة', 'Skip and see the result', '跳过并查看结果'),
  'Connecte-toi pour utiliser le diagnostic.': Tr(
      'سجّل الدخول لاستخدام التشخيص.', 'Sign in to use the diagnosis.', '请登录后使用诊断。'),
  'Le diagnostic IA est réservé aux véhicules avec le carnet payant.': Tr(
      'التشخيص بالذكاء الاصطناعي مخصص للمركبات ذات الدفتر المدفوع.',
      'AI diagnosis is only for vehicles with the paid log.',
      'AI 诊断仅适用于已开通付费保养手册的车辆。'),
  'Tu n’as plus de diagnostic. Achètes-en pour continuer.': Tr(
      'لم يعد لديك رصيد تشخيص. اشترِ المزيد للمتابعة.',
      'You have no diagnoses left. Buy more to continue.',
      '你的诊断次数已用完，请购买后继续。'),
  'Limite atteinte pour aujourd’hui. Réessaie demain.': Tr(
      'تم بلوغ الحد اليومي. حاول غدًا.', 'Daily limit reached. Try again tomorrow.', '已达今日上限，请明天再试。'),
  'Ce diagnostic a expiré. Recommence-le.': Tr(
      'انتهت صلاحية هذا التشخيص. أعد البدء.', 'This diagnosis has expired. Start again.', '本次诊断已过期，请重新开始。'),
  'Le diagnostic IA n’est pas encore activé sur le serveur.': Tr(
      'التشخيص بالذكاء الاصطناعي غير مفعّل بعد على الخادم.',
      'AI diagnosis is not yet enabled on the server.',
      '服务器尚未开通 AI 诊断。'),
  'Photos ou son trop lourds. Retire une photo et réessaie.': Tr(
      'الصور أو الصوت كبيرة جدًا. احذف صورة وحاول مجددًا.',
      'Photos or sound too large. Remove a photo and try again.',
      '照片或声音太大，请删除一张照片后重试。'),
  'Pas de connexion au serveur. Vérifie Internet et réessaie.': Tr(
      'لا اتصال بالخادم. تحقق من الإنترنت وحاول مجددًا.',
      'No connection to the server. Check the Internet and try again.',
      '无法连接服务器，请检查网络后重试。'),
  'Le diagnostic n’a pas pu aboutir. Réessaie dans un instant.': Tr(
      'تعذّر إكمال التشخيص. حاول بعد لحظات.',
      'The diagnosis could not be completed. Try again shortly.',
      '诊断未能完成，请稍后重试。'),
  'Tu peux rouler prudemment': Tr('يمكنك القيادة بحذر', 'You can drive carefully', '可以谨慎驾驶'),
  'Passe au garage rapidement': Tr('اذهب إلى الميكانيكي قريبًا', 'Go to a garage soon', '请尽快去修理厂'),
  'Arrête-toi dès que possible': Tr('توقف في أقرب وقت ممكن', 'Stop as soon as possible', '请尽快停车'),
  'Très probable': Tr('مرجّح جدًا', 'Very likely', '可能性很大'),
  'Possible': Tr('محتمل', 'Possible', '有可能'),
  'Peu probable': Tr('غير مرجّح', 'Unlikely', '可能性小'),
  'Appeler la Protection civile (14)':
      Tr('الاتصال بالحماية المدنية (14)', 'Call Civil protection (14)', '拨打民防电话 (14)'),
  'Causes probables': Tr('الأسباب المحتملة', 'Likely causes', '可能原因'),
  'À contrôler': Tr('للفحص', 'To check', '需检查'),
  'Ce que tu peux vérifier toi-même':
      Tr('ما يمكنك فحصه بنفسك', 'What you can check yourself', '你可以自行检查的项目'),
  'À éviter': Tr('ما يجب تجنبه', 'Avoid', '应避免'),
  'Pièces possibles (prix indicatifs)': Tr('القطع المحتملة (أسعار تقريبية)',
      'Possible parts (indicative prices)', '可能需要的零件（参考价格）'),
  'Pièce': Tr('القطعة', 'Part', '零件'),
  'Prix indicatif': Tr('السعر التقريبي', 'Indicative price', '参考价格'),
  'Son du moteur (analyse indicative)': Tr('صوت المحرك (تحليل تقريبي)',
      'Engine sound (indicative analysis)', '发动机声音（仅供参考）'),
  'Notes pour le garagiste': Tr('ملاحظات للميكانيكي', 'Notes for the mechanic', '给修理工的说明'),
  'Envoyer au garagiste (WhatsApp)': Tr('إرسال إلى الميكانيكي (واتساب)',
      'Send to the mechanic (WhatsApp)', '发送给修理工 (WhatsApp)'),
  'Fiche PDF pour le garagiste':
      Tr('بطاقة PDF للميكانيكي', 'PDF sheet for the mechanic', '给修理工的 PDF 单'),
  'Fiche diagnostic CarAudit365':
      Tr('بطاقة تشخيص CarAudit365', 'CarAudit365 diagnosis sheet', 'CarAudit365 诊断单'),
  'Fiche diagnostic': Tr('بطاقة التشخيص', 'Diagnosis sheet', '诊断单'),
  'Ce que signale le conducteur':
      Tr('ما يذكره السائق', 'What the driver reports', '驾驶员反映的情况'),
  'Symptômes': Tr('الأعراض', 'Symptoms', '症状'),
  'Urgence': Tr('درجة الاستعجال', 'Urgency', '紧急程度'),
  'Véhicule non précisé': Tr('مركبة غير محددة', 'Vehicle not specified', '未指定车辆'),
  'Lancer le diagnostic': Tr('ابدأ التشخيص', 'Start diagnosis', '开始诊断'),
  'Autre véhicule / ne pas préciser': Tr('مركبة أخرى / بدون تحديد',
      'Other vehicle / not specified', '其他车辆 / 不指定'),
  'Facultatif : la marque, le modèle et le kilométrage aident l’IA.': Tr(
      'اختياري: العلامة والطراز وعدد الكيلومترات تساعد الذكاء الاصطناعي.',
      'Optional: make, model and mileage help the AI.',
      '可选：品牌、车型和里程有助于 AI 判断。'),
  'Marque': Tr('العلامة', 'Make', '品牌'),
  'Modèle': Tr('الطراز', 'Model', '车型'),
  'Année': Tr('السنة', 'Year', '年份'),
  'Kilométrage': Tr('عدد الكيلومترات', 'Mileage', '里程'),
  'Diagnostic gratuit pendant la version d’essai.': Tr(
      'التشخيص مجاني خلال النسخة التجريبية.',
      'Diagnosis is free during the trial version.',
      '试用版期间诊断免费。'),
  'Ton premier diagnostic est offert.': Tr('تشخيصك الأول مجاني.',
      'Your first diagnosis is free.', '你的首次诊断免费。'),
  'Ajouter mon véhicule au carnet': Tr('إضافة مركبتي إلى الدفتر',
      'Add my vehicle to the log', '把我的车加入保养手册'),
  'Avec ta voiture dans le carnet, les prochains diagnostics tiennent compte du modèle, du moteur et de l’entretien.':
      Tr('عند إضافة سيارتك إلى الدفتر، تأخذ التشخيصات القادمة في الحسبان الطراز والمحرك والصيانة.',
          'With your car in the log, the next diagnoses take the model, engine and maintenance into account.',
          '把车加入保养手册后，之后的诊断会参考车型、发动机和保养记录。'),
};
