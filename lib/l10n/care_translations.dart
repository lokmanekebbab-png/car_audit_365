import 'l10n.dart';

/// Traductions : santé du véhicule, contrôle du mois, consommation (ar, en, zh).
const Map<String, Tr> kCareTranslations = {
  'Moteur': Tr('المحرك', 'Engine', '发动机'),
  'Freins': Tr('المكابح', 'Brakes', '刹车'),
  'Pneus': Tr('الإطارات', 'Tyres', '轮胎'),
  'Batterie': Tr('البطارية', 'Battery', '电瓶'),
  'Carrosserie et tôlerie': Tr('الهيكل والصفائح', 'Body and panels', '车身与钣金'),
  'Éclairage et visibilité':
      Tr('الإنارة والرؤية', 'Lights and visibility', '灯光与视野'),
  'Intérieur': Tr('المقصورة', 'Interior', '内饰'),
  'Climatisation': Tr('التكييف', 'Air conditioning', '空调'),
  'Bon': Tr('جيد', 'Good', '良好'),
  'À surveiller': Tr('للمراقبة', 'Keep an eye on', '需留意'),
  'À réparer': Tr('للإصلاح', 'Needs repair', '需维修'),
  'Niveau d\'huile moteur': Tr('مستوى زيت المحرك', 'Engine oil level', '机油液位'),
  'Moteur froid, voiture à plat : la jauge doit être entre MIN et MAX.': Tr(
      'المحرك بارد والسيارة على أرض مستوية: يجب أن يكون المؤشر بين MIN وMAX.',
      'Engine cold, car on level ground: the dipstick must read between MIN and MAX.',
      '发动机冷却、车辆停在平地：油尺应在 MIN 与 MAX 之间。'),
  'Liquide de refroidissement': Tr('سائل التبريد', 'Coolant', '冷却液'),
  'Moteur froid seulement : le niveau du vase doit être entre MIN et MAX.': Tr(
      'والمحرك بارد فقط: يجب أن يكون مستوى الخزان بين MIN وMAX.',
      'Engine cold only: the expansion tank level must be between MIN and MAX.',
      '仅在发动机冷却时检查：膨胀水箱液位应在 MIN 与 MAX 之间。'),
  'Taches sous la voiture':
      Tr('بقع تحت السيارة', 'Stains under the car', '车底油渍'),
  'Regarde le sol où la voiture a dormi : huile, eau ou liquide coloré ?': Tr(
      'انظر إلى الأرض حيث باتت السيارة: زيت أم ماء أم سائل ملوّن؟',
      'Look at the ground where the car was parked overnight: oil, water or coloured fluid?',
      '查看车辆过夜停放处的地面：有机油、水或彩色液体吗？'),
  'Voyants au tableau de bord':
      Tr('أضواء التحذير في لوحة القيادة', 'Dashboard warning lights', '仪表盘警示灯'),
  'Au démarrage, tous les voyants doivent s\'éteindre après quelques secondes.':
      Tr(
          'عند التشغيل، يجب أن تنطفئ كل الأضواء بعد بضع ثوانٍ.',
          'When starting, all warning lights must go out after a few seconds.',
          '启动时，所有警示灯应在几秒后熄灭。'),
  'Liquide de frein': Tr('سائل المكابح', 'Brake fluid', '刹车油'),
  'Le niveau du bocal doit être proche du MAX. S\'il baisse, fais contrôler les freins.': Tr(
      'يجب أن يكون مستوى الخزان قريبًا من MAX. إذا انخفض، افحص المكابح.',
      'The reservoir level must be close to MAX. If it drops, have the brakes checked.',
      '储液罐液位应接近 MAX。若下降，请检查刹车。'),
  'Freinage': Tr('الكبح', 'Braking', '制动'),
  'Pas de bruit métallique, pas de vibration, la voiture ne tire pas d\'un côté.':
      Tr(
          'لا صوت معدني، لا اهتزاز، ولا تنحرف السيارة إلى جهة.',
          'No metallic noise, no vibration, the car does not pull to one side.',
          '无金属声、无抖动、车辆不跑偏。'),
  'Pression des pneus': Tr('ضغط الإطارات', 'Tyre pressure', '胎压'),
  'À froid, à la station : compare avec l\'étiquette dans la portière conducteur.': Tr(
      'والإطارات باردة، في المحطة: قارن مع الملصق في باب السائق.',
      'When cold, at the station: compare with the label on the driver\'s door.',
      '轮胎冷态时在加油站测量：与驾驶座车门上的标签对比。'),
  'Usure des pneus': Tr('تآكل الإطارات', 'Tyre wear', '轮胎磨损'),
  'Les témoins d\'usure (1,6 mm) ne doivent pas être atteints, pas de hernie ni de coupure.':
      Tr(
          'يجب ألا تصل مؤشرات التآكل (1,6 مم)، ولا انتفاخ ولا قطع.',
          'Wear indicators (1.6 mm) must not be reached, no bulges or cuts.',
          '不得磨到磨损标记（1.6 毫米），无鼓包、无割伤。'),
  'Roue de secours et cric':
      Tr('العجلة الاحتياطية والرافعة', 'Spare wheel and jack', '备胎和千斤顶'),
  'Roue gonflée, cric et clé présents dans le coffre.': Tr(
      'العجلة منفوخة، والرافعة والمفتاح في الصندوق.',
      'Wheel inflated, jack and wrench in the boot.',
      '备胎有气，千斤顶和扳手在后备箱。'),
  'Démarrage du moteur': Tr('تشغيل المحرك', 'Engine start', '发动机启动'),
  'Le moteur démarre du premier coup, sans démarreur qui « traîne ».': Tr(
      'يشتغل المحرك من المحاولة الأولى، دون تباطؤ في المشغّل.',
      'The engine starts first time, without a sluggish starter.',
      '发动机一次启动，启动机不拖沓。'),
  'Cosses de la batterie': Tr('أقطاب البطارية', 'Battery terminals', '电瓶接线柱'),
  'Pas de poudre blanche ou verte sur les bornes, câbles bien serrés.': Tr(
      'لا مسحوق أبيض أو أخضر على الأقطاب، والأسلاك مشدودة جيدًا.',
      'No white or green powder on the terminals, cables tight.',
      '接线柱无白色或绿色粉末，电缆紧固。'),
  'Rouille': Tr('الصدأ', 'Rust', '锈蚀'),
  'Bas de caisse, passages de roue, bas des portières et du hayon.': Tr(
      'الجوانب السفلية، أقواس العجلات، أسفل الأبواب والباب الخلفي.',
      'Sills, wheel arches, bottom of doors and tailgate.',
      '门槛、轮拱、车门和尾门底部。'),
  'Chocs, rayures et peinture':
      Tr('الصدمات والخدوش والطلاء', 'Dents, scratches and paint', '凹痕、划痕与漆面'),
  'Fais le tour : nouvelles rayures, peinture qui cloque ou se décolore ?': Tr(
      'دُر حول السيارة: خدوش جديدة، طلاء منتفخ أو باهت؟',
      'Walk around: new scratches, paint bubbling or fading?',
      '绕车一圈：有新划痕、漆面起泡或褪色吗？'),
  'Feux et clignotants':
      Tr('الأضواء والإشارات', 'Lights and indicators', '车灯与转向灯'),
  'Allume tout devant un mur : codes, phares, stop, clignotants, recul.': Tr(
      'شغّل كل شيء أمام جدار: الأضواء القصيرة والطويلة، الفرامل، الإشارات، الرجوع.',
      'Switch everything on facing a wall: dipped, main beam, brake, indicators, reverse.',
      '对着墙打开所有灯：近光、远光、刹车灯、转向灯、倒车灯。'),
  'Essuie-glaces et lave-glace':
      Tr('المسّاحات وسائل الزجاج', 'Wipers and washer', '雨刮与玻璃水'),
  'Les balais essuient sans traces ni bruit, le réservoir est plein.': Tr(
      'تمسح الشفرات دون آثار أو صوت، والخزان ممتلئ.',
      'Blades wipe without streaks or noise, the reservoir is full.',
      '雨刮无痕无噪，玻璃水已加满。'),
  'Pare-brise': Tr('الزجاج الأمامي', 'Windscreen', '前挡风玻璃'),
  'Un impact se répare tant qu\'il est plus petit qu\'une pièce de 20 DA.': Tr(
      'يمكن إصلاح الأثر ما دام أصغر من قطعة 20 دج.',
      'A chip can be repaired while it is smaller than a 20 DA coin.',
      '裂点小于 20 第纳尔硬币时可修复。'),
  'Ceintures et sièges':
      Tr('الأحزمة والمقاعد', 'Seat belts and seats', '安全带与座椅'),
  'Chaque ceinture se bloque d\'un coup sec et s\'enroule bien.': Tr(
      'كل حزام ينغلق عند الشد المفاجئ ويلتف جيدًا.',
      'Each belt locks on a sharp pull and retracts properly.',
      '每条安全带急拉时能锁止并顺利回卷。'),
  'Habitacle': Tr('المقصورة', 'Cabin', '车厢'),
  'Propreté, odeur d\'humidité, tapis mouillés, buée qui ne part pas.': Tr(
      'النظافة، رائحة الرطوبة، السجاد المبلل، الضباب الذي لا يزول.',
      'Cleanliness, damp smell, wet mats, fogging that won\'t clear.',
      '清洁度、潮味、脚垫潮湿、雾气不散。'),
  'Air bien froid en 2 minutes, sans mauvaise odeur. Fais-la tourner même en hiver.': Tr(
      'هواء بارد جيدًا خلال دقيقتين، دون رائحة كريهة. شغّله حتى في الشتاء.',
      'Properly cold air within 2 minutes, no bad smell. Run it even in winter.',
      '2 分钟内出冷风且无异味。冬天也要开一开。'),
  'Très bon état': Tr('حالة ممتازة', 'Very good condition', '车况很好'),
  'Bon état': Tr('حالة جيدة', 'Good condition', '车况良好'),
  'Entretien nécessaire': Tr('صيانة ضرورية', 'Maintenance needed', '需要保养'),
  'Noté « à surveiller » au dernier contrôle. {how}': Tr(
      'سُجّل « للمراقبة » في آخر فحص. {how}',
      'Marked "keep an eye on" at the last check. {how}',
      '上次检查标记为“需留意”。{how}'),
  'Noté « à réparer » au dernier contrôle : montre-le à un garagiste rapidement.':
      Tr(
          'سُجّل « للإصلاح » في آخر فحص: اعرضه على ميكانيكي بسرعة.',
          'Marked "needs repair" at the last check: show it to a mechanic soon.',
          '上次检查标记为“需维修”：请尽快找修理师傅查看。'),
  'Pneus sous-gonflés':
      Tr('إطارات ناقصة الضغط', 'Under-inflated tyres', '胎压不足'),
  'Un pneu sous-gonflé s\'use plus vite, freine moins bien et augmente la consommation. Regonfle à froid.': Tr(
      'الإطار الناقص الضغط يتآكل أسرع ويكبح أسوأ ويزيد الاستهلاك. انفخه وهو بارد.',
      'An under-inflated tyre wears faster, brakes worse and increases consumption. Reinflate when cold.',
      '胎压不足会加快磨损、降低制动效果并增加油耗。请在冷态时充气。'),
  'Batterie faible ({v} V)':
      Tr('بطارية ضعيفة ({v} فولت)', 'Weak battery ({v} V)', '电瓶电量低（{v} V）'),
  'Une batterie en bon état affiche au moins 12,4 V moteur coupé. Fais-la tester (gratuit chez la plupart des vendeurs de batteries).': Tr(
      'البطارية الجيدة تعطي 12,4 فولت على الأقل والمحرك متوقف. افحصها (مجانًا عند أغلب بائعي البطاريات).',
      'A healthy battery shows at least 12.4 V with the engine off. Have it tested (free at most battery sellers).',
      '状态良好的电瓶熄火时至少 12.4 V。请去检测（多数电瓶店免费）。'),
  '{what} : échéance dépassée':
      Tr('{what}: تجاوز الموعد', '{what}: overdue', '{what}：已逾期'),
  'Prévue dans ton carnet et pas encore faite.': Tr(
      'مبرمجة في دفترك ولم تُنجز بعد.',
      'Scheduled in your logbook and not done yet.',
      '已在你的保养手册中计划但尚未完成。'),
  '{what} : bientôt': Tr('{what}: قريبًا', '{what}: soon', '{what}：即将到期'),
  'Échéance proche dans ton carnet : prends rendez-vous.': Tr(
      'موعد قريب في دفترك: احجز موعدًا.',
      'Due soon in your logbook: book an appointment.',
      '手册中的项目即将到期：请预约。'),
  'Note ta dernière vidange':
      Tr('سجّل آخر تغيير زيت', 'Log your last oil change', '记录上次换机油'),
  'Ajoute-la dans le carnet (date et kilométrage) : l\'appli te dira quand faire la prochaine.': Tr(
      'أضفه في الدفتر (التاريخ والكيلومترات): سيخبرك التطبيق بموعد التالي.',
      'Add it to the logbook (date and mileage): the app will tell you when the next one is due.',
      '把它加入手册（日期和里程）：应用会提醒你下次时间。'),
  'Vidange à faire': Tr('تغيير الزيت مستحق', 'Oil change due', '需要换机油'),
  'Dernière vidange il y a {km} km / {m} mois. Huile + filtre à huile, tous les 10 000 km ou chaque année.': Tr(
      'آخر تغيير زيت منذ {km} كم / {m} شهر. الزيت + فلتر الزيت كل 10 000 كم أو كل سنة.',
      'Last oil change {km} km / {m} months ago. Oil + oil filter every 10,000 km or every year.',
      '上次换机油已过 {km} 公里 / {m} 个月。机油和机滤每 10,000 公里或每年更换。'),
  'Vidange bientôt': Tr('تغيير الزيت قريبًا', 'Oil change soon', '即将换机油'),
  'Dernière vidange il y a {km} km. Prévois-la dans les prochaines semaines.':
      Tr(
          'آخر تغيير زيت منذ {km} كم. خطّط له في الأسابيع القادمة.',
          'Last oil change {km} km ago. Plan it in the coming weeks.',
          '上次换机油已过 {km} 公里。请在接下来几周安排。'),
  'Courroie de distribution': Tr('حزام التوقيت', 'Timing belt', '正时皮带'),
  'Aucun changement noté dans le carnet. À {km} km, vérifie sur tes factures si elle a été changée (certains moteurs ont une chaîne, sans entretien) : une courroie qui casse peut détruire le moteur.': Tr(
      'لم يُسجّل أي تغيير في الدفتر. عند {km} كم، تحقق من فواتيرك إن كان قد تغيّر (بعض المحركات بسلسلة دون صيانة): انقطاع الحزام قد يدمّر المحرك.',
      'No replacement logged. At {km} km, check your invoices to see if it was changed (some engines have a maintenance-free chain): a broken belt can destroy the engine.',
      '手册中没有更换记录。已行驶 {km} 公里，请查看发票确认是否更换过（部分发动机使用免维护正时链）：皮带断裂可能损坏发动机。'),
  'Changée il y a {d} km. La plupart des constructeurs demandent de la changer vers 90 000 km ou 6 ans, avec la pompe à eau.': Tr(
      'تغيّر منذ {d} كم. أغلب المصنّعين يطلبون تغييره عند حوالي 90 000 كم أو 6 سنوات، مع مضخة الماء.',
      'Changed {d} km ago. Most makers require a change around 90,000 km or 6 years, with the water pump.',
      '{d} 公里前更换。多数厂家要求约 90,000 公里或 6 年更换，并同时更换水泵。'),
  'Contrôle des freins': Tr('فحص المكابح', 'Brake check', '刹车检查'),
  'Plaquettes et disques vus il y a {km} km. Fais-les contrôler, et le liquide de frein tous les 2 ans.': Tr(
      'فُحصت الوسادات والأقراص منذ {km} كم. افحصها، وغيّر سائل المكابح كل سنتين.',
      'Pads and discs checked {km} km ago. Have them checked, and the brake fluid every 2 years.',
      '刹车片和刹车盘上次检查已过 {km} 公里。请检查，刹车油每 2 年更换。'),
  'Batterie de {n} ans ou plus': Tr('بطارية عمرها {n} سنوات أو أكثر',
      'Battery {n} years old or more', '电瓶已用 {n} 年或更久'),
  'La chaleur de l\'été algérien use les batteries : au-delà de 4 ans, fais-la tester avant qu\'elle ne te lâche.': Tr(
      'حرارة الصيف الجزائري تُتلف البطاريات: بعد 4 سنوات، افحصها قبل أن تخذلك.',
      'The Algerian summer heat wears batteries out: after 4 years, have it tested before it lets you down.',
      '阿尔及利亚夏季高温会损耗电瓶：超过 4 年请在它罢工前检测。'),
  'Pneus de {n} ans ou plus': Tr('إطارات عمرها {n} سنوات أو أكثر',
      'Tyres {n} years old or more', '轮胎已用 {n} 年或更久'),
  'Le caoutchouc durcit et craquelle avec le soleil : au-delà de 5 ans, fais vérifier les pneus (date DOT sur le flanc).': Tr(
      'المطاط يتصلّب ويتشقق مع الشمس: بعد 5 سنوات، افحص الإطارات (تاريخ DOT على الجانب).',
      'Rubber hardens and cracks in the sun: after 5 years, have the tyres checked (DOT date on the sidewall).',
      '橡胶会因日晒变硬开裂：超过 5 年请检查轮胎（胎侧 DOT 日期）。'),
  'Entretien de la climatisation':
      Tr('صيانة التكييف', 'Air-con service', '空调保养'),
  'Recharge, désinfection et filtre d\'habitacle tous les 2 ans, idéalement avant l\'été.': Tr(
      'الشحن والتعقيم وفلتر المقصورة كل سنتين، ويفضّل قبل الصيف.',
      'Recharge, disinfection and cabin filter every 2 years, ideally before summer.',
      '每 2 年加氟、消毒并更换空调滤，最好在夏季前。'),
  'Consommation en hausse de {p} %':
      Tr('ارتفاع الاستهلاك بـ {p} %', 'Consumption up {p}%', '油耗上升 {p}%'),
  'Vérifie d\'abord la pression des pneus, puis le filtre à air, les bougies (essence) ou les injecteurs (gasoil). Un frein qui frotte fait aussi consommer plus.': Tr(
      'افحص أولًا ضغط الإطارات، ثم فلتر الهواء، والشمعات (بنزين) أو الحاقنات (مازوت). المكبح الذي يحتك يزيد الاستهلاك أيضًا.',
      'Check tyre pressure first, then the air filter, spark plugs (petrol) or injectors (diesel). A dragging brake also raises consumption.',
      '先检查胎压，再查空气滤清器、火花塞（汽油）或喷油嘴（柴油）。刹车拖滞也会增加油耗。'),
  'Fais ton premier contrôle':
      Tr('قم بأول فحص', 'Do your first check', '做第一次检查'),
  '5 minutes, sans outil : huile, pneus, feux, batterie… La note de santé devient plus précise.': Tr(
      '5 دقائق دون أدوات: الزيت، الإطارات، الأضواء، البطارية… تصبح نقطة الصحة أدق.',
      '5 minutes, no tools: oil, tyres, lights, battery… The health score becomes more accurate.',
      '5 分钟，无需工具：机油、轮胎、灯光、电瓶……健康评分会更准确。'),
  'Contrôle du mois à faire':
      Tr('فحص الشهر مستحق', 'Monthly check due', '本月检查待完成'),
  'Pression des pneus et niveaux : une fois par mois et avant chaque long trajet.': Tr(
      'ضغط الإطارات والمستويات: مرة في الشهر وقبل كل سفر طويل.',
      'Tyre pressure and fluid levels: once a month and before every long trip.',
      '胎压和各液位：每月一次，长途前也要检查。'),
  'Vidange et filtres':
      Tr('تغيير الزيت والفلاتر', 'Oil change and filters', '机油与滤清器'),
  'Huile et filtre à huile tous les 10 000 km ou chaque année, le premier atteint.': Tr(
      'الزيت وفلتر الزيت كل 10 000 كم أو كل سنة، أيهما أسبق.',
      'Oil and oil filter every 10,000 km or every year, whichever comes first.',
      '机油和机滤每 10,000 公里或每年更换，以先到者为准。'),
  'Utilise l\'huile indiquée dans le manuel (ex. 5W30, 10W40) : la bonne norme compte plus que la marque.': Tr(
      'استعمل الزيت المذكور في الدليل (مثل 5W30، 10W40): المعيار الصحيح أهم من العلامة.',
      'Use the oil specified in the manual (e.g. 5W30, 10W40): the right spec matters more than the brand.',
      '使用手册规定的机油（如 5W30、10W40）：规格比品牌更重要。'),
  'Filtre à air tous les 20 000 km, plus souvent si tu roules dans le sable ou la poussière.':
      Tr(
          'فلتر الهواء كل 20 000 كم، وأكثر إن كنت تسير في الرمل أو الغبار.',
          'Air filter every 20,000 km, more often if you drive in sand or dust.',
          '空气滤清器每 20,000 公里更换，常在沙尘中行驶需更频繁。'),
  'Garde chaque facture : elle augmente la valeur de revente.': Tr(
      'احتفظ بكل فاتورة: فهي ترفع قيمة إعادة البيع.',
      'Keep every invoice: it raises the resale value.',
      '保留每张发票：能提高转售价值。'),
  'Refroidissement et chaleur':
      Tr('التبريد والحرارة', 'Cooling and heat', '冷却与高温'),
  'Ne jamais ouvrir le bouchon du radiateur moteur chaud.': Tr(
      'لا تفتح أبدًا غطاء المبرّد والمحرك ساخن.',
      'Never open the radiator cap when the engine is hot.',
      '发动机热时切勿打开水箱盖。'),
  'Utilise du liquide de refroidissement, pas de l\'eau seule : il protège aussi de la corrosion.':
      Tr(
          'استعمل سائل التبريد وليس الماء وحده: فهو يحمي أيضًا من التآكل.',
          'Use coolant, not plain water: it also protects against corrosion.',
          '使用冷却液而不是清水：它还能防腐蚀。'),
  'Si l\'aiguille de température monte : coupe la clim, mets le chauffage à fond et arrête-toi dès que possible.': Tr(
      'إذا ارتفع مؤشر الحرارة: أطفئ المكيف، شغّل التدفئة إلى أقصاها وتوقف في أقرب وقت.',
      'If the temperature needle rises: switch off the A/C, put the heater on full and stop as soon as possible.',
      '水温指针升高时：关闭空调，暖风开到最大，尽快停车。'),
  'Fais contrôler le ventilateur et les durites avant l\'été.': Tr(
      'افحص المروحة والخراطيم قبل الصيف.',
      'Have the fan and hoses checked before summer.',
      '夏季前检查风扇和水管。'),
  'Change-la au kilométrage ou à l\'âge indiqué par le constructeur (souvent 60 000 à 120 000 km ou 5 à 6 ans).': Tr(
      'غيّره عند الكيلومترات أو العمر الذي يحدده المصنّع (غالبًا 60 000 إلى 120 000 كم أو 5 إلى 6 سنوات).',
      'Change it at the mileage or age set by the maker (often 60,000 to 120,000 km or 5 to 6 years).',
      '按厂家规定的里程或年限更换（通常 60,000 至 120,000 公里或 5 至 6 年）。'),
  'Change la pompe à eau et les galets en même temps : la main-d\'œuvre est la même.': Tr(
      'غيّر مضخة الماء والبكرات في الوقت نفسه: اليد العاملة نفسها.',
      'Change the water pump and tensioners at the same time: the labour is the same.',
      '同时更换水泵和张紧轮：工时相同。'),
  'À l\'achat d\'une voiture d\'occasion sans facture, considère qu\'elle est à faire.':
      Tr(
          'عند شراء سيارة مستعملة دون فاتورة، اعتبر أنه يجب تغييره.',
          'When buying a used car with no invoice, assume it needs doing.',
          '购买无发票的二手车时，应视为需要更换。'),
  'Consommer moins': Tr('استهلاك أقل', 'Use less fuel', '更省油'),
  'Pneus bien gonflés : jusqu\'à 3 % d\'économie.': Tr(
      'إطارات منفوخة جيدًا: توفير حتى 3 %.',
      'Properly inflated tyres: up to 3% savings.',
      '胎压正确：最多省 3%。'),
  'Accélère doucement et passe les rapports tôt (vers 2 000 tr/min en gasoil, 2 500 en essence).': Tr(
      'تسارع بهدوء وغيّر السرعات مبكرًا (حوالي 2 000 دورة/د للمازوت، 2 500 للبنزين).',
      'Accelerate gently and shift up early (around 2,000 rpm for diesel, 2,500 for petrol).',
      '平缓加速并提早升挡（柴油约 2,000 转，汽油约 2,500 转）。'),
  'Anticipe : relâche l\'accélérateur au lieu de freiner au dernier moment.': Tr(
      'توقّع: ارفع قدمك عن الدوّاسة بدل الكبح في آخر لحظة.',
      'Anticipate: lift off the throttle instead of braking at the last moment.',
      '提前预判：松油门滑行，而不是最后一刻刹车。'),
  'Vide le coffre et retire la galerie de toit quand tu ne t\'en sers pas.': Tr(
      'أفرغ الصندوق وانزع حامل السقف عندما لا تستعمله.',
      'Empty the boot and remove the roof rack when you don\'t use it.',
      '清空后备箱，不用时拆下车顶行李架。'),
  'Au-delà de 90 km/h, la clim fenêtres fermées consomme moins que les fenêtres ouvertes.': Tr(
      'فوق 90 كم/سا، المكيف مع النوافذ المغلقة يستهلك أقل من النوافذ المفتوحة.',
      'Above 90 km/h, A/C with windows closed uses less than open windows.',
      '时速超过 90 公里时，关窗开空调比开窗更省油。'),
  'Rouler au GPL (Sirghaz)': Tr('السير بغاز البترول المميّع (سيرغاز)',
      'Driving on LPG (Sirghaz)', '使用液化石油气（Sirghaz）'),
  'Fais installer le kit uniquement par un installateur agréé, avec réception au service des mines.': Tr(
      'ركّب العدّة فقط عند مركّب معتمد، مع المصادقة لدى مصلحة المناجم.',
      'Have the kit fitted only by an approved installer, with approval from the mines department.',
      '只找认证安装商安装套件，并通过矿业部门验收。'),
  'Démarre et roule un peu à l\'essence chaque semaine pour garder le circuit essence en bon état.': Tr(
      'شغّل وسِر قليلًا بالبنزين كل أسبوع للحفاظ على دارة البنزين.',
      'Start and drive a little on petrol every week to keep the petrol system healthy.',
      '每周用汽油启动并行驶一会儿，保持汽油系统良好。'),
  'Contrôle le réservoir GPL et les filtres GPL tous les 20 000 km.': Tr(
      'افحص خزان الغاز وفلاتره كل 20 000 كم.',
      'Check the LPG tank and LPG filters every 20,000 km.',
      '每 20,000 公里检查液化气罐和滤清器。'),
  'Les bougies s\'usent plus vite au GPL : contrôle-les plus souvent.': Tr(
      'الشمعات تتآكل أسرع مع الغاز: افحصها أكثر.',
      'Spark plugs wear faster on LPG: check them more often.',
      '使用液化气时火花塞磨损更快：要更常检查。'),
  'Fais contrôler plaquettes et disques tous les 20 000 km.': Tr(
      'افحص الوسادات والأقراص كل 20 000 كم.',
      'Have pads and discs checked every 20,000 km.',
      '每 20,000 公里检查刹车片和刹车盘。'),
  'Bruit métallique, vibration ou pédale molle : va au garage sans attendre.': Tr(
      'صوت معدني أو اهتزاز أو دوّاسة رخوة: اذهب إلى الورشة فورًا.',
      'Metallic noise, vibration or soft pedal: go to the garage right away.',
      '有金属声、抖动或踏板发软：立即去修理厂。'),
  'Le liquide de frein se change tous les 2 ans, il absorbe l\'humidité.': Tr(
      'يُغيَّر سائل المكابح كل سنتين لأنه يمتص الرطوبة.',
      'Brake fluid is changed every 2 years, it absorbs moisture.',
      '刹车油每 2 年更换，它会吸收水分。'),
  'En descente longue, utilise le frein moteur (rapport inférieur) pour ne pas surchauffer les freins.': Tr(
      'في المنحدرات الطويلة، استعمل كبح المحرك (سرعة أدنى) لتجنب سخونة المكابح.',
      'On long descents, use engine braking (lower gear) so the brakes don\'t overheat.',
      '长下坡时用发动机制动（低挡），避免刹车过热。'),
  'Contrôle la pression une fois par mois, à froid, roue de secours comprise.':
      Tr(
          'افحص الضغط مرة في الشهر والإطارات باردة، بما فيها الاحتياطية.',
          'Check pressure once a month, when cold, spare wheel included.',
          '每月冷态检查一次胎压，包括备胎。'),
  'Ajoute 0,2 à 0,3 bar pour un long trajet chargé (voir étiquette de portière).':
      Tr(
          'أضف 0,2 إلى 0,3 بار لسفر طويل بحمولة (انظر ملصق الباب).',
          'Add 0.2 to 0.3 bar for a long loaded trip (see door label).',
          '满载长途时加 0.2 至 0.3 bar（见车门标签）。'),
  'Permute avant et arrière tous les 10 000 km pour une usure égale.': Tr(
      'بدّل الإطارات الأمامية والخلفية كل 10 000 كم لتآكل متساوٍ.',
      'Swap front and rear every 10,000 km for even wear.',
      '每 10,000 公里前后轮对调，使磨损均匀。'),
  'Une usure d\'un seul côté = parallélisme à refaire.': Tr(
      'تآكل من جهة واحدة = يجب ضبط الاستقامة.',
      'Wear on one side only = wheel alignment needed.',
      '单侧磨损 = 需要做四轮定位。'),
  'Remplace les pneus à 1,6 mm de gomme ou après 5 à 6 ans, même s\'ils semblent bons.': Tr(
      'غيّر الإطارات عند 1,6 مم من المطاط أو بعد 5 إلى 6 سنوات، حتى لو بدت جيدة.',
      'Replace tyres at 1.6 mm of tread or after 5 to 6 years, even if they look fine.',
      '胎纹剩 1.6 毫米或使用 5 至 6 年后更换，即使看起来还好。'),
  'Une batterie dure 4 à 5 ans, moins avec la chaleur.': Tr(
      'تدوم البطارية 4 إلى 5 سنوات، وأقل مع الحرارة.',
      'A battery lasts 4 to 5 years, less in the heat.',
      '电瓶寿命 4 至 5 年，高温下更短。'),
  'Moteur coupé, elle doit afficher au moins 12,4 V ; moins de 12,2 V = à recharger ou changer.': Tr(
      'والمحرك متوقف، يجب أن تعطي 12,4 فولت على الأقل؛ أقل من 12,2 فولت = اشحنها أو غيّرها.',
      'With the engine off it must show at least 12.4 V; under 12.2 V = recharge or replace.',
      '熄火时至少应有 12.4 V；低于 12.2 V 需充电或更换。'),
  'Nettoie les cosses oxydées avec de l\'eau chaude et du bicarbonate, puis graisse-les.': Tr(
      'نظّف الأقطاب المؤكسدة بالماء الساخن وبيكربونات الصوديوم، ثم ادهنها بالشحم.',
      'Clean corroded terminals with hot water and baking soda, then grease them.',
      '用热水和小苏打清洁氧化的接线柱，然后涂上润滑脂。'),
  'Si la voiture dort plus de 2 semaines, fais-la tourner 20 minutes ou débranche la borne négative.': Tr(
      'إذا بقيت السيارة متوقفة أكثر من أسبوعين، شغّلها 20 دقيقة أو افصل القطب السالب.',
      'If the car sits for more than 2 weeks, run it for 20 minutes or disconnect the negative terminal.',
      '车辆停放超过 2 周时，启动运行 20 分钟或断开负极。'),
  'Lave la voiture toutes les 2 semaines, et le dessous après la pluie, la mer ou le sel.': Tr(
      'اغسل السيارة كل أسبوعين، والجزء السفلي بعد المطر أو البحر أو الملح.',
      'Wash the car every 2 weeks, and the underside after rain, the sea or salt.',
      '每 2 周洗车一次，雨后、海边或撒盐路面后要冲洗底盘。'),
  'Traite un point de rouille dès qu\'il apparaît : ponçage, antirouille, peinture.': Tr(
      'عالج نقطة الصدأ فور ظهورها: صنفرة، مضاد صدأ، طلاء.',
      'Treat a rust spot as soon as it appears: sanding, rust inhibitor, paint.',
      '锈点一出现就处理：打磨、防锈、补漆。'),
  'Une cire 2 à 3 fois par an protège la peinture du soleil.': Tr(
      'التشميع 2 إلى 3 مرات في السنة يحمي الطلاء من الشمس.',
      'Waxing 2 to 3 times a year protects the paint from the sun.',
      '每年打蜡 2 至 3 次，保护漆面免受日晒。'),
  'Gare-toi à l\'ombre ou sous une housse : le soleil décolore la peinture et craquelle le tableau de bord.': Tr(
      'اركن في الظل أو تحت غطاء: الشمس تُبهت الطلاء وتشقق لوحة القيادة.',
      'Park in the shade or under a cover: the sun fades paint and cracks the dashboard.',
      '停在阴凉处或盖车衣：阳光会让漆面褪色、仪表台开裂。'),
  'Après un accident, demande une facture détaillée de tôlerie et garde les photos avant / après.': Tr(
      'بعد الحادث، اطلب فاتورة مفصلة للسمكرة واحتفظ بصور قبل / بعد.',
      'After an accident, ask for a detailed bodywork invoice and keep before / after photos.',
      '事故后索取详细钣金发票，并保留维修前后照片。'),
  'Sable, poussière et vent':
      Tr('الرمل والغبار والرياح', 'Sand, dust and wind', '沙尘与大风'),
  'Après un vent de sable, rince la voiture à l\'eau avant de l\'essuyer, pour ne pas rayer la peinture.': Tr(
      'بعد رياح رملية، اشطف السيارة بالماء قبل مسحها حتى لا تخدش الطلاء.',
      'After a sandstorm, rinse the car with water before wiping it, so as not to scratch the paint.',
      '沙尘天气后先用水冲洗再擦拭，以免划伤漆面。'),
  'Change plus souvent le filtre à air et le filtre d\'habitacle.': Tr(
      'غيّر فلتر الهواء وفلتر المقصورة أكثر.',
      'Change the air filter and cabin filter more often.',
      '更频繁地更换空气滤和空调滤。'),
  'Ne fais pas fonctionner les essuie-glaces à sec sur un pare-brise couvert de sable.':
      Tr(
          'لا تشغّل المسّاحات على زجاج مغطّى بالرمل وهو جاف.',
          'Don\'t run the wipers dry on a sand-covered windscreen.',
          '挡风玻璃有沙时不要干刮雨刮。'),
  'Vérifie tous les feux une fois par mois devant un mur ou une vitrine.': Tr(
      'افحص كل الأضواء مرة في الشهر أمام جدار أو واجهة.',
      'Check all lights once a month facing a wall or a shop window.',
      '每月对着墙或橱窗检查一次所有车灯。'),
  'Change les balais d\'essuie-glace chaque année, avant l\'hiver.': Tr(
      'غيّر شفرات المسّاحات كل سنة قبل الشتاء.',
      'Change the wiper blades every year, before winter.',
      '每年冬季前更换雨刮片。'),
  'Fais réparer un impact de pare-brise vite : la chaleur le transforme en fissure.':
      Tr(
          'أصلح أثر الزجاج بسرعة: الحرارة تحوّله إلى شق.',
          'Get a windscreen chip repaired quickly: heat turns it into a crack.',
          '挡风玻璃裂点要尽快修：高温会让它变成裂缝。'),
  'Des phares jaunis se rénovent (polissage) : la lumière peut doubler.': Tr(
      'المصابيح المصفرّة تُجدَّد بالتلميع: قد يتضاعف الضوء.',
      'Yellowed headlights can be restored (polishing): light output can double.',
      '发黄的大灯可以抛光翻新：亮度可提高一倍。'),
  'Aspire régulièrement : le sable abîme la moquette et les rails des sièges.':
      Tr(
          'نظّف بالمكنسة بانتظام: الرمل يُتلف السجاد وسكك المقاعد.',
          'Vacuum regularly: sand damages the carpet and seat rails.',
          '定期吸尘：沙子会损坏地毯和座椅滑轨。'),
  'Un pare-soleil protège le tableau de bord et garde l\'habitacle plus frais.':
      Tr(
          'واقي الشمس يحمي لوحة القيادة ويُبقي المقصورة أبرد.',
          'A sunshade protects the dashboard and keeps the cabin cooler.',
          '遮阳挡保护仪表台并让车内更凉爽。'),
  'Odeur d\'humidité ou buée persistante : vérifie les joints et le filtre d\'habitacle.':
      Tr(
          'رائحة رطوبة أو ضباب مستمر: افحص الحشوات وفلتر المقصورة.',
          'Damp smell or persistent fogging: check the seals and cabin filter.',
          '有潮味或雾气不散：检查密封条和空调滤。'),
  'Fais tourner la clim 10 minutes chaque semaine, même en hiver, pour garder les joints souples.': Tr(
      'شغّل المكيف 10 دقائق كل أسبوع، حتى في الشتاء، للحفاظ على ليونة الحشوات.',
      'Run the A/C for 10 minutes every week, even in winter, to keep the seals supple.',
      '每周开空调 10 分钟，冬天也要，保持密封件柔软。'),
  'Recharge et désinfection tous les 2 ans, avant l\'été.': Tr(
      'الشحن والتعقيم كل سنتين، قبل الصيف.',
      'Recharge and disinfection every 2 years, before summer.',
      '每 2 年加氟和消毒一次，在夏季前。'),
  'Coupe la clim 2 minutes avant d\'arriver et laisse la ventilation : moins d\'odeurs et de moisissures.': Tr(
      'أطفئ المكيف قبل الوصول بدقيقتين واترك التهوية: روائح وعفن أقل.',
      'Switch off the A/C 2 minutes before arriving and leave the fan on: fewer smells and less mould.',
      '到达前 2 分钟关空调、保持通风：减少异味和霉菌。'),
  'Avant un long trajet': Tr('قبل سفر طويل', 'Before a long trip', '长途出行前'),
  'Pression des pneus (roue de secours comprise), niveaux d\'huile, de refroidissement et de lave-glace.': Tr(
      'ضغط الإطارات (بما فيها الاحتياطية)، مستويات الزيت والتبريد وسائل الزجاج.',
      'Tyre pressure (spare included), oil, coolant and washer fluid levels.',
      '胎压（含备胎）、机油、冷却液和玻璃水液位。'),
  'Feux, essuie-glaces, freins : tout doit être parfait.': Tr(
      'الأضواء، المسّاحات، المكابح: كل شيء يجب أن يكون مثاليًا.',
      'Lights, wipers, brakes: everything must be perfect.',
      '灯光、雨刮、刹车：一切都要完好。'),
  'Gilet, triangle, extincteur, trousse de secours, eau et chargeur de téléphone.': Tr(
      'سترة عاكسة، مثلث، مطفأة، علبة إسعافات، ماء وشاحن الهاتف.',
      'Vest, warning triangle, extinguisher, first-aid kit, water and phone charger.',
      '反光背心、三角警示牌、灭火器、急救包、水和手机充电器。'),
  'Pause toutes les 2 heures. En été, roule tôt le matin ou le soir.': Tr(
      'استراحة كل ساعتين. في الصيف، سافر باكرًا صباحًا أو مساءً.',
      'Take a break every 2 hours. In summer, drive early morning or in the evening.',
      '每 2 小时休息一次。夏天尽量清晨或傍晚出行。'),
  'Préparer la vente': Tr('التحضير للبيع', 'Getting ready to sell', '准备出售'),
  'Un carnet complet avec factures et photos rassure l\'acheteur et fait monter le prix.': Tr(
      'دفتر كامل بالفواتير والصور يطمئن المشتري ويرفع السعر.',
      'A complete logbook with invoices and photos reassures the buyer and raises the price.',
      '附发票和照片的完整保养手册能让买家放心并提高售价。'),
  'Fais le contrôle mensuel juste avant : la note de santé apparaît dans le PDF du carnet.': Tr(
      'قم بالفحص الشهري قبيل البيع: تظهر نقطة الصحة في ملف PDF للدفتر.',
      'Do the monthly check just before: the health score appears in the logbook PDF.',
      '出售前做一次月度检查：健康评分会显示在手册 PDF 中。'),
  'Un lavage complet et un intérieur propre valent souvent plus qu\'ils ne coûtent.':
      Tr(
          'الغسيل الكامل والمقصورة النظيفة تستحق غالبًا أكثر من كلفتها.',
          'A full wash and a clean interior are often worth more than they cost.',
          '彻底清洗和干净的内饰通常物超所值。'),
  'Prépare carte grise, contrôle technique et vignette à jour.': Tr(
      'حضّر البطاقة الرمادية والمراقبة التقنية والقسيمة محدّثة.',
      'Have the registration card, roadworthiness test and road tax up to date.',
      '准备好最新的行驶证、车检和车船税。'),
  'Santé du véhicule': Tr('صحة المركبة', 'Vehicle health', '车辆健康'),
  '{n} point(s) urgent(s) à traiter': Tr('{n} نقطة عاجلة للمعالجة',
      '{n} urgent item(s) to handle', '{n} 项紧急事项待处理'),
  'Dernier contrôle le {date}':
      Tr('آخر فحص في {date}', 'Last check on {date}', '上次检查：{date}'),
  'Note de santé': Tr('نقطة الصحة', 'Health score', '健康评分'),
  'Calculée avec ton carnet. Fais le contrôle du mois pour la rendre précise.': Tr(
      'محسوبة من دفترك. قم بفحص الشهر لتكون أدق.',
      'Calculated from your logbook. Do the monthly check to make it accurate.',
      '根据你的手册计算。完成本月检查让评分更准确。'),
  'Faire le contrôle du mois (5 min)':
      Tr('قم بفحص الشهر (5 د)', 'Do the monthly check (5 min)', '进行本月检查（5 分钟）'),
  'Prochain contrôle conseillé : {date}': Tr('الفحص القادم المقترح: {date}',
      'Next recommended check: {date}', '建议下次检查：{date}'),
  'État par partie': Tr('الحالة حسب الجزء', 'Condition by area', '各部位状况'),
  'non vérifié': Tr('غير مفحوص', 'not checked', '未检查'),
  'Conseils pour ta voiture':
      Tr('نصائح لسيارتك', 'Advice for your car', '给你的爱车的建议'),
  'Rien d\'urgent. Continue comme ça !': Tr(
      'لا شيء عاجل. واصل هكذا!', 'Nothing urgent. Keep it up!', '没有紧急事项。继续保持！'),
  'Fiches pratiques : de la mécanique à la tôlerie': Tr(
      'بطاقات عملية: من الميكانيك إلى السمكرة',
      'Practical guides: from mechanics to bodywork',
      '实用指南：从机械到钣金'),
  'Carnet en PDF avec la note de santé': Tr('الدفتر بصيغة PDF مع نقطة الصحة',
      'Logbook PDF with the health score', '含健康评分的手册 PDF'),
  'Conseils généraux rédigés par CarAudit365. Suis toujours le manuel de ton véhicule et l\'avis de ton garagiste.': Tr(
      'نصائح عامة كتبها CarAudit365. اتبع دائمًا دليل سيارتك ورأي ميكانيكيك.',
      'General advice written by CarAudit365. Always follow your vehicle manual and your mechanic\'s advice.',
      'CarAudit365 编写的通用建议。请始终遵循车辆手册和修理师傅的意见。'),
  'Contrôle du mois': Tr('فحص الشهر', 'Monthly check', '月度检查'),
  'Moteur froid, voiture garée à plat. Pour chaque point, choisis Bon, À surveiller ou À réparer. Tu peux en sauter.': Tr(
      'المحرك بارد والسيارة على أرض مستوية. لكل نقطة اختر جيد أو للمراقبة أو للإصلاح. يمكنك تخطي بعضها.',
      'Engine cold, car parked on level ground. For each item choose Good, Keep an eye on or Needs repair. You can skip some.',
      '发动机冷却、车辆停在平地。每项选择良好、需留意或需维修。可以跳过。'),
  'Kilométrage actuel': Tr('العدّاد الحالي', 'Current mileage', '当前里程'),
  'Pressions mesurées (facultatif)': Tr(
      'الضغوط المقاسة (اختياري)', 'Measured pressures (optional)', '实测胎压（可选）'),
  'Avant G': Tr('أمامي يسار', 'Front L', '左前'),
  'Avant D': Tr('أمامي يمين', 'Front R', '右前'),
  'Arrière G': Tr('خلفي يسار', 'Rear L', '左后'),
  'Arrière D': Tr('خلفي يمين', 'Rear R', '右后'),
  'Conseillé avant': Tr('الموصى به أمامًا', 'Recommended front', '前轮建议值'),
  'Conseillé arrière': Tr('الموصى به خلفًا', 'Recommended rear', '后轮建议值'),
  'Tension au multimètre (facultatif)': Tr(
      'الجهد بالمقياس (اختياري)', 'Multimeter voltage (optional)', '万用表电压（可选）'),
  'Moteur coupé depuis 1 h : 12,6 V = pleine, moins de 12,2 V = faible.': Tr(
      'المحرك متوقف منذ ساعة: 12,6 فولت = مشحونة، أقل من 12,2 فولت = ضعيفة.',
      'Engine off for 1 h: 12.6 V = full, under 12.2 V = weak.',
      '熄火 1 小时后：12.6 V = 满电，低于 12.2 V = 电量低。'),
  'Enregistrer le contrôle ({n}/{t})':
      Tr('حفظ الفحص ({n}/{t})', 'Save the check ({n}/{t})', '保存检查（{n}/{t}）'),
  'Ajouter un plein': Tr('إضافة تعبئة', 'Add a fill-up', '添加一次加油'),
  'Suis ta consommation réelle':
      Tr('تابع استهلاكك الحقيقي', 'Track your real consumption', '追踪真实油耗'),
  'À chaque passage à la pompe, note le montant, le prix au litre et le kilométrage. Après deux pleins complets, tu vois ta consommation aux 100 km et ce que te coûte chaque kilomètre.': Tr(
      'في كل مرة في المحطة، سجّل المبلغ وسعر اللتر والعدّاد. بعد تعبئتين كاملتين، ترى استهلاكك لكل 100 كم وكلفة كل كيلومتر.',
      'Each time at the pump, note the amount, the price per litre and the mileage. After two full fill-ups you see your consumption per 100 km and what each kilometre costs.',
      '每次加油记录金额、单价和里程。两次加满后，即可看到百公里油耗和每公里成本。'),
  'Moyenne aux 100 km': Tr('المعدل لكل 100 كم', 'Average per 100 km', '百公里平均'),
  'Dernier plein aux 100 km':
      Tr('آخر تعبئة لكل 100 كم', 'Last fill-up per 100 km', '最近一次百公里'),
  'Coût aux 100 km': Tr('الكلفة لكل 100 كم', 'Cost per 100 km', '百公里费用'),
  'Parcourus par mois': Tr('المقطوع شهريًا', 'Driven per month', '每月行驶'),
  'Encore un plein complet avec le kilométrage pour calculer ta consommation.':
      Tr(
          'تعبئة كاملة أخرى مع العدّاد لحساب استهلاكك.',
          'One more full fill-up with the mileage to calculate your consumption.',
          '再加满一次并记录里程即可计算油耗。'),
  'Carburant par mois': Tr('الوقود شهريًا', 'Fuel per month', '每月燃油'),
  'Total : {a} · {l} litres · {n} plein(s)': Tr(
      'المجموع: {a} · {l} لتر · {n} تعبئة',
      'Total: {a} · {l} litres · {n} fill-up(s)',
      '合计：{a} · {l} 升 · {n} 次加油'),
  'Par énergie': Tr('حسب الطاقة', 'By fuel type', '按燃料'),
  'Le GPL t\'a fait économiser environ {a}':
      Tr('وفّر لك الغاز حوالي {a}', 'LPG saved you about {a}', '液化气为你节省约 {a}'),
  'Comparé au coût aux 100 km de tes pleins d\'essence.': Tr(
      'مقارنة بكلفة 100 كم لتعبئات البنزين.',
      'Compared with the cost per 100 km of your petrol fill-ups.',
      '与汽油加油的百公里费用相比。'),
  'Évolution de la consommation':
      Tr('تطور الاستهلاك', 'Consumption trend', '油耗变化'),
  'Meilleur : {b} L/100 km':
      Tr('الأفضل: {b} ل/100 كم', 'Best: {b} L/100 km', '最佳：{b} 升/百公里'),
  'Mes pleins': Tr('تعبئاتي', 'My fill-ups', '我的加油记录'),
  'plein partiel': Tr('تعبئة جزئية', 'partial fill-up', '未加满'),
  'Appui long sur un plein pour le supprimer.': Tr(
      'اضغط مطولًا على تعبئة لحذفها.',
      'Long-press a fill-up to delete it.',
      '长按一条加油记录可删除。'),
  'Nouveau plein': Tr('تعبئة جديدة', 'New fill-up', '新加油记录'),
  'Montant payé': Tr('المبلغ المدفوع', 'Amount paid', '支付金额'),
  'Prix au litre': Tr('سعر اللتر', 'Price per litre', '每升价格'),
  'Litres': Tr('لترات', 'Litres', '升'),
  'Compteur': Tr('العدّاد', 'Odometer', '里程表'),
  'Plein complet (jusqu\'au déclic)': Tr('تعبئة كاملة (حتى التوقف التلقائي)',
      'Full tank (until the nozzle clicks)', '加满（直到油枪跳枪）'),
  'Nécessaire pour calculer la consommation exacte.': Tr(
      'ضروري لحساب الاستهلاك بدقة.',
      'Needed to calculate the exact consumption.',
      '计算准确油耗所必需。'),
  'Indique le montant et le prix au litre.': Tr('أدخل المبلغ وسعر اللتر.',
      'Enter the amount and the price per litre.', '请输入金额和每升价格。'),
  'Kilométrage invalide.':
      Tr('عدد كيلومترات غير صالح.', 'Invalid mileage.', '里程无效。'),
  'Édité le {date}': Tr('صدر في {date}', 'Issued on {date}', '生成于 {date}'),
  'Données déclarées par le propriétaire dans CarAudit365.': Tr(
      'بيانات صرّح بها المالك في CarAudit365.',
      'Data declared by the owner in CarAudit365.',
      '数据由车主在 CarAudit365 中申报。'),
  'Note de santé du véhicule':
      Tr('نقطة صحة المركبة', 'Vehicle health score', '车辆健康评分'),
  'Note calculée à partir du carnet (aucun contrôle du propriétaire).': Tr(
      'نقطة محسوبة من الدفتر (دون فحص من المالك).',
      'Score calculated from the logbook (no owner check).',
      '评分根据保养手册计算（车主未做检查）。'),
  'Dernier contrôle du propriétaire le {date}.': Tr('آخر فحص للمالك في {date}.',
      'Owner\'s last check on {date}.', '车主上次检查：{date}。'),
  'Points à surveiller': Tr('نقاط للمراقبة', 'Items to watch', '需关注事项'),
  'Historique d\'entretien': Tr('سجل الصيانة', 'Maintenance history', '保养记录'),
  'Consommation réelle': Tr('الاستهلاك الحقيقي', 'Real consumption', '真实油耗'),
  'Énergie': Tr('الطاقة', 'Fuel type', '燃料'),
  'Kilomètres suivis':
      Tr('الكيلومترات المتابَعة', 'Kilometres tracked', '记录里程'),
  'Essence': Tr('بنزين', 'Petrol', '汽油'),
  'Gasoil': Tr('مازوت', 'Diesel', '柴油'),
  'GPL / Sirghaz':
      Tr('غاز البترول المميّع / سيرغاز', 'LPG / Sirghaz', '液化气 / Sirghaz'),
  'Santé': Tr('الصحة', 'Health', '健康'),
  'Consommation': Tr('الاستهلاك', 'Consumption', '油耗'),
  'Les pleins se notent dans Consommation': Tr('تُسجَّل التعبئات في الاستهلاك',
      'Fill-ups go in Consumption', '加油记录在“油耗”中填写'),
  'Pression des pneus, niveaux, feux et batterie : 5 minutes pour garder ta voiture en forme.': Tr(
      'ضغط الإطارات، المستويات، الأضواء والبطارية: 5 دقائق للحفاظ على سيارتك في حالة جيدة.',
      'Tyre pressure, fluid levels, lights and battery: 5 minutes to keep your car in shape.',
      '胎压、液位、灯光和电瓶：5 分钟让爱车保持良好状态。'),
  'Kilométrage': Tr('الكيلومترات', 'Mileage', '里程'),
  'Intervention': Tr('التدخل', 'Service', '项目'),
  'Garantie': Tr('الضمان', 'Guarantee', '保证'),
  'Date': Tr('التاريخ', 'Date', '日期'),
  'Enregistrer': Tr('حفظ', 'Save', '保存'),
  'Carnet d\'entretien': Tr('دفتر الصيانة', 'Maintenance logbook', '保养手册'),
  'page {n}/{total}':
      Tr('صفحة {n}/{total}', 'page {n}/{total}', '第 {n}/{total} 页'),
  'Aucun entretien enregistré pour le moment.': Tr(
      'لا توجد صيانة مسجلة حاليًا.', 'No maintenance recorded yet.', '暂无保养记录。'),
  'Carnet indisponible pour le moment.': Tr(
      'الدفتر غير متاح حاليًا.', 'Logbook unavailable for now.', '保养手册暂不可用。'),
  'Essai gratuit terminé':
      Tr('انتهت الفترة التجريبية المجانية', 'Free trial ended', '免费试用已结束'),
  'Abonnement carnet : {price} par an pour {n} véhicules. Ton historique reste visible ; l\'abonnement permet de continuer à ajouter interventions, contrôles et rappels. Le suivi des pleins reste gratuit.':
      Tr('اشتراك الدفتر: {price} سنويًا لـ {n} مركبات. يبقى سجلك ظاهرًا؛ والاشتراك يتيح مواصلة إضافة التدخلات والفحوص والتذكيرات. تبقى متابعة التعبئات مجانية.', 'Logbook subscription: {price} per year for {n} vehicles. Your history stays visible; the subscription lets you keep adding services, checks and reminders. Fill-up tracking stays free.', '保养手册订阅：每年 {price}，最多 {n} 辆车。你的记录依然可见；订阅后可继续添加保养、检查和提醒。加油记录始终免费。'),
  'Véhicules inclus :':
      Tr('المركبات المشمولة:', 'Vehicles included:', '包含的车辆：'),
  'Essai gratuit : encore {n} jour(s)':
      Tr('تجربة مجانية: بقي {n} يوم', 'Free trial: {n} day(s) left', '免费试用：还剩 {n} 天'),
  'Essai terminé · lecture seule · {price}/an':
      Tr('انتهت التجربة · قراءة فقط · {price}/سنة', 'Trial ended · read-only · {price}/year', '试用结束 · 只读 · {price}/年'),
  'Dernier jour d\'essai du carnet':
      Tr('آخر يوم في تجربة الدفتر', 'Last day of your logbook trial', '保养手册试用最后一天'),
  'Essai du carnet : encore {n} jours':
      Tr('تجربة الدفتر: بقي {n} أيام', 'Logbook trial: {n} days left', '保养手册试用：还剩 {n} 天'),
  'Abonnement carnet : 500 DA par an pour 2 véhicules. Ton historique est conservé, et le suivi des pleins reste gratuit.':
      Tr('اشتراك الدفتر: 500 دج سنويًا لمركبتين. يُحفظ سجلك، وتبقى متابعة التعبئات مجانية.', 'Logbook subscription: 500 DA per year for 2 vehicles. Your history is kept, and fill-up tracking stays free.', '保养手册订阅：每年 500 第纳尔，含 2 辆车。你的记录会保留，加油记录始终免费。'),
  'Carnet d\'entretien : {n} véhicule(s), 1 an':
      Tr('دفتر الصيانة: {n} مركبة، سنة واحدة', 'Maintenance logbook: {n} vehicle(s), 1 year', '保养手册：{n} 辆车，1 年'),
  'Paiement réussi ! Ton carnet est actif jusqu’au {date}.':
      Tr('تم الدفع بنجاح! دفترك نشط حتى {date}.', 'Payment successful! Your logbook is active until {date}.', '支付成功！你的保养手册有效期至 {date}。'),
};
