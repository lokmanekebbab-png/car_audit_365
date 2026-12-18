import 'l10n.dart';

/// Traductions du site web www.caraudit365.com (ar, en, zh).
const Map<String, Tr> kWebTranslations = {
  'Paiement sécurisé': Tr('دفع آمن', 'Secure payment', '安全支付'),
  "La page de paiement Chargily s'est ouverte dans un nouvel onglet. Revenez ici une fois le paiement terminé.": Tr(
      'فُتحت صفحة الدفع Chargily في علامة تبويب جديدة. عُد إلى هنا بعد إتمام الدفع.',
      'The Chargily payment page opened in a new tab. Come back here once the payment is done.',
      'Chargily 支付页面已在新标签页中打开。付款完成后请返回此处。'),
  "J'ai terminé": Tr('انتهيت', "I'm done", '我已完成'),
  'Rouvrir la page de paiement':
      Tr('إعادة فتح صفحة الدفع', 'Reopen the payment page', '重新打开支付页面'),
  'Micro indisponible : autorise le micro dans le navigateur.': Tr(
      'الميكروفون غير متاح: اسمح باستخدام الميكروفون في المتصفح.',
      'Microphone unavailable: allow the microphone in your browser.',
      '麦克风不可用：请在浏览器中允许使用麦克风。'),
  "Vérifie l'historique d'une voiture avant de l'acheter.": Tr(
      'تحقّق من تاريخ السيارة قبل شرائها.',
      'Check a car’s history before you buy it.',
      '购车前查询车辆历史。'),
  'Kilométrage, accidents, vol et rappels en un rapport.': Tr(
      'المسافة المقطوعة والحوادث والسرقة والاستدعاءات في تقرير واحد.',
      'Mileage, accidents, theft and recalls in one report.',
      '里程、事故、盗抢和召回，一份报告全掌握。'),
  "Carnet d'entretien et diagnostic de panne par IA.": Tr(
      'دفتر الصيانة وتشخيص الأعطال بالذكاء الاصطناعي.',
      'Maintenance logbook and AI breakdown diagnosis.',
      '保养手册与 AI 故障诊断。'),
  'Marketplace de voitures et de pièces vérifiées.': Tr(
      'سوق للسيارات وقطع الغيار الموثّقة.',
      'Marketplace for verified cars and parts.',
      '经过验证的汽车和配件交易市场。'),
  'Invité': Tr('ضيف', 'Guest', '访客'),
  'Connecte-toi pour publier et discuter': Tr(
      'سجّل الدخول للنشر والمراسلة', 'Sign in to post and chat', '登录后即可发布和聊天'),
  'Vérifier une voiture': Tr('تحقّق من سيارة', 'Check a car', '查询车辆'),
  'Entrer un VIN ou une plaque':
      Tr('أدخل رقم الهيكل أو اللوحة', 'Enter a VIN or plate', '输入 VIN 或车牌'),
  'Vendeurs vérifiés': Tr('بائعون موثّقون', 'Verified sellers', '认证卖家'),
  'Confidentialité': Tr('الخصوصية', 'Privacy', '隐私'),
  'Conditions': Tr('الشروط', 'Terms', '条款'),
  'Cookies': Tr('ملفات تعريف الارتباط', 'Cookies', 'Cookie'),
  'Messages': Tr('الرسائل', 'Messages', '消息'),
  'Développé par SARL ELEGANCE EVENTS': Tr(
      'تم التطوير بواسطة SARL ELEGANCE EVENTS',
      'Developed by SARL ELEGANCE EVENTS',
      '由 SARL ELEGANCE EVENTS 开发'),
  'Voir tout': Tr('عرض الكل', 'See all', '查看全部'),
  'Envoi de la photo…': Tr('جارٍ إرسال الصورة…', 'Uploading photo…', '正在上传照片…'),
  "Touche l'appareil photo pour changer ta photo de profil ou de couverture.":
      Tr(
          'اضغط على أيقونة الكاميرا لتغيير صورة الملف الشخصي أو صورة الغلاف.',
          'Tap the camera to change your profile or cover photo.',
          '点击相机图标即可更换头像或封面照片。'),
  'Choisir une photo': Tr('اختر صورة', 'Choose a photo', '选择照片'),
  'Entretien': Tr('الصيانة', 'Maintenance', '保养'),
  'Vidéo éducative · Entretien':
      Tr('فيديو تعليمي · الصيانة', 'Educational video · Maintenance', '教学视频 · 保养'),
  'Autres vidéos': Tr('فيديوهات أخرى', 'More videos', '更多视频'),
  'Surchauffe moteur': Tr('ارتفاع حرارة المحرك', 'Engine overheating', '发动机过热'),
  'Circuit de refroidissement': Tr('دارة التبريد', 'Cooling system', '冷却系统'),
  'Freins qui grincent': Tr('صرير الفرامل', 'Squeaky brakes', '刹车异响'),
  'Plaquettes et disques': Tr('الفحمات والأقراص', 'Pads and discs', '刹车片和刹车盘'),
  'Batterie à plat': Tr('بطارية فارغة', 'Flat battery', '电瓶没电'),
  'Batterie et alternateur': Tr('البطارية والمولّد', 'Battery and alternator', '电瓶和发电机'),
  'Embrayage qui patine': Tr('انزلاق القابض', 'Slipping clutch', '离合器打滑'),
  'Volant moteur, disque et mécanisme': Tr('الحدّافة والقرص والآلية',
      'Flywheel, disc and pressure plate', '飞轮、离合器片和压盘'),
  'Courroie de distribution': Tr('حزام التوقيت', 'Timing belt', '正时皮带'),
  'Synchroniser pistons et soupapes': Tr('مزامنة المكابس والصمامات',
      'Keeping pistons and valves in sync', '同步活塞与气门'),
  "Huile moteur et pression d'huile": Tr('زيت المحرك وضغط الزيت',
      'Engine oil and oil pressure', '机油与机油压力'),
  'Lubrification du moteur': Tr('تزييت المحرك', 'Engine lubrication', '发动机润滑'),
  "Comment fonctionne le circuit de refroidissement (pompe à eau, thermostat, radiateur), pourquoi un moteur surchauffe et quoi faire : s'arrêter, laisser refroidir, vérifier le niveau de liquide et faire contrôler la pompe, le thermostat et les durites.":
      Tr('كيف تعمل دارة التبريد (مضخة الماء، الترموستات، المبرّد)، لماذا ترتفع حرارة المحرك وماذا تفعل: توقّف، اتركه يبرد، تحقّق من مستوى السائل واطلب فحص المضخة والترموستات والأنابيب.',
          'How the cooling system works (water pump, thermostat, radiator), why an engine overheats and what to do: stop, let it cool, check the coolant level and have the pump, thermostat and hoses checked.',
          '冷却系统（水泵、节温器、散热器）如何工作，发动机为何过热以及如何处理：停车、冷却、检查冷却液液位，并检查水泵、节温器和水管。'),
  'Le fonctionnement du frein à disque (étrier, plaquettes, disque), pourquoi les freins grincent ou vibrent, et quand remplacer plaquettes et disques. Un freinage qui grince est un signal à ne jamais ignorer.':
      Tr('كيف تعمل الفرامل القرصية (الملقط، الفحمات، القرص)، لماذا تصدر صريراً أو تهتز، ومتى تُستبدل الفحمات والأقراص. صرير الفرامل إنذار لا يجب تجاهله.',
          'How disc brakes work (caliper, pads, disc), why brakes squeak or vibrate, and when to replace pads and discs. Squeaky brakes are a warning you should never ignore.',
          '盘式刹车（卡钳、刹车片、刹车盘）的工作原理，刹车为何异响或抖动，以及何时更换刹车片和刹车盘。刹车异响是绝不能忽视的信号。'),
  "Le rôle de la batterie et de l'alternateur, les signes d'une batterie faible (démarrage lent, voyant batterie), les causes (bornes oxydées, alternateur, batterie usée) et les bons réflexes avant de la remplacer.":
      Tr('دور البطارية والمولّد، علامات ضعف البطارية (تشغيل بطيء، ضوء البطارية)، الأسباب (أقطاب مؤكسدة، المولّد، بطارية قديمة) والتصرفات الصحيحة قبل استبدالها.',
          'What the battery and alternator do, the signs of a weak battery (slow start, battery light), the causes (corroded terminals, alternator, worn battery) and what to check before replacing it.',
          '电瓶和发电机的作用，电瓶电量不足的迹象（启动慢、电瓶灯亮），原因（接线柱氧化、发电机、电瓶老化）以及更换前的正确做法。'),
  "Comment l'embrayage transmet la puissance du moteur à la boîte de vitesses, les signes d'un embrayage qui patine (régime qui monte sans accélération, odeur de brûlé) et les solutions pour le préserver ou le remplacer.":
      Tr('كيف ينقل القابض قوة المحرك إلى علبة السرعات، علامات انزلاقه (ارتفاع الدوران دون تسارع، رائحة احتراق) والحلول للحفاظ عليه أو استبداله.',
          'How the clutch transfers engine power to the gearbox, the signs of a slipping clutch (revs rise without acceleration, burning smell) and how to preserve or replace it.',
          '离合器如何把发动机动力传给变速箱，离合器打滑的迹象（转速上升但不加速、焦味），以及保养或更换的方法。'),
  'À quoi sert la courroie de distribution, pourquoi sa rupture peut détruire le moteur, et quand la changer (kilométrage ou âge indiqués par le constructeur), avec le galet tendeur et souvent la pompe à eau.':
      Tr('ما دور حزام التوقيت، لماذا قد يدمّر انقطاعه المحرك، ومتى يُغيَّر (المسافة أو العمر حسب الصانع) مع البكرة الشادّة وغالباً مضخة الماء.',
          'What the timing belt does, why it breaking can destroy the engine, and when to change it (mileage or age set by the manufacturer), with the tensioner and often the water pump.',
          '正时皮带的作用，断裂为何会损坏发动机，以及何时更换（按厂家规定的里程或年限），同时更换张紧轮，通常还有水泵。'),
  "Le rôle de l'huile moteur et de la pompe à huile, ce que signifie le voyant rouge de pression d'huile, les causes (niveau bas, huile usée, fuite, pompe) et l'entretien : niveau régulier, vidange et filtre aux échéances.":
      Tr('دور زيت المحرك ومضخة الزيت، معنى الضوء الأحمر لضغط الزيت، الأسباب (مستوى منخفض، زيت قديم، تسرّب، المضخة) والصيانة: مراقبة المستوى، تغيير الزيت والمصفاة في موعدها.',
          'What engine oil and the oil pump do, what the red oil pressure light means, the causes (low level, old oil, leak, pump) and maintenance: regular level checks, oil and filter changes on time.',
          '机油和机油泵的作用，红色机油压力灯的含义，原因（油位低、机油老化、泄漏、机油泵）以及保养：定期检查油位，按时更换机油和滤清器。'),
};
