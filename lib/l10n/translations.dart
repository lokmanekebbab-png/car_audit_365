import 'l10n.dart';

/// Traductions (arabe, anglais, chinois) indexées par le texte français.
/// Un texte absent de cette table reste affiché en français.
const Map<String, Tr> kTranslations = {
  // Navigation
  'Rapports': Tr('التقارير', 'Reports', '报告'),
  'Vérifie une auto': Tr('افحص سيارة', 'Check a car', '查车'),
  'Compte': Tr('الحساب', 'Account', '账户'),

  // Vérifie une auto
  'Acheter des rapports': Tr('شراء تقارير', 'Buy reports', '购买报告'),
  "Vérifie l'historique d'une voiture":
      Tr('افحص تاريخ السيارة', "Check a car's history", '查询车辆历史'),
  'Nos rapports rassemblent les données de plusieurs bases internationales : kilométrage, dommages, vol, rappels et caractéristiques.': Tr(
      'تجمع تقاريرنا بيانات من عدة قواعد دولية: عدد الكيلومترات، الأضرار، السرقة، الاستدعاءات والمواصفات.',
      'Our reports combine data from several international databases: mileage, damage, theft, recalls and specifications.',
      '我们的报告汇集多个国际数据库的数据：里程、损伤、盗抢、召回和配置参数。'),
  'Voir un exemple de rapport':
      Tr('عرض نموذج تقرير', 'See a sample report', '查看示例报告'),
  'VIN': Tr('VIN', 'VIN', 'VIN'),
  'IMM': Tr('الترقيم', 'Plate', '车牌'),
  'Entrer le VIN ici': Tr('أدخل رقم VIN هنا', 'Enter the VIN here', '在此输入VIN码'),
  "Entrer l'immatriculation":
      Tr('أدخل رقم الترقيم', 'Enter the plate number', '输入车牌号'),
  'Numéro VIN invalide : 17 caractères, lettres et chiffres.': Tr(
      'رقم VIN غير صالح: 17 حرفًا ورقمًا.',
      'Invalid VIN: 17 characters, letters and digits.',
      'VIN码无效：应为17位字母和数字。'),
  'La recherche par immatriculation arrive bientôt. Utilise le numéro VIN (carte grise, case E).': Tr(
      'البحث برقم الترقيم قريبًا. استعمل رقم VIN (البطاقة الرمادية، الخانة E).',
      'Plate search is coming soon. Please use the VIN (registration card, box E).',
      '车牌查询即将上线，请使用VIN码（行驶证E栏）。'),
  'Où trouver le numéro VIN ?':
      Tr('أين أجد رقم VIN؟', 'Where do I find the VIN?', '在哪里找到VIN码？'),
  'Le VIN compte 17 caractères. Tu le trouves sur la carte grise (case E), en bas du pare-brise côté conducteur, ou sur le montant de la portière avant.': Tr(
      'يتكون رقم VIN من 17 حرفًا. تجده في البطاقة الرمادية (الخانة E)، أسفل الزجاج الأمامي من جهة السائق، أو على إطار الباب الأمامي.',
      'The VIN has 17 characters. You will find it on the registration card (box E), at the bottom of the windscreen on the driver side, or on the front door pillar.',
      'VIN码共17位，可在行驶证（E栏）、驾驶员侧挡风玻璃下方或前门立柱上找到。'),
  'Ce véhicule pourrait avoir un kilométrage falsifié': Tr(
      'قد يكون عداد هذه السيارة مزورًا',
      'This vehicle may have a tampered odometer',
      '该车辆里程可能被篡改'),
  'Dernier kilométrage connu : 137 000 km': Tr(
      'آخر عدد كيلومترات معروف: 137 000 كم',
      'Last known mileage: 137,000 km',
      '最后已知里程：137 000 公里'),
  'Aucun signalement de vol':
      Tr('لا يوجد بلاغ سرقة', 'No theft report', '无盗抢记录'),

  // Offres et paiement
  'Ta prochaine voiture mérite un historique sans mauvaise surprise': Tr(
      'سيارتك القادمة تستحق تاريخًا بلا مفاجآت سيئة',
      'Your next car deserves a history with no bad surprises',
      '你的下一辆车值得拥有一份没有意外的历史'),
  'Vérifier 1 voiture': Tr('فحص سيارة واحدة', 'Check 1 car', '查询1辆车'),
  'Vérifier {n} voitures': Tr('فحص {n} سيارات', 'Check {n} cars', '查询{n}辆车'),
  'Prix total': Tr('السعر الإجمالي', 'Total price', '总价'),
  'Total': Tr('المجموع', 'Total', '合计'),
  '/ rapport': Tr('/ تقرير', '/ report', '/ 份'),
  'PLUS TU VÉRIFIES, MOINS TU PAIES': Tr('كلما فحصت أكثر، دفعت أقل',
      'THE MORE YOU CHECK, THE LESS YOU PAY', '查得越多，付得越少'),
  'Le plus populaire': Tr('الأكثر طلبًا', 'Most popular', '最受欢迎'),
  'Rapport complet, à utiliser dans les 6 mois': Tr(
      'تقرير كامل، صالح للاستعمال خلال 6 أشهر',
      'Full report, to use within 6 months',
      '完整报告，6个月内有效'),
  'Kilométrage, dommages, vol, rappels et caractéristiques': Tr(
      'الكيلومترات، الأضرار، السرقة، الاستدعاءات والمواصفات',
      'Mileage, damage, theft, recalls and specifications',
      '里程、损伤、盗抢、召回和配置'),
  'Rapport PDF téléchargeable et partageable': Tr(
      'تقرير PDF قابل للتحميل والمشاركة',
      'Downloadable and shareable PDF report',
      '可下载和分享的PDF报告'),
  'Acheter 1 rapport · {p}':
      Tr('شراء تقرير واحد · {p}', 'Buy 1 report · {p}', '购买1份报告 · {p}'),
  'Acheter {n} rapports · {p}':
      Tr('شراء {n} تقارير · {p}', 'Buy {n} reports · {p}', '购买{n}份报告 · {p}'),
  'Choisis ton moyen de paiement':
      Tr('اختر وسيلة الدفع', 'Choose your payment method', '选择支付方式'),
  '1 rapport': Tr('تقرير واحد', '1 report', '1份报告'),
  '{n} rapports': Tr('{n} تقارير', '{n} reports', '{n}份报告'),
  'Carte Edahabia (Algérie Poste)': Tr('بطاقة الذهبية (بريد الجزائر)',
      'Edahabia card (Algérie Poste)', 'Edahabia卡（阿尔及利亚邮政）'),
  'Carte CIB': Tr('بطاقة CIB', 'CIB card', 'CIB银行卡'),
  'Paiement sécurisé par Chargily Pay': Tr('دفع آمن عبر Chargily Pay',
      'Secure payment by Chargily Pay', '由Chargily Pay提供安全支付'),
  'Paiement réussi ! {n} rapport(s) ajouté(s) à ton compte.': Tr(
      'تم الدفع بنجاح! أُضيف {n} تقرير إلى حسابك.',
      'Payment successful! {n} report(s) added to your account.',
      '支付成功！已向你的账户添加{n}份报告。'),
  "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.": Tr(
      'لم يتم تأكيد الدفع بعد. أعد المحاولة بعد لحظات.',
      'The payment is not confirmed yet. Try again in a moment.',
      '付款尚未确认，请稍后再试。'),
  'Le paiement a échoué ou a été annulé.': Tr('فشل الدفع أو تم إلغاؤه.',
      'The payment failed or was cancelled.', '支付失败或已取消。'),
  'Paiement indisponible : clé Chargily non configurée.': Tr(
      'الدفع غير متاح: مفتاح Chargily غير مُعدّ.',
      'Payment unavailable: Chargily key not configured.',
      '支付不可用：未配置Chargily密钥。'),

  // Aperçu
  'Aperçu du véhicule': Tr('نظرة على السيارة', 'Vehicle overview', '车辆概览'),
  'Impossible de décoder ce VIN':
      Tr('تعذر فك رقم VIN هذا', 'Unable to decode this VIN', '无法解析此VIN码'),
  'Véhicule': Tr('سيارة', 'Vehicle', '车辆'),
  'Ce que contient le rapport complet':
      Tr('محتوى التقرير الكامل', 'What the full report includes', '完整报告包含'),
  'Photos': Tr('الصور', 'Photos', '照片'),
  'Historique du kilométrage':
      Tr('تاريخ الكيلومترات', 'Mileage history', '里程历史'),
  'Dommages et sinistres':
      Tr('الأضرار والحوادث', 'Damage and accidents', '损伤与事故'),
  'Vérification de vol': Tr('التحقق من السرقة', 'Theft check', '盗抢查询'),
  'Rappels constructeur':
      Tr('استدعاءات الصانع', 'Manufacturer recalls', '厂家召回'),
  'Chronologie': Tr('التسلسل الزمني', 'Timeline', '时间线'),
  'Spécifications complètes':
      Tr('المواصفات الكاملة', 'Full specifications', '完整配置'),
  'Rapport PDF téléchargeable':
      Tr('تقرير PDF قابل للتحميل', 'Downloadable PDF report', '可下载PDF报告'),
  'Ouvrir le rapport': Tr('فتح التقرير', 'Open the report', '打开报告'),
  'Obtenir le rapport (1 crédit)': Tr('الحصول على التقرير (رصيد واحد)',
      'Get the report (1 credit)', '获取报告（1次额度）'),
  'Acheter le rapport complet':
      Tr('شراء التقرير الكامل', 'Buy the full report', '购买完整报告'),
  'Recherche dans les bases de données…': Tr(
      'جارٍ البحث في قواعد البيانات…', 'Searching the databases…', '正在查询数据库…'),

  // Rapport
  'Rapport': Tr('التقرير', 'Report', '报告'),
  'Échantillon de rapport': Tr('نموذج تقرير', 'Sample report', '示例报告'),
  'Aperçu': Tr('نظرة عامة', 'Overview', '概览'),
  'Kilométrage': Tr('الكيلومترات', 'Mileage', '里程'),
  'Dommage': Tr('الأضرار', 'Damage', '损伤'),
  'Vol': Tr('السرقة', 'Theft', '盗抢'),
  'Rappels': Tr('الاستدعاءات', 'Recalls', '召回'),
  'Spécifications': Tr('المواصفات', 'Specifications', '配置参数'),
  "Ceci est un rapport d'exemple":
      Tr('هذا نموذج تقرير', 'This is a sample report', '这是示例报告'),
  'Les données servent de démonstration. Un vrai rapport utilise les bases de données en ligne pour le VIN saisi.': Tr(
      'البيانات للعرض فقط. التقرير الحقيقي يستعمل قواعد البيانات على الإنترنت لرقم VIN المُدخل.',
      'The data is for demonstration. A real report uses the online databases for the VIN entered.',
      '数据仅用于演示。真实报告会根据输入的VIN码查询在线数据库。'),
  'Généré le {d}': Tr('أُنشئ في {d}', 'Generated on {d}', '生成于 {d}'),
  'Télécharger le PDF': Tr('تحميل PDF', 'Download PDF', '下载PDF'),
  'Résumé du rapport': Tr('ملخص التقرير', 'Report summary', '报告摘要'),
  'Aucun problème détecté':
      Tr('لم يتم رصد أي مشكلة', 'No issues found', '未发现问题'),
  'Attention': Tr('تنبيه', 'Warning', '注意'),
  'Aucune donnée trouvée':
      Tr('لم يتم العثور على بيانات', 'No data found', '未找到数据'),
  'Aucun relevé kilométrique trouvé.': Tr('لم يتم العثور على أي قراءة للعداد.',
      'No mileage records found.', '未找到里程记录。'),
  'Possible fraude au kilométrage détectée.': Tr(
      'احتمال تزوير في عداد الكيلومترات.',
      'Possible mileage fraud detected.',
      '检测到可能的里程造假。'),
  '{n} relevés, dernier : {km}.': Tr('{n} قراءات، الأخيرة: {km}.',
      '{n} records, latest: {km}.', '{n}条记录，最新：{km}。'),
  'Nous avons trouvé {n} entrée(s) pour ce véhicule.': Tr(
      'وجدنا {n} سجل(ات) لهذه السيارة.',
      'We found {n} record(s) for this vehicle.',
      '我们找到该车辆的{n}条记录。'),
  'Aucun dommage enregistré dans les bases consultées.': Tr(
      'لا توجد أضرار مسجلة في القواعد التي تم فحصها.',
      'No damage recorded in the databases checked.',
      '所查数据库中没有损伤记录。'),
  'Contrôle de vol indisponible.':
      Tr('التحقق من السرقة غير متاح.', 'Theft check unavailable.', '盗抢查询不可用。'),
  'Ce véhicule est signalé volé !': Tr('هذه السيارة مُبلغ عنها كمسروقة!',
      'This vehicle is reported stolen!', '该车辆已被报告被盗！'),
  'Aucune trace de vol trouvée.':
      Tr('لا يوجد أثر للسرقة.', 'No trace of theft found.', '未发现盗抢记录。'),
  'Aucun rappel constructeur trouvé.': Tr('لا توجد استدعاءات من الصانع.',
      'No manufacturer recall found.', '未发现厂家召回。'),
  '{n} rappel(s) de sécurité.':
      Tr('{n} استدعاء(ات) سلامة.', '{n} safety recall(s).', '{n}项安全召回。'),
  'Aucune photo trouvée pour ce véhicule.': Tr('لا توجد صور لهذه السيارة.',
      'No photos found for this vehicle.', '未找到该车辆的照片。'),
  'Photos du modèle, à titre indicatif.': Tr('صور الطراز، للإشارة فقط.',
      'Photos of the model, for reference only.', '车型照片，仅供参考。'),
  'Le compteur augmente normalement entre les relevés.': Tr(
      'العداد يرتفع بشكل طبيعي بين القراءات.',
      'The odometer increases normally between records.',
      '各次记录之间里程正常增长。'),
  'Ce véhicule pourrait avoir un kilométrage falsifié !': Tr(
      'قد يكون عداد هذه السيارة مزورًا!',
      'This vehicle may have a tampered odometer!',
      '该车辆里程可能被篡改！'),
  'Dommage #{n}': Tr('ضرر رقم {n}', 'Damage #{n}', '损伤 #{n}'),
  "Nous n'avons trouvé aucune indication démontrant que le véhicule ait été volé.":
      Tr(
          'لم نجد أي مؤشر يدل على أن السيارة مسروقة.',
          'We found no indication that the vehicle has been stolen.',
          '我们没有发现该车辆被盗的任何迹象。'),
  'Bases de données policières consultées dans {n} pays :': Tr(
      'قواعد بيانات الشرطة التي تم فحصها في {n} دول:',
      'Police databases checked in {n} countries:',
      '已查询{n}个国家的警方数据库：'),
  'Rappel constructeur': Tr('استدعاء الصانع', 'Manufacturer recall', '厂家召回'),
  '{n} enregistrements trouvés':
      Tr('تم العثور على {n} سجلات', '{n} records found', '找到{n}条记录'),
  'Aucun événement trouvé.':
      Tr('لم يتم العثور على أي حدث.', 'No events found.', '未找到事件。'),
  'Relevé kilométrique': Tr('قراءة العداد', 'Mileage record', '里程记录'),
  'Recul du compteur': Tr('تراجع العداد', 'Odometer rollback', '里程回调'),
  'Dommage signalé': Tr('ضرر مُبلغ عنه', 'Reported damage', '已报告损伤'),
  'Résumé': Tr('ملخص', 'Summary', '摘要'),
  'Vérifie que les spécifications du véhicule correspondent à ce que t’a indiqué le vendeur.':
      Tr(
          'تأكد أن مواصفات السيارة تطابق ما أخبرك به البائع.',
          'Check that the vehicle specifications match what the seller told you.',
          '请核实车辆配置是否与卖家所述一致。'),
  'Marque': Tr('العلامة', 'Make', '品牌'),
  'Modèle': Tr('الطراز', 'Model', '车型'),
  'Année du modèle': Tr('سنة الطراز', 'Model year', '年款'),
  'Version': Tr('النسخة', 'Trim', '版本'),
  'Constructeur': Tr('الصانع', 'Manufacturer', '制造商'),
  "Pays d'assemblage": Tr('بلد التجميع', 'Assembly country', '组装国家'),
  'Performance et efficacité':
      Tr('الأداء والكفاءة', 'Performance and efficiency', '性能与效率'),
  'Type de carburant': Tr('نوع الوقود', 'Fuel type', '燃料类型'),
  'Type de transmission': Tr('نوع ناقل الحركة', 'Transmission', '变速箱'),
  'Type de conduite': Tr('نوع الدفع', 'Drive type', '驱动方式'),
  'Cylindrée': Tr('سعة المحرك', 'Displacement', '排量'),
  'Puissance': Tr('القوة', 'Power', '功率'),
  'Nombre de cylindres': Tr('عدد الأسطوانات', 'Cylinders', '气缸数'),
  'Code du moteur': Tr('رمز المحرك', 'Engine code', '发动机代码'),
  'Carrosserie et dimensions':
      Tr('الهيكل والأبعاد', 'Body and dimensions', '车身与尺寸'),
  'Type de carrosserie': Tr('نوع الهيكل', 'Body type', '车身类型'),
  'Type de véhicule': Tr('نوع السيارة', 'Vehicle type', '车辆类型'),
  'Nombre de portes': Tr('عدد الأبواب', 'Doors', '车门数'),
  'Sources de données': Tr('مصادر البيانات', 'Data sources', '数据来源'),
  "Les informations proviennent de diverses sources légales et ne sont pas fiables à 100 %. Elles t'aident à prendre une décision éclairée. En cas d'erreur, contacte le support CarAudit365.": Tr(
      'المعلومات مأخوذة من مصادر قانونية متعددة وليست موثوقة بنسبة 100٪. هدفها مساعدتك على اتخاذ قرار مدروس. في حال وجود خطأ، اتصل بدعم CarAudit365.',
      'The information comes from various legal sources and is not 100% reliable. It helps you make an informed decision. If you spot an error, contact CarAudit365 support.',
      '信息来自多个合法来源，并非100%准确，旨在帮助你做出明智的决定。如有错误，请联系CarAudit365客服。'),

  // Onglet Rapports
  "Tu n'as plus de rapports. Recharge ton compte en choisissant une de nos offres.": Tr(
      'لم يعد لديك تقارير. اشحن حسابك باختيار أحد عروضنا.',
      'You have no reports left. Top up your account by choosing one of our offers.',
      '你的报告额度已用完。请选择一个套餐充值。'),
  'Rapports générés': Tr('التقارير المُنشأة', 'Generated reports', '已生成的报告'),
  "Vous n'avez pas encore de rapports":
      Tr('ليس لديك تقارير بعد', "You don't have any reports yet", '你还没有报告'),
  'Commencez par obtenir votre premier rapport de véhicule : il apparaîtra ici une fois prêt.': Tr(
      'ابدأ بالحصول على أول تقرير لسيارة: سيظهر هنا عندما يصبح جاهزًا.',
      'Start by getting your first vehicle report: it will appear here once ready.',
      '先获取你的第一份车辆报告，生成后会显示在这里。'),
  'Obtenir le rapport': Tr('الحصول على التقرير', 'Get the report', '获取报告'),
  'Voir un rapport type':
      Tr('عرض تقرير نموذجي', 'View a sample report', '查看示例报告'),

  // Compte
  'Facturation': Tr('الفواتير', 'Billing', '账单'),
  "Historique d'utilisation": Tr('سجل الاستعمال', 'Usage history', '使用记录'),
  'Apparence': Tr('المظهر', 'Appearance', '外观'),
  'Système': Tr('النظام', 'System', '跟随系统'),
  'Clair': Tr('فاتح', 'Light', '浅色'),
  'Sombre': Tr('داكن', 'Dark', '深色'),
  'Langue': Tr('اللغة', 'Language', '语言'),
  'Langue du téléphone': Tr('لغة الهاتف', 'Phone language', '手机语言'),
  'Aide': Tr('المساعدة', 'Help', '帮助'),
  'Contacte-nous': Tr('اتصل بنا', 'Contact us', '联系我们'),
  'Juridique': Tr('قانوني', 'Legal', '法律信息'),
  "Conditions d'utilisation": Tr('شروط الاستخدام', 'Terms of use', '使用条款'),
  'Politique de confidentialité':
      Tr('سياسة الخصوصية', 'Privacy policy', '隐私政策'),
  'Déconnexion': Tr('تسجيل الخروج', 'Log out', '退出登录'),
  "Tu n'as pas encore de factures":
      Tr('ليس لديك فواتير بعد', "You don't have any invoices yet", '你还没有账单'),
  'Une fois ton premier achat effectué, les informations de ta facture apparaîtront ici.': Tr(
      'بعد أول عملية شراء، ستظهر معلومات فاتورتك هنا.',
      'Once you make your first purchase, your invoice details will appear here.',
      '完成首次购买后，账单信息将显示在这里。'),
  'Chaque rapport obtenu avec un crédit apparaîtra ici.': Tr(
      'كل تقرير تحصل عليه برصيد سيظهر هنا.',
      'Every report obtained with a credit will appear here.',
      '每份使用额度获取的报告都会显示在这里。'),

  // Contact
  'Votre email': Tr('بريدك الإلكتروني', 'Your email', '你的邮箱'),
  'Sujet': Tr('الموضوع', 'Subject', '主题'),
  "Je n'ai pas reçu le rapport":
      Tr('لم أستلم التقرير', "I didn't receive the report", '我没有收到报告'),
  "J'ai besoin d'une facture": Tr('أحتاج فاتورة', 'I need an invoice', '我需要发票'),
  'Coopération commerciale': Tr('تعاون تجاري', 'Business cooperation', '商务合作'),
  'Réclamation': Tr('شكوى', 'Complaint', '投诉'),
  'Autre': Tr('أخرى', 'Other', '其他'),
  'Numéro VIN de la voiture que vous avez vérifiée': Tr(
      'رقم VIN للسيارة التي فحصتها',
      'VIN of the car you checked',
      '你查询过的车辆VIN码'),
  'Votre message': Tr('رسالتك', 'Your message', '你的留言'),
  'Continuer': Tr('متابعة', 'Continue', '继续'),
  'Message prêt': Tr('الرسالة جاهزة', 'Message ready', '留言已准备好'),
  'Ton message a été copié. Colle-le dans un email à {mail}.': Tr(
      'تم نسخ رسالتك. الصقها في بريد إلكتروني إلى {mail}.',
      'Your message has been copied. Paste it into an email to {mail}.',
      '你的留言已复制，请粘贴到发送给 {mail} 的邮件中。'),

  // Plaque et scan
  'Scanner le code VIN': Tr('مسح رمز VIN بالكاميرا', 'Scan the VIN', '扫描VIN码'),
  'Aucun VIN détecté':
      Tr('لم يتم العثور على VIN', 'No VIN detected', '未检测到VIN码'),
  'Rapproche-toi du numéro, évite les reflets et garde le texte bien droit, puis réessaie.': Tr(
      'اقترب من الرقم، تجنب الانعكاسات وحافظ على النص مستقيمًا، ثم أعد المحاولة.',
      'Move closer to the number, avoid reflections and keep the text straight, then try again.',
      '请靠近号码，避免反光并保持文字水平，然后重试。'),
  'Quel numéro est le VIN ?':
      Tr('أي رقم هو VIN؟', 'Which number is the VIN?', '哪个号码是VIN码？'),
  "Pays d'immatriculation": Tr('بلد التسجيل', 'Registration country', '注册国家'),
  'Algérie': Tr('الجزائر', 'Algeria', '阿尔及利亚'),
  'France': Tr('فرنسا', 'France', '法国'),
  'Espagne': Tr('إسبانيا', 'Spain', '西班牙'),
  'Italie': Tr('إيطاليا', 'Italy', '意大利'),
  'Portugal': Tr('البرتغال', 'Portugal', '葡萄牙'),
  'Allemagne': Tr('ألمانيا', 'Germany', '德国'),
  'Tunisie': Tr('تونس', 'Tunisia', '突尼斯'),
  'Royaume-Uni': Tr('المملكة المتحدة', 'United Kingdom', '英国'),
  'Irlande': Tr('أيرلندا', 'Ireland', '爱尔兰'),
  'Pas de base publique pour les plaques algériennes': Tr(
      'لا توجد قاعدة بيانات عامة للوحات الجزائرية',
      'No public database for Algerian plates',
      '阿尔及利亚车牌没有公开数据库'),
  'Scanne ou saisis le numéro VIN (carte grise, case E) pour obtenir le rapport. La recherche par plaque fonctionne pour les véhicules immatriculés en France, Espagne, Italie, Portugal, Allemagne, Tunisie, Royaume-Uni et Irlande.': Tr(
      'امسح أو أدخل رقم VIN (البطاقة الرمادية، الخانة E) للحصول على التقرير. البحث باللوحة يعمل للسيارات المسجلة في فرنسا، إسبانيا، إيطاليا، البرتغال، ألمانيا، تونس، المملكة المتحدة وأيرلندا.',
      'Scan or enter the VIN (registration card, box E) to get the report. Plate search works for vehicles registered in France, Spain, Italy, Portugal, Germany, Tunisia, the United Kingdom and Ireland.',
      '请扫描或输入VIN码（行驶证E栏）以获取报告。车牌查询适用于在法国、西班牙、意大利、葡萄牙、德国、突尼斯、英国和爱尔兰注册的车辆。'),
  "Saisis l'immatriculation complète.": Tr(
      'أدخل رقم اللوحة كاملًا.', 'Enter the full plate number.', '请输入完整车牌号。'),
  'Recherche par immatriculation indisponible : identifiants RegCheck non configurés.':
      Tr(
          'البحث باللوحة غير متاح: بيانات RegCheck غير مُعدّة.',
          'Plate search unavailable: RegCheck credentials not configured.',
          '车牌查询不可用：未配置RegCheck账号。'),
  'Crédits RegCheck épuisés.':
      Tr('نفد رصيد RegCheck.', 'RegCheck credits used up.', 'RegCheck额度已用完。'),
  'Identifiants RegCheck refusés.': Tr('بيانات RegCheck مرفوضة.',
      'RegCheck credentials rejected.', 'RegCheck账号验证失败。'),
  'Véhicule trouvé': Tr('تم العثور على السيارة', 'Vehicle found', '已找到车辆'),
  'Ce pays ne fournit pas le VIN avec la plaque. Scanne ou saisis le VIN pour obtenir le rapport complet.': Tr(
      'هذا البلد لا يوفر رقم VIN مع اللوحة. امسح أو أدخل VIN للحصول على التقرير الكامل.',
      'This country does not provide the VIN with the plate. Scan or enter the VIN to get the full report.',
      '该国家的车牌查询不提供VIN码。请扫描或输入VIN码以获取完整报告。'),
  'Immatriculation introuvable.':
      Tr('اللوحة غير موجودة.', 'Plate not found.', '未找到该车牌。'),
  'Recherche impossible pour le moment. Réessaie plus tard.': Tr(
      'تعذر البحث حاليًا. أعد المحاولة لاحقًا.',
      'Search unavailable right now. Try again later.',
      '暂时无法查询，请稍后再试。'),
  // Sécurité : signalements, véhicule recherché, chute
  'Accident': Tr('حادث', 'Accident', '事故'),
  'Accès à la position refusé.':
      Tr('تم رفض الوصول إلى الموقع.', 'Location access denied.', '位置权限被拒绝。'),
  'Actualiser': Tr('تحديث', 'Refresh', '刷新'),
  'Alerter la Police / Gendarmerie':
      Tr('تنبيه الشرطة / الدرك', 'Alert Police / Gendarmerie', '报警（警察/宪兵）'),
  'Alerter les autorités':
      Tr('تنبيه السلطات', 'Alert the authorities', '通知有关部门'),
  'Appeler les secours':
      Tr('الاتصال بالنجدة', 'Call emergency services', '拨打急救电话'),
  'Aucune application disponible pour cette action.': Tr(
      'لا يوجد تطبيق متاح لهذا الإجراء.',
      'No app available for this action.',
      '没有可执行此操作的应用。'),
  'Autre incident': Tr('حادثة أخرى', 'Other incident', '其他事件'),
  'Ce véhicule figure dans une base de véhicules volés. Tu peux alerter la Police ou la Gendarmerie avec ta position actuelle.': Tr(
      'هذه المركبة مسجلة في قاعدة بيانات المركبات المسروقة. يمكنك تنبيه الشرطة أو الدرك مع موقعك الحالي.',
      'This vehicle appears in a stolen-vehicle database. You can alert the Police or Gendarmerie with your current location.',
      '该车辆出现在被盗车辆数据库中。你可以附上当前位置通知警察或宪兵。'),
  'Chute ou choc détecté':
      Tr('تم رصد سقوط أو صدمة', 'Fall or impact detected', '检测到跌落或撞击'),
  'Détection de chute': Tr('رصد السقوط', 'Fall detection', '跌落检测'),
  'Envoyer par SMS': Tr('إرسال عبر SMS', 'Send by SMS', '通过短信发送'),
  'Gendarmerie nationale': Tr('الدرك الوطني', 'National Gendarmerie', '国家宪兵'),
  'Immatriculation ou VIN (facultatif)': Tr(
      'رقم الترقيم أو VIN (اختياري)', 'Plate or VIN (optional)', '车牌或VIN码（可选）'),
  'J\'ai besoin d\'aide': Tr('أحتاج إلى مساعدة', 'I need help', '我需要帮助'),
  'Je vais bien': Tr('أنا بخير', 'I\'m fine', '我没事'),
  'La localisation du téléphone est désactivée.': Tr(
      'خدمة الموقع في الهاتف معطلة.',
      'The phone\'s location is turned off.',
      '手机定位已关闭。'),
  'Le signalement sera envoyé sans position.': Tr(
      'سيتم إرسال البلاغ بدون الموقع.',
      'The report will be sent without a location.',
      '报告将不含位置信息。'),
  'Ne t\'approche pas du véhicule et ne confronte personne. Préviens la Police ou la Gendarmerie avec la position ci-dessous.': Tr(
      'لا تقترب من المركبة ولا تواجه أحدًا. أبلغ الشرطة أو الدرك مع الموقع أدناه.',
      'Don\'t approach the vehicle or confront anyone. Alert the Police or Gendarmerie with the location below.',
      '不要靠近车辆，也不要与任何人对峙。请附上下方位置通知警察或宪兵。'),
  'Partager le signalement': Tr('مشاركة البلاغ', 'Share the report', '分享报告'),
  'Plus tard': Tr('لاحقًا', 'Later', '稍后'),
  'Police (DGSN) numéro vert':
      Tr('الشرطة (DGSN) الرقم الأخضر', 'Police (DGSN) hotline', '警察（DGSN）免费热线'),
  'Police secours': Tr('نجدة الشرطة', 'Police emergency', '警察急救'),
  'Position indisponible.':
      Tr('الموقع غير متوفر.', 'Location unavailable.', '位置不可用。'),
  'Protection civile': Tr('الحماية المدنية', 'Civil Protection', '民防'),
  'Précision ± {m} m · {t}':
      Tr('الدقة ± {m} م · {t}', 'Accuracy ± {m} m · {t}', '精度 ± {m} 米 · {t}'),
  'Que se passe-t-il ? (facultatif)':
      Tr('ماذا يحدث؟ (اختياري)', 'What\'s happening? (optional)', '发生了什么？（可选）'),
  'Recherche de ta position…':
      Tr('جارٍ تحديد موقعك…', 'Finding your location…', '正在获取你的位置…'),
  'Rien n\'est envoyé automatiquement : tu choisis le destinataire et tu confirmes l\'envoi. La Police et la Gendarmerie ne reçoivent pas encore les signalements directement depuis l\'application.': Tr(
      'لا يُرسل أي شيء تلقائيًا: أنت تختار المستلم وتؤكد الإرسال. الشرطة والدرك لا يستقبلان البلاغات مباشرة من التطبيق بعد.',
      'Nothing is sent automatically: you choose the recipient and confirm sending. The Police and Gendarmerie do not yet receive reports directly from the app.',
      '不会自动发送任何内容：由你选择收件人并确认发送。警察和宪兵目前还不能直接从应用接收报告。'),
  'Sans réponse, l\'écran d\'appel des secours s\'ouvrira.': Tr(
      'بدون رد، ستُفتح شاشة الاتصال بالنجدة.',
      'Without an answer, the emergency call screen will open.',
      '若无回应，将打开急救呼叫页面。'),
  'Si le téléphone détecte une chute ou un choc violent pendant que l\'application est ouverte, il te demande si tout va bien.': Tr(
      'إذا رصد الهاتف سقوطًا أو صدمة قوية أثناء فتح التطبيق، سيسألك إن كنت بخير.',
      'If the phone detects a fall or violent impact while the app is open, it asks if you are OK.',
      '应用打开时，如果手机检测到跌落或剧烈撞击，会询问你是否安好。'),
  'Si tu es blessé ou en danger, appelle les secours. Sinon, tu peux envoyer ta position à un proche.': Tr(
      'إذا كنت مصابًا أو في خطر، اتصل بالنجدة. وإلا يمكنك إرسال موقعك إلى أحد أقاربك.',
      'If you are injured or in danger, call emergency services. Otherwise, you can send your location to someone close.',
      '如果你受伤或处于危险中，请拨打急救电话。否则，你可以把位置发给亲友。'),
  'Signaler un incident': Tr('الإبلاغ عن حادثة', 'Report an incident', '报告事件'),
  'Signalé dans : {c}':
      Tr('مُبلّغ عنها في: {c}', 'Reported in: {c}', '报案国家：{c}'),
  'Sécurité': Tr('الأمان', 'Safety', '安全'),
  'Ta position': Tr('موقعك', 'Your location', '你的位置'),
  'Ton téléphone a détecté une chute ou un choc violent.': Tr(
      'رصد هاتفك سقوطًا أو صدمة قوية.',
      'Your phone detected a fall or a violent impact.',
      '你的手机检测到跌落或剧烈撞击。'),
  'Tout va bien ?': Tr('هل أنت بخير؟', 'Are you OK?', '你还好吗？'),
  'Type de signalement': Tr('نوع البلاغ', 'Report type', '报告类型'),
  'Véhicule signalé volé':
      Tr('مركبة مُبلّغ عنها كمسروقة', 'Vehicle reported stolen', '车辆已被报失窃'),
  // Pages juridiques
  "Conditions générales d'utilisation":
      Tr('الشروط العامة للاستخدام', 'General Terms of Use', '通用使用条款'),
  'Politique de cookies':
      Tr('سياسة ملفات تعريف الارتباط', 'Cookie Policy', 'Cookie政策'),
  'Cookies': Tr('ملفات تعريف الارتباط', 'Cookies', 'Cookies'),
  'Ce document juridique est disponible en français.': Tr(
      'هذه الوثيقة القانونية متوفرة باللغة الفرنسية.',
      'This legal document is available in French.',
      '本法律文件提供法语版本。'),
  // Connexion Google
  'Pas de connexion Internet. Réessaie.': Tr(
      'لا يوجد اتصال بالإنترنت. أعد المحاولة.',
      'No internet connection. Try again.',
      '没有网络连接，请重试。'),
  'La connexion Google n\'est pas encore activée sur cette version.': Tr(
      'تسجيل الدخول عبر Google غير مفعّل بعد في هذه النسخة.',
      'Google sign-in is not enabled yet in this version.',
      '此版本尚未启用Google登录。'),
  'Connexion Google impossible. Réessaie plus tard.': Tr(
      'تعذر تسجيل الدخول عبر Google. أعد المحاولة لاحقًا.',
      'Google sign-in failed. Try again later.',
      'Google登录失败，请稍后再试。'),
  'Bienvenue sur CarAudit365': Tr(
      'مرحبًا بك في CarAudit365', 'Welcome to CarAudit365', '欢迎使用CarAudit365'),
  'Vérifie l\'historique d\'une voiture avant de l\'acheter : kilométrage, dommages, vol et plus.': Tr(
      'افحص تاريخ السيارة قبل شرائها: عدد الكيلومترات، الأضرار، السرقة والمزيد.',
      'Check a car\'s history before you buy it: mileage, damage, theft and more.',
      '购车前查询车辆历史：里程、损伤、盗抢等。'),
  'Continuer avec Google':
      Tr('المتابعة باستخدام Google', 'Continue with Google', '使用Google继续'),
  'Continuer sans compte':
      Tr('المتابعة بدون حساب', 'Continue without an account', '不登录继续'),
  'En continuant, tu acceptes les ': Tr('بالمتابعة، أنت توافق على ',
      'By continuing, you accept the ', '继续即表示你同意'),
  ' et la ': Tr(' و', ' and the ', '和'),
  'Commencer': Tr('ابدأ', 'Start', '开始'),
  'Quitter le mode sans compte':
      Tr('الخروج من وضع بدون حساب', 'Leave guest mode', '退出访客模式'),
  'Mode sans compte': Tr('وضع بدون حساب', 'Guest mode', '访客模式'),
  'Connecte-toi avec Google pour retrouver tes rapports sur un autre téléphone.':
      Tr(
          'سجّل الدخول عبر Google لاسترجاع تقاريرك على هاتف آخر.',
          'Sign in with Google to find your reports on another phone.',
          '使用Google登录，可在其他手机上找回你的报告。'),
  'Se connecter': Tr('تسجيل الدخول', 'Sign in', '登录'),
  'Connecté avec Google':
      Tr('متصل عبر Google', 'Signed in with Google', '已通过Google登录'),
  'Connexion requise': Tr('تسجيل الدخول مطلوب', 'Sign-in required', '需要登录'),
  'Connecte-toi avec Google pour acheter des rapports : tes crédits seront gardés sur ton compte, même si tu changes de téléphone.': Tr(
      'سجّل الدخول عبر Google لشراء التقارير: سيتم حفظ رصيدك في حسابك حتى لو غيّرت هاتفك.',
      'Sign in with Google to buy reports: your credits stay on your account, even if you change phones.',
      '使用Google登录后购买报告：即使更换手机，额度也会保留在你的账户中。'),
  'Envoyer sur WhatsApp':
      Tr('إرسال عبر واتساب', 'Send on WhatsApp', '通过WhatsApp发送'),
  'Impossible d\'ouvrir la caméra.':
      Tr('تعذر فتح الكاميرا.', 'Could not open the camera.', '无法打开相机。'),
  'Photos / vidéos de la scène':
      Tr('صور / فيديوهات المكان', 'Photos / videos of the scene', '现场照片/视频'),
  'Les photos et vidéos sont jointes à WhatsApp et au partage (pas au SMS).':
      Tr(
          'تُرفق الصور والفيديوهات مع واتساب والمشاركة (وليس مع SMS).',
          'Photos and videos are attached to WhatsApp and sharing (not SMS).',
          '照片和视频会附在WhatsApp和分享中（短信不含）。'),
  'Photo': Tr('صورة', 'Photo', '照片'),
  'Vidéo': Tr('فيديو', 'Video', '视频'),
  // Carnet d'entretien & assurance
  "Carnet": Tr("الدفتر", "Logbook", "保养"),
  "Carnet d'entretien": Tr("دفتر الصيانة", "Maintenance logbook", "保养记录"),
  "Entretien": Tr("الصيانة", "Maintenance", "保养"),
  "Assurance": Tr("التأمين", "Insurance", "保险"),
  "Assurance auto": Tr("تأمين السيارات", "Car insurance", "车险"),
  "Vidange": Tr("تغيير الزيت", "Oil change", "更换机油"),
  "Freins": Tr("الفرامل", "Brakes", "刹车"),
  "Pneus": Tr("الإطارات", "Tyres", "轮胎"),
  "Distribution": Tr("حزام التوزيع", "Timing belt", "正时皮带"),
  "Batterie": Tr("البطارية", "Battery", "电瓶"),
  "Révision": Tr("المراجعة الدورية", "Service", "定期保养"),
  "Contrôle technique": Tr("المراقبة التقنية", "Roadworthiness test", "车辆年检"),
  "Carrosserie": Tr("هيكل السيارة", "Bodywork", "车身"),
  "Réparation": Tr("إصلاح", "Repair", "维修"),
  "Sinistre / accident": Tr("حادث / ضرر", "Claim / accident", "理赔 / 事故"),
  "Vol déclaré": Tr("سرقة مصرح بها", "Reported theft", "已报盗抢"),
  "Vérifié": Tr("تم التحقق", "Verified", "已核实"),
  "En vérification": Tr("قيد التحقق", "Under review", "审核中"),
  "Refusé": Tr("مرفوض", "Rejected", "已拒绝"),
  "Justificatif joint (privé)":
      Tr("مرفق إثبات (خاص)", "Proof attached (private)", "已附凭证（私密）"),
  "Supprimer": Tr("حذف", "Delete", "删除"),
  "Prendre une photo": Tr("التقاط صورة", "Take a photo", "拍照"),
  "Choisir dans la galerie":
      Tr("اختيار من المعرض", "Choose from gallery", "从相册选择"),
  "Merci ! Ton entretien sera visible après vérification.": Tr(
      "شكرًا! ستظهر صيانتك بعد التحقق.",
      "Thank you! Your entry will be visible after review.",
      "谢谢！审核通过后即可显示。"),
  "Ajouter un entretien": Tr("إضافة صيانة", "Add an entry", "添加保养记录"),
  "Type d'intervention": Tr("نوع التدخل", "Type of work", "作业类型"),
  "Date": Tr("التاريخ", "Date", "日期"),
  "Garage (facultatif)": Tr("الورشة (اختياري)", "Garage (optional)", "修理厂（可选）"),
  "Coût (facultatif)": Tr("التكلفة (اختياري)", "Cost (optional)", "费用（可选）"),
  "Pièces changées, remarques (facultatif)": Tr(
      "القطع المستبدلة، ملاحظات (اختياري)",
      "Parts replaced, notes (optional)",
      "更换的零件、备注（可选）"),
  "Ajouter un justificatif (facture, constat, PV)": Tr(
      "إضافة إثبات (فاتورة، معاينة، محضر)",
      "Add proof (invoice, accident report, police report)",
      "添加凭证（发票、事故认定书、笔录）"),
  "Justificatif ajouté": Tr("تمت إضافة الإثبات", "Proof added", "凭证已添加"),
  "Facultatif. Elle sert uniquement à la vérification et ne sera jamais publiée.":
      Tr(
          "اختياري. يُستعمل للتحقق فقط ولن يُنشر أبدًا.",
          "Optional. Used only for review and never published.",
          "可选。仅用于审核，绝不公开。"),
  "Je certifie que ces informations sont exactes et qu'elles ne contiennent aucune donnée personnelle (nom, téléphone, adresse).": Tr(
      "أشهد أن هذه المعلومات صحيحة ولا تحتوي على أي بيانات شخصية (الاسم، الهاتف، العنوان).",
      "I certify this information is accurate and contains no personal data (name, phone, address).",
      "我确认以上信息真实，且不含任何个人数据（姓名、电话、地址）。"),
  "Enregistrer": Tr("حفظ", "Save", "保存"),
  "Chaque entretien est vérifié par CarAudit365 avant d'apparaître dans les rapports du véhicule.": Tr(
      "تتحقق CarAudit365 من كل صيانة قبل ظهورها في تقارير السيارة.",
      "Each entry is reviewed by CarAudit365 before it appears in the vehicle's reports.",
      "每条记录经CarAudit365审核后才会出现在车辆报告中。"),
  "Photo trop lourde, reprends-la de plus loin.": Tr(
      "الصورة كبيرة جدًا، أعد التقاطها من مسافة أبعد.",
      "Photo too large, take it again from further away.",
      "照片太大，请离远一点重拍。"),
  "Coche la case de confirmation.": Tr("ضع علامة في خانة التأكيد.",
      "Please tick the confirmation box.", "请勾选确认框。"),
  "Enregistrement impossible. Vérifie ta connexion.": Tr(
      "تعذر الحفظ. تحقق من اتصالك.",
      "Could not save. Check your connection.",
      "保存失败，请检查网络。"),
  "Carnet indisponible pour le moment.": Tr(
      "الدفتر غير متاح حاليًا.", "Logbook unavailable for now.", "保养记录暂不可用。"),
  "Vérifie ta connexion puis tire vers le bas pour réessayer.": Tr(
      "تحقق من اتصالك ثم اسحب للأسفل لإعادة المحاولة.",
      "Check your connection, then pull down to retry.",
      "请检查网络，然后下拉重试。"),
  "Ton carnet d'entretien numérique":
      Tr("دفتر صيانتك الرقمي", "Your digital maintenance logbook", "你的电子保养记录"),
  "Note chaque vidange, révision ou réparation de ta voiture. Un historique d'entretien vérifié rassure l'acheteur et augmente la valeur de revente.": Tr(
      "سجّل كل تغيير زيت أو مراجعة أو إصلاح لسيارتك. سجل صيانة موثّق يطمئن المشتري ويرفع قيمة إعادة البيع.",
      "Log every oil change, service or repair. A verified maintenance history reassures buyers and raises resale value.",
      "记录每次换油、保养或维修。经核实的保养记录让买家放心，并提升转售价值。"),
  "Aucun entretien enregistré pour le moment.":
      Tr("لا توجد صيانة مسجلة حاليًا.", "No entries yet.", "暂无保养记录。"),
  "Ajoute ta première intervention : vidange, freins, pneus, révision…": Tr(
      "أضف أول تدخل: تغيير الزيت، الفرامل، الإطارات، المراجعة…",
      "Add your first entry: oil change, brakes, tyres, service…",
      "添加第一条记录：换油、刹车、轮胎、保养…"),
  "Ajouter": Tr("إضافة", "Add", "添加"),
  "{n} intervention(s) · dernier relevé {km}": Tr("{n} تدخل · آخر قراءة {km}",
      "{n} entries · last reading {km}", "{n} 条记录 · 最近里程 {km}"),
  "Aucun entretien vérifié dans le carnet CarAudit365.": Tr(
      "لا توجد صيانة موثّقة في دفتر CarAudit365.",
      "No verified entries in the CarAudit365 logbook.",
      "CarAudit365保养记录中暂无已核实记录。"),
  "Le propriétaire peut ajouter l'historique d'entretien depuis l'onglet Carnet.":
      Tr(
          "يمكن للمالك إضافة سجل الصيانة من تبويب الدفتر.",
          "The owner can add the maintenance history from the Logbook tab.",
          "车主可在“保养”标签中添加保养记录。"),
  "{n} intervention(s) vérifiée(s)":
      Tr("{n} تدخل موثّق", "{n} verified entries", "{n} 条已核实记录"),
  "Kilométrage incohérent dans le carnet : à vérifier.": Tr(
      "عدد كيلومترات غير متناسق في الدفتر: يجب التحقق.",
      "Inconsistent mileage in the logbook: check it.",
      "保养记录中里程不一致，请核实。"),
  "{n} de tes entretiens sont en cours de vérification.": Tr(
      "{n} من صياناتك قيد التحقق.",
      "{n} of your entries are under review.",
      "你有 {n} 条记录正在审核。"),
  "Société Nationale d'Assurance":
      Tr("الشركة الوطنية للتأمين", "National Insurance Company", "国家保险公司"),
  "Compagnie Algérienne des Assurances": Tr(
      "الشركة الجزائرية للتأمينات", "Algerian Insurance Company", "阿尔及利亚保险公司"),
  "Compagnie Algérienne d'Assurances et de Réassurances": Tr(
      "الشركة الجزائرية للتأمين وإعادة التأمين",
      "Algerian Insurance and Reinsurance Company",
      "阿尔及利亚保险与再保险公司"),
  "Compagnie Internationale d'Assurance et de Réassurance": Tr(
      "الشركة الدولية للتأمين وإعادة التأمين",
      "International Insurance and Reinsurance Company",
      "国际保险与再保险公司"),
  "Devis et paiement sur le site officiel": Tr(
      "التسعير والدفع على الموقع الرسمي",
      "Quote and payment on the official site",
      "在官网报价并付款"),
  "Choisis ta compagnie : le bouton ouvre sa page officielle. Le paiement direct dans CarAudit365 arrivera avec nos partenariats assureurs.": Tr(
      "اختر شركتك: الزر يفتح صفحتها الرسمية. الدفع المباشر داخل CarAudit365 سيأتي مع شراكاتنا مع شركات التأمين.",
      "Choose your insurer: the button opens its official page. Direct payment in CarAudit365 will come with our insurer partnerships.",
      "选择你的保险公司：按钮将打开其官方页面。CarAudit365内直接支付将随保险合作上线。"),
  "Site officiel": Tr("الموقع الرسمي", "Official site", "官网"),
  "CarAudit365 n'est pas intermédiaire d'assurance : le contrat et le paiement se font directement avec la compagnie.": Tr(
      "CarAudit365 ليست وسيط تأمين: العقد والدفع يتمان مباشرة مع الشركة.",
      "CarAudit365 is not an insurance intermediary: the contract and payment are made directly with the insurer.",
      "CarAudit365并非保险中介：合同与付款直接与保险公司进行。"),
  "Devis et paiement": Tr("التسعير والدفع", "Quote and pay", "报价并付款"),
  "Demander un devis": Tr("طلب تسعيرة", "Get a quote", "获取报价"),
  "Voir l'offre auto": Tr("عرض تأمين السيارات", "See car offer", "查看车险方案"),
  "Devis et paiement en ligne":
      Tr("تسعير ودفع عبر الإنترنت", "Online quote and payment", "在线报价及付款"),
  "Devis en ligne, paiement en agence": Tr("تسعير عبر الإنترنت، دفع في الوكالة",
      "Online quote, pay at branch", "在线报价，网点付款"),
  "Souscription en agence":
      Tr("الاكتتاب في الوكالة", "Sign up at a branch", "网点投保"),
  // Démarrage
  "Son au démarrage": Tr("صوت عند التشغيل", "Startup sound", "启动音效"),
  "Joue la signature sonore CarAudit365 à l'ouverture (jamais en mode silencieux).": Tr(
      "يشغّل الشعار الصوتي لـ CarAudit365 عند الفتح (أبدًا في الوضع الصامت).",
      "Plays the CarAudit365 sound signature at launch (never in silent mode).",
      "启动时播放CarAudit365声音标识（静音模式下不播放）。"),
  "Vérifie avant d'acheter":
      Tr("تحقّق قبل الشراء", "Check before you buy", "买车之前先查询"),
  "Accidents": Tr("الحوادث", "Accidents", "事故"),
  // Carnet phase 1
  "Vidéo trop lourde (60 Mo maximum) : filme moins longtemps.": Tr(
      "الفيديو كبير جدًا (60 ميغا كحد أقصى): صوّر مدة أقصر.",
      "Video too large (60 MB max): film for less time.",
      "视频过大（最大60 MB）：请缩短拍摄时间。"),
  "Photo trop lourde (10 Mo maximum).": Tr(
      "الصورة كبيرة جدًا (10 ميغا كحد أقصى).",
      "Photo too large (10 MB max).",
      "照片过大（最大10 MB）。"),
  "Démarrage à froid": Tr("التشغيل على البارد", "Cold start", "冷启动"),
  "Extérieur": Tr("الخارج", "Exterior", "外观"),
  "Prise en direct": Tr("التقاط مباشر", "Live capture", "现场拍摄"),
  "Filmer une vidéo (60 s max)": Tr("تصوير فيديو (60 ثانية كحد أقصى)",
      "Record a video (60 s max)", "录制视频（最长60秒）"),
  "Importer une photo": Tr("استيراد صورة", "Import a photo", "导入照片"),
  "Marquée « Importé »":
      Tr("موسومة « مستوردة »", "Marked “Imported”", "标记为“导入”"),
  "Importer une vidéo": Tr("استيراد فيديو", "Import a video", "导入视频"),
  "Envoi des médias {i}/{n}…": Tr(
      "إرسال الوسائط {i}/{n}…", "Uploading media {i}/{n}…", "正在上传媒体 {i}/{n}…"),
  "Enregistrement…": Tr("جارٍ الحفظ…", "Saving…", "正在保存…"),
  "Le stockage des photos n'est pas encore activé sur le serveur.": Tr(
      "تخزين الصور غير مفعّل بعد على الخادم.",
      "Photo storage is not enabled on the server yet.",
      "服务器尚未启用照片存储。"),
  "Fichier trop lourd.": Tr("الملف كبير جدًا.", "File too large.", "文件过大。"),
  "Fichier altéré pendant l’envoi : réessaie.": Tr(
      "تغيّر الملف أثناء الإرسال: أعد المحاولة.",
      "File altered during upload: try again.",
      "文件在上传过程中被更改，请重试。"),
  "Envoi des médias impossible. Vérifie ta connexion.": Tr(
      "تعذر إرسال الوسائط. تحقق من اتصالك.",
      "Could not upload media. Check your connection.",
      "媒体上传失败，请检查网络。"),
  "Intervention": Tr("التدخل", "Work", "作业"),
  "Description des travaux": Tr("وصف الأشغال", "Description of work", "作业说明"),
  "Garage ou mécanicien":
      Tr("الورشة أو الميكانيكي", "Garage or mechanic", "修理厂或技师"),
  "Durée": Tr("المدة", "Duration", "时长"),
  "Pièces remplacées": Tr("القطع المستبدلة", "Replaced parts", "更换的零件"),
  "Ajouter une pièce": Tr("إضافة قطعة", "Add a part", "添加零件"),
  "Coûts et garantie": Tr("التكاليف والضمان", "Costs and warranty", "费用与保修"),
  "Main-d'œuvre": Tr("اليد العاملة", "Labour", "工时费"),
  "Garantie travaux": Tr("ضمان الأشغال", "Work warranty", "作业保修"),
  "mois": Tr("شهر", "months", "个月"),
  "Total : {t}": Tr("المجموع: {t}", "Total: {t}", "合计：{t}"),
  "Prochaine échéance": Tr("الموعد القادم", "Next due", "下次到期"),
  "À": Tr("عند", "At", "于"),
  "ou le": Tr("أو في", "or on", "或在"),
  "Photos et vidéos": Tr("الصور والفيديوهات", "Photos and videos", "照片和视频"),
  "Ajoute des preuves avant, pendant et après les travaux. Elles restent privées et servent uniquement à la vérification.": Tr(
      "أضف إثباتات قبل الأشغال وأثناءها وبعدها. تبقى خاصة وتُستعمل للتحقق فقط.",
      "Add proof before, during and after the work. It stays private and is used only for review.",
      "请添加作业前、中、后的证据。证据保持私密，仅用于审核。"),
  "Ajouter la position GPS":
      Tr("إضافة موقع GPS", "Add GPS position", "添加GPS位置"),
  "Seulement pour les prises en direct, si tu l’autorises.": Tr(
      "فقط للالتقاط المباشر، إذا سمحت بذلك.",
      "Only for live captures, if you allow it.",
      "仅限现场拍摄，且需你授权。"),
  "Ajouter photo ou vidéo ({phase})": Tr("إضافة صورة أو فيديو ({phase})",
      "Add photo or video ({phase})", "添加照片或视频（{phase}）"),
  "{p} photo(s), {v} vidéo(s) au total": Tr("{p} صورة، {v} فيديو في المجموع",
      "{p} photo(s), {v} video(s) in total", "共 {p} 张照片，{v} 个视频"),
  "Pièce remplacée": Tr("القطعة المستبدلة", "Replaced part", "更换的零件"),
  "Pièce (ex. filtre à huile)":
      Tr("القطعة (مثلاً فلتر الزيت)", "Part (e.g. oil filter)", "零件（如机油滤清器）"),
  "Référence (OEM)": Tr("المرجع (OEM)", "Reference (OEM)", "零件号（OEM）"),
  "Quantité": Tr("الكمية", "Quantity", "数量"),
  "Prix unitaire": Tr("سعر الوحدة", "Unit price", "单价"),
  "Garantie": Tr("الضمان", "Warranty", "保修"),
  "À remplacer à": Tr("يُستبدل عند", "Replace at", "更换里程"),
  "Valider": Tr("تأكيد", "Confirm", "确认"),
  "{n} pièce(s)": Tr("{n} قطعة", "{n} part(s)", "{n} 个零件"),
  "Direct": Tr("مباشر", "Live", "现场"),
  "Importé": Tr("مستورد", "Imported", "导入"),
  "Média indisponible pour le moment.":
      Tr("الوسائط غير متاحة حاليًا.", "Media unavailable for now.", "媒体暂不可用。"),
  "Lire la vidéo": Tr("تشغيل الفيديو", "Play video", "播放视频"),
  "Pris en direct dans l'application":
      Tr("التُقط مباشرة في التطبيق", "Captured live in the app", "在应用内现场拍摄"),
  "Fichier importé : la date est celle du fichier, pas une prise en direct": Tr(
      "ملف مستورد: التاريخ هو تاريخ الملف وليس التقاطًا مباشرًا",
      "Imported file: the date is the file's date, not a live capture",
      "导入文件：日期为文件日期，并非现场拍摄"),
  "Phase": Tr("المرحلة", "Stage", "阶段"),
  "Date et heure": Tr("التاريخ والساعة", "Date and time", "日期和时间"),
  "Position GPS": Tr("موقع GPS", "GPS position", "GPS位置"),
  "Commentaire": Tr("تعليق", "Comment", "备注"),
  "Taille": Tr("الحجم", "Size", "大小"),
  "Empreinte SHA-256": Tr("البصمة SHA-256", "SHA-256 fingerprint", "SHA-256指纹"),
  "L'empreinte numérique change si le fichier est modifié : elle prouve que la photo ou la vidéo est l'originale.": Tr(
      "تتغير البصمة الرقمية إذا عُدّل الملف: فهي تثبت أن الصورة أو الفيديو أصلي.",
      "The digital fingerprint changes if the file is modified: it proves the photo or video is the original.",
      "文件一旦被修改，数字指纹就会改变，从而证明照片或视频为原件。"),
  "Essence": Tr("بنزين", "Petrol", "汽油"),
  "Diesel": Tr("ديزل", "Diesel", "柴油"),
  "Hybride": Tr("هجين", "Hybrid", "混动"),
  "Électrique": Tr("كهربائي", "Electric", "纯电"),
  "Manuelle": Tr("يدوية", "Manual", "手动"),
  "Automatique": Tr("أوتوماتيكية", "Automatic", "自动"),
  "Face avant": Tr("الواجهة الأمامية", "Front", "正面"),
  "Arrière": Tr("الخلف", "Rear", "后部"),
  "Profil": Tr("الملف الشخصي", "Profile", "个人资料"),
  "Décodage du VIN impossible pour le moment.": Tr("تعذر فك رمز VIN حاليًا.",
      "Could not decode the VIN for now.", "暂时无法解析VIN码。"),
  "Fiche du véhicule": Tr("بطاقة السيارة", "Vehicle card", "车辆档案"),
  "Remplir depuis le VIN": Tr("ملء من رقم VIN", "Fill from VIN", "根据VIN填写"),
  "Année": Tr("السنة", "Year", "年份"),
  "Date de mise en circulation":
      Tr("تاريخ أول سير", "First registration date", "首次上牌日期"),
  "Immatriculation": Tr("رقم الترقيم", "Registration plate", "车牌号"),
  "Privée : jamais partagée ni publiée.": Tr("خاصة: لا تُشارك ولا تُنشر أبدًا.",
      "Private: never shared or published.", "私密：绝不共享或公开。"),
  "Plaque incomplète : 3 à 6 chiffres, puis 3, puis 2.": Tr(
      "لوحة غير مكتملة: من 3 إلى 6 أرقام، ثم 3، ثم 2.",
      "Incomplete plate: 3 to 6 digits, then 3, then 2.",
      "车牌不完整：先3至6位，再3位，再2位数字。"),
  "Numéro VIN invalide : exactement 17 caractères (lettres et chiffres, sans I, O ni Q).":
      Tr(
          "رقم VIN غير صالح: 17 حرفًا بالضبط (حروف وأرقام، دون I وO وQ).",
          "Invalid VIN: exactly 17 characters (letters and digits, no I, O or Q).",
          "VIN无效：必须正好17位（字母和数字，不含I、O、Q）。"),
  "Motorisation": Tr("المحرك", "Engine type", "动力类型"),
  "Boîte de vitesses": Tr("علبة السرعات", "Gearbox", "变速箱"),
  "Couleur": Tr("اللون", "Colour", "颜色"),
  "Kilométrage actuel": Tr("عدد الكيلومترات الحالي", "Current mileage", "当前里程"),
  "Nombre de propriétaires": Tr("عدد المالكين", "Number of owners", "车主数量"),
  "Photos du véhicule": Tr("صور السيارة", "Vehicle photos", "车辆照片"),
  "Ajouter un véhicule": Tr("إضافة سيارة", "Add a vehicle", "添加车辆"),
  "Aucun véhicule dans ton carnet.": Tr("لا توجد سيارة في دفترك.",
      "No vehicle in your logbook.", "你的保养记录中还没有车辆。"),
  "Ajoute ta voiture puis enregistre chaque intervention avec ses preuves.": Tr(
      "أضف سيارتك ثم سجّل كل تدخل مع إثباتاته.",
      "Add your car, then record each job with its proof.",
      "添加你的车辆，然后记录每次作业及其证据。"),
  "Tableau de bord": Tr("لوحة القيادة", "Dashboard", "概览"),
  "Pièces": Tr("القطع", "Parts", "零件"),
  "Dépenses": Tr("المصاريف", "Expenses", "费用"),
  "Carnet actif": Tr("الدفتر مفعّل", "Logbook active", "记录已启用"),
  "Entretiens enregistrés": Tr("صيانات مسجلة", "Services recorded", "已记录保养"),
  "Interventions mécaniques": Tr("تدخلات ميكانيكية", "Mechanical jobs", "机械维修"),
  "Photos enregistrées": Tr("صور مسجلة", "Photos recorded", "已存照片"),
  "Vidéos enregistrées": Tr("فيديوهات مسجلة", "Videos recorded", "已存视频"),
  "Prochain entretien": Tr("الصيانة القادمة", "Next service", "下次保养"),
  "Indique la prochaine échéance (km ou date) dans tes interventions pour être prévenu.":
      Tr(
          "حدّد الموعد القادم (كم أو تاريخ) في تدخلاتك ليتم تنبيهك.",
          "Set the next due mileage or date in your jobs to be reminded.",
          "在作业中填写下次到期里程或日期，以便提醒。"),
  "Dernières interventions": Tr("آخر التدخلات", "Latest jobs", "最近作业"),
  "Dépenses totales": Tr("مجموع المصاريف", "Total expenses", "总费用"),
  "Aucune pièce enregistrée. Ajoute les pièces dans tes interventions.": Tr(
      "لا توجد قطع مسجلة. أضف القطع في تدخلاتك.",
      "No parts recorded. Add parts in your jobs.",
      "尚无零件记录，请在作业中添加零件。"),
  "Garantie {n} mois": Tr("ضمان {n} شهر", "{n}-month warranty", "保修 {n} 个月"),
  "Prochain": Tr("القادم", "Next", "下次"),
  "Atelier": Tr("الورشة", "Workshop", "维修"),
  "Autres": Tr("أخرى", "Other", "其他"),
  "Coût d'entretien : {c} DA/km": Tr("تكلفة الصيانة: {c} دج/كم",
      "Maintenance cost: {c} DA/km", "保养成本：{c} 第纳尔/公里"),
  "Par année": Tr("حسب السنة", "By year", "按年份"),
  "Autres dépenses": Tr("مصاريف أخرى", "Other expenses", "其他费用"),
  "Carburant, assurance, péage, lavage…": Tr("وقود، تأمين، طريق سيار، غسيل…",
      "Fuel, insurance, tolls, washing…", "燃油、保险、过路费、洗车…"),
  "Nouvelle dépense": Tr("مصروف جديد", "New expense", "新增费用"),
  "Montant": Tr("المبلغ", "Amount", "金额"),
  "Note (facultatif)": Tr("ملاحظة (اختياري)", "Note (optional)", "备注（可选）"),
  "{n} mois": Tr("{n} شهر", "{n} months", "{n} 个月"),
  "Preuves : {p} photo(s), {v} vidéo(s).": Tr("الإثباتات: {p} صورة، {v} فيديو.",
      "Proof: {p} photo(s), {v} video(s).", "证据：{p} 张照片，{v} 个视频。"),
  "Filtration": Tr("الفلاتر", "Filters", "滤清器"),
  "Moteur": Tr("المحرك", "Engine", "发动机"),
  "Refroidissement": Tr("التبريد", "Cooling", "冷却系统"),
  "Transmission": Tr("ناقل الحركة", "Transmission", "传动系统"),
  "Suspension": Tr("التعليق", "Suspension", "悬挂"),
  "Climatisation": Tr("التكييف", "Air conditioning", "空调"),
  "Électricité": Tr("الكهرباء", "Electrical", "电气"),
  "Diagnostic": Tr("التشخيص", "Diagnostics", "诊断"),
  "Déclaré par le propriétaire":
      Tr("مصرّح به من المالك", "Declared by the owner", "车主申报"),
  "Vérifié par un professionnel":
      Tr("موثّق من مهني", "Verified by a professional", "专业人员核实"),
  "Avant": Tr("قبل", "Before", "作业前"),
  "Pendant": Tr("أثناء", "During", "作业中"),
  "Après": Tr("بعد", "After", "作业后"),
  "Vidéos de contrôle": Tr("فيديوهات المراقبة", "Check videos", "检查视频"),
  "Habitacle": Tr("المقصورة", "Interior", "车内"),
  "Compteur": Tr("العدّاد", "Odometer", "里程表"),
  "Pneumatiques": Tr("الإطارات", "Tyres", "轮胎"),
  "Freinage": Tr("الفرامل", "Braking", "制动"),
  "Dessous du véhicule": Tr("أسفل السيارة", "Underbody", "底盘"),
  "Documents": Tr("الوثائق", "Documents", "文件"),
  "Ralenti": Tr("الدوران الخامل", "Idle", "怠速"),
  "Bruit anormal": Tr("صوت غير عادي", "Abnormal noise", "异响"),
  "Fuite": Tr("تسرب", "Leak", "泄漏"),
  "Équipements": Tr("التجهيزات", "Equipment", "设备"),
  "Essai routier": Tr("تجربة على الطريق", "Road test", "路试"),
  "Kilométrage invalide.":
      Tr("عدد كيلومترات غير صالح.", "Invalid mileage.", "里程无效。"),
  "Date invalide.": Tr("تاريخ غير صالح.", "Invalid date.", "日期无效。"),
  "Texte trop long.": Tr("النص طويل جدًا.", "Text too long.", "文字过长。"),
  "Trop d'éléments.": Tr("عناصر كثيرة جدًا.", "Too many items.", "项目过多。"),
  "Carburant": Tr("الوقود", "Fuel", "燃油"),
  "Péage / stationnement": Tr("طريق سيار / توقف", "Tolls / parking", "过路费/停车"),
  "Lavage": Tr("الغسيل", "Washing", "洗车"),
  "Vignette / taxes": Tr("القسيمة / الضرائب", "Road tax", "车船税"),
  // Rapport PDF
  "Rapport CarAudit365 le {date}": Tr("تقرير CarAudit365 بتاريخ {date}",
      "CarAudit365 report of {date}", "CarAudit365 报告，日期 {date}"),
  "page {n}/{total}":
      Tr("صفحة {n}/{total}", "page {n}/{total}", "第 {n}/{total} 页"),
  "Aucune donnée trouvée.":
      Tr("لم يتم العثور على أي بيانات.", "No data found.", "未找到数据。"),
  "Informations Générales": Tr("معلومات عامة", "General information", "基本信息"),
  "Année de production": Tr("سنة الإنتاج", "Production year", "生产年份"),
  "Information sur le Moteur":
      Tr("معلومات المحرك", "Engine information", "发动机信息"),
  "Capacité du moteur": Tr("سعة المحرك", "Engine capacity", "发动机排量"),
  "{n} Chevaux": Tr("{n} حصان", "{n} hp", "{n} 马力"),
  "Informations Légales":
      Tr("المعلومات القانونية", "Legal information", "法律信息"),
  "Vol : non vérifié":
      Tr("السرقة: لم يتم التحقق", "Theft: not checked", "被盗：未核查"),
  "Aucune source disponible":
      Tr("لا يوجد مصدر متاح", "No source available", "无可用来源"),
  "Véhicule déclaré volé":
      Tr("مركبة مُبلّغ عن سرقتها", "Vehicle reported stolen", "车辆已报失窃"),
  "Véhicule non déclaré volé":
      Tr("مركبة غير مُبلّغ عن سرقتها", "Vehicle not reported stolen", "车辆未报失窃"),
  "Registres consultés":
      Tr("تم الاطلاع على السجلات", "Registers checked", "已查询登记库"),
  "{n} pays consultés":
      Tr("{n} دولة تم الاطلاع عليها", "{n} countries checked", "已查询 {n} 个国家"),
  "Aucun rappel constructeur":
      Tr("لا يوجد استدعاء من المصنع", "No manufacturer recall", "无厂家召回"),
  "{n} rappel(s) constructeur":
      Tr("{n} استدعاء من المصنع", "{n} manufacturer recall(s)", "{n} 项厂家召回"),
  "Campagnes de sécurité": Tr("حملات السلامة", "Safety campaigns", "安全召回活动"),
  "Kilométrage : aucun relevé":
      Tr("المسافة المقطوعة: لا توجد قراءة", "Mileage: no record", "里程：无记录"),
  "Kilométrage cohérent":
      Tr("مسافة مقطوعة متناسقة", "Consistent mileage", "里程一致"),
  "Kilométrage suspect":
      Tr("مسافة مقطوعة مشبوهة", "Suspicious mileage", "里程可疑"),
  "{n} relevés": Tr("{n} قراءة", "{n} records", "{n} 条记录"),
  "Aucun sinistre trouvé":
      Tr("لم يتم العثور على أي حادث", "No accident found", "未发现事故"),
  "{n} sinistre(s) trouvé(s)":
      Tr("تم العثور على {n} حادث", "{n} accident(s) found", "发现 {n} 起事故"),
  "Aucune base de sinistres pour ce VIN": Tr("لا توجد قاعدة حوادث لهذا الرقم",
      "No accident database for this VIN", "此 VIN 无事故数据库"),
  "Bases : {list}": Tr("القواعد: {list}", "Databases: {list}", "数据库：{list}"),
  "Historique des Sinistres": Tr("سجل الحوادث", "Accident history", "事故记录"),
  "Aucune base de sinistres disponible pour ce véhicule.": Tr(
      "لا توجد قاعدة حوادث متاحة لهذه المركبة.",
      "No accident database available for this vehicle.",
      "此车辆无可用的事故数据库。"),
  "Dommages constatés !\nTous les enregistrements de dommages trouvés sont répertoriés ci-dessous.":
      Tr(
          "تم رصد أضرار!\nجميع سجلات الأضرار التي تم العثور عليها مدرجة أدناه.",
          "Damage found!\nAll damage records found are listed below.",
          "发现损伤！\n以下列出所有找到的损伤记录。"),
  "Date du sinistre": Tr("تاريخ الحادث", "Accident date", "事故日期"),
  "Gravité": Tr("الخطورة", "Severity", "严重程度"),
  "Lieu": Tr("المكان", "Location", "地点"),
  "Dégâts constatés": Tr("الأضرار المسجلة", "Damage observed", "损伤情况"),
  "Source": Tr("المصدر", "Source", "来源"),
  "Historique du Kilométrage":
      Tr("سجل المسافة المقطوعة", "Mileage history", "里程记录"),
  "Odomètre": Tr("العداد", "Odometer", "里程表"),
  "En kilomètre": Tr("بالكيلومتر", "In kilometres", "单位：公里"),
  "Enregistrements kilométriques":
      Tr("قراءات العداد", "Mileage records", "里程记录数"),
  "Premier enregistrement": Tr("أول قراءة", "First record", "首次记录"),
  "Dernier enregistrement": Tr("آخر قراءة", "Last record", "最近记录"),
  "Alerte": Tr("تنبيه", "Alert", "警告"),
  "Recul du compteur détecté ({n})": Tr("تم رصد إرجاع العداد ({n})",
      "Odometer rollback detected ({n})", "检测到里程表回调（{n}）"),
  "Enregistrement #{n}": Tr("قراءة رقم {n}", "Record #{n}", "记录 #{n}"),
  "Rappels Constructeur":
      Tr("استدعاءات المصنع", "Manufacturer recalls", "厂家召回"),
  "Campagne": Tr("الحملة", "Campaign", "召回活动"),
  "Composant": Tr("المكوّن", "Component", "部件"),
  "Description": Tr("الوصف", "Description", "描述"),
  "S'il y a des erreurs sur l'une des informations du rapport, veuillez contacter le support CarAudit365.": Tr(
      "إذا وُجد خطأ في أي من معلومات التقرير، يرجى التواصل مع دعم CarAudit365.",
      "If any information in the report is wrong, please contact CarAudit365 support.",
      "如报告中的任何信息有误，请联系 CarAudit365 客服。"),
  "Veuillez noter que les informations présentées ne sont pas fiables à 100 % : elles sont collectées auprès de diverses sources légales pour vous aider à prendre une décision éclairée.": Tr(
      "يرجى العلم أن المعلومات المعروضة ليست موثوقة بنسبة 100%: فهي مجمعة من مصادر قانونية متعددة لمساعدتك على اتخاذ قرار مستنير.",
      "Please note that the information shown is not 100% reliable: it is collected from various legal sources to help you make an informed decision.",
      "请注意，所示信息并非100%可靠：这些信息收集自多个合法来源，旨在帮助您作出明智的决定。"),
  "Merci d'avoir utilisé CarAudit365.": Tr("شكرًا لاستعمالك CarAudit365.",
      "Thank you for using CarAudit365.", "感谢您使用 CarAudit365。"),
  "RAPPORT D'EXEMPLE - données de démonstration.": Tr(
      "تقرير تجريبي - بيانات للعرض.",
      "SAMPLE REPORT - demo data.",
      "示例报告 - 演示数据。"),
  // Photo du véhicule, base partagée, aperçu gratuit
  "Informations de base": Tr("المعلومات الأساسية", "Basic information", "基本信息"),
  "Gratuit": Tr("مجاني", "Free", "免费"),
  "1 sinistre enregistré":
      Tr("حادث واحد مسجّل", "1 recorded claim", "已登记 1 起事故"),
  "{n} sinistres enregistrés":
      Tr("{n} حوادث مسجّلة", "{n} recorded claims", "已登记 {n} 起事故"),
  "dont {n} photos des dommages": Tr(
      "منها {n} صورة للأضرار", "including {n} damage photos", "其中 {n} 张损坏照片"),
  "Dates, dégâts, dossiers d'assurance et photos : débloque-les avec le rapport complet": Tr(
      "التواريخ والأضرار وملفات التأمين والصور: افتحها مع التقرير الكامل",
      "Dates, damage, insurance files and photos: unlock them with the full report",
      "日期、损坏情况、保险档案和照片：购买完整报告即可查看"),
  "{n} photo(s) de cette voiture dans la base CarAudit365": Tr(
      "{n} صورة لهذه السيارة في قاعدة CarAudit365",
      "{n} photo(s) of this car in the CarAudit365 database",
      "CarAudit365 数据库中有这辆车的 {n} 张照片"),
  "{n} photo(s) de ce modèle dans la base CarAudit365": Tr(
      "{n} صورة لهذا الطراز في قاعدة CarAudit365",
      "{n} photo(s) of this model in the CarAudit365 database",
      "CarAudit365 数据库中有此车型的 {n} 张照片"),
  "Débloque-les avec le rapport complet": Tr("افتحها مع التقرير الكامل",
      "Unlock them with the full report", "购买完整报告即可查看"),
  "Partager mes photos avec la base CarAudit365": Tr(
      "مشاركة صوري مع قاعدة CarAudit365",
      "Share my photos with the CarAudit365 database",
      "与 CarAudit365 数据库分享我的照片"),
  "La plaque est floutée sur ton téléphone avant l’envoi. Ni ton nom, ni la plaque, ni le VIN ne sont partagés. Les photos sont classées par marque et modèle et vérifiées avant publication.": Tr(
      "تُموَّه لوحة الترقيم على هاتفك قبل الإرسال. لا تتم مشاركة اسمك ولا لوحة الترقيم ولا رقم VIN. تُصنَّف الصور حسب العلامة والطراز وتُراجع قبل النشر.",
      "The plate is blurred on your phone before sending. Your name, plate and VIN are never shared. Photos are sorted by make and model and reviewed before publication.",
      "发送前会在您的手机上模糊车牌。您的姓名、车牌和 VIN 都不会被分享。照片按品牌和车型分类，并在发布前审核。"),
  "Ajoute la photo de ta voiture":
      Tr("أضف صورة سيارتك", "Add a photo of your car", "添加您的车辆照片"),
  "Changer la photo": Tr("تغيير الصورة", "Change photo", "更换照片"),
  // Catégories ajoutées
  "Embrayage": Tr("القابض (الدبرياج)", "Clutch", "离合器"),
  "Échappement": Tr("العادم", "Exhaust", "排气系统"),
  "Direction / géométrie":
      Tr("المقود / ضبط الزوايا", "Steering / alignment", "转向 / 四轮定位"),
  "Allumage / bougies":
      Tr("الإشعال / الشمعات", "Ignition / spark plugs", "点火 / 火花塞"),
  "Injection / alimentation":
      Tr("الحقن / تغذية الوقود", "Injection / fuel system", "喷油 / 燃油系统"),
  "GPL / Sirghaz":
      Tr("غاز البترول المميع / سيرغاز", "LPG / Sirghaz", "液化石油气 / Sirghaz"),
  "Éclairage": Tr("الإنارة", "Lighting", "灯光"),
  "Vitrage / pare-brise":
      Tr("الزجاج / الزجاج الأمامي", "Glass / windscreen", "车窗 / 挡风玻璃"),
  "Essuie-glaces": Tr("المساحات", "Wipers", "雨刮器"),
  "Intérieur / sellerie":
      Tr("الداخلية / المقاعد", "Interior / upholstery", "内饰 / 座椅"),
  "Niveaux et liquides": Tr("المستويات والسوائل", "Fluid levels", "液位与油液"),
  "Numéro VIN": Tr("رقم VIN", "VIN number", "VIN 号码"),
  "Obligatoire : 17 caractères, sur la carte grise (numéro de série).": Tr(
      "إلزامي: 17 حرفًا، موجود في البطاقة الرمادية (الرقم التسلسلي).",
      "Required: 17 characters, on the registration card (serial number).",
      "必填：17 位，见行驶证（车架号）。"),
  // Listes marques / modèles / moteurs
  "Version / finition": Tr("الإصدار / الفئة", "Version / trim", "版本 / 配置"),
  "{n} modèles": Tr("{n} طرازات", "{n} models", "{n} 个车型"),
  "Annuler": Tr("إلغاء", "Cancel", "取消"),
  "Rechercher": Tr("بحث", "Search", "搜索"),
  "Autre : saisir à la main":
      Tr("أخرى: إدخال يدوي", "Other: type it in", "其他：手动输入"),
  // Échéances du carnet
  "Vignette": Tr("القسيمة", "Road tax sticker", "车辆年税标"),
  "Modifier": Tr("تعديل", "Edit", "编辑"),
  "Effacer": Tr("مسح", "Clear", "清除"),
  "Aujourd'hui": Tr("اليوم", "Today", "今天"),
  "Échéances et rappels":
      Tr("المواعيد والتذكيرات", "Due dates & reminders", "到期与提醒"),
  "Contrôle technique : expire le": Tr(
      "المراقبة التقنية: تنتهي في", "Roadworthiness test: expires on", "车检到期日"),
  "Assurance : expire le":
      Tr("التأمين: ينتهي في", "Insurance: expires on", "保险到期日"),
  "Vignette : expire le":
      Tr("القسيمة: تنتهي في", "Road tax sticker: expires on", "年税标到期日"),
  "Une notification avec son te prévient 30 jours, 7 jours, 1 jour avant et le jour même, même si l’application est fermée.": Tr(
      "يصلك إشعار مع صوت قبل 30 يومًا و7 أيام ويوم واحد وفي اليوم نفسه، حتى لو كان التطبيق مغلقًا.",
      "A notification with sound warns you 30 days, 7 days, 1 day before and on the day, even when the app is closed.",
      "到期前30天、7天、1天及当天会有带声音的通知提醒，即使应用已关闭。"),
  "Expiré depuis {n} j":
      Tr("منتهٍ منذ {n} يوم", "Expired {n} d ago", "已过期{n}天"),
  "Dans {n} j": Tr("بعد {n} يوم", "In {n} d", "还有{n}天"),
  "Ajoute la date : {what}":
      Tr("أضف التاريخ: {what}", "Add the date: {what}", "添加日期：{what}"),
  "{what} expire aujourd'hui":
      Tr("{what} ينتهي اليوم", "{what} expires today", "{what}今天到期"),
  "{what} : expire dans {n} jour(s)": Tr("{what}: ينتهي بعد {n} يوم",
      "{what}: expires in {n} day(s)", "{what}：{n}天后到期"),
  "Pense à prendre rendez-vous au centre de contrôle technique.": Tr(
      "لا تنس حجز موعد في مركز المراقبة التقنية.",
      "Remember to book the roadworthiness test centre.",
      "记得预约车检中心。"),
  "Pense à renouveler ton assurance avant l'échéance.": Tr(
      "لا تنس تجديد تأمينك قبل الموعد.",
      "Remember to renew your insurance before it expires.",
      "记得在到期前续保。"),
  "Pense à acheter la vignette automobile.": Tr("لا تنس شراء قسيمة السيارات.",
      "Remember to buy the road tax sticker.", "记得购买车辆年税标。"),
  // Design Radar
  'Scanner prêt': Tr('الماسح جاهز', 'Scanner ready', '扫描就绪'),
  'Lancer le scan': Tr('ابدأ الفحص', 'Start scan', '开始扫描'),
  'Signaler': Tr('إبلاغ', 'Report', '举报'),
  'Vérifier': Tr('افحص', 'Check', '查车'),
  'Solde': Tr('الرصيد', 'Balance', '余额'),
  'rapports': Tr('تقارير', 'reports', '份报告'),
  'Recharger': Tr('شحن', 'Top up', '充值'),
  'Offres · Edahabia / CIB': Tr('العروض · الذهبية / CIB',
      'Offers · Edahabia / CIB', '套餐 · Edahabia / CIB'),
  'Son radar pendant la recherche':
      Tr('صوت الرادار أثناء البحث', 'Radar sound while searching', '搜索时播放雷达音效'),
  "Joue l'effet sonore radar quand tu lances la recherche d'une voiture.": Tr(
      'يشغّل صوت الرادار عند بدء البحث عن سيارة.',
      'Plays the radar sound effect when you start searching for a car.',
      '开始查询车辆时播放雷达音效。'),
  'Contrôles sans problème':
      Tr('فحوصات بدون مشكلة', 'Checks without issues', '无问题的检查项'),
  'Points à vérifier': Tr('نقاط يجب التحقق منها', 'Points to check', '需要核实的项目'),
  '{n} ALERTE(S)': Tr('{n} تنبيه', '{n} ALERT(S)', '{n} 项警示'),
  'TOUT EST OK': Tr('كل شيء سليم', 'ALL CLEAR', '一切正常'),
  'Scan en cours': Tr('الفحص جارٍ', 'Scanning', '扫描中'),
  'Recherche du véhicule':
      Tr('البحث عن السيارة', 'Searching the vehicle', '正在查询车辆'),
  'Décodage du VIN': Tr('فك رموز رقم الهيكل', 'Decoding the VIN', '解码车架号'),
  'Bases internationales':
      Tr('القواعد الدولية', 'International databases', '国际数据库'),
  'Contrôle de vol': Tr('فحص السرقة', 'Theft check', '盗抢查询'),
  'Kilométrage et rappels':
      Tr('عدد الكيلومترات والاستدعاءات', 'Mileage and recalls', '里程与召回'),
  "Voitures particulières": Tr("سيارات سياحية", "Passenger cars", "乘用车"),
  "Motos et scooters":
      Tr("دراجات نارية وسكوترات", "Motorcycles & scooters", "摩托车和踏板车"),
  "Utilitaires, camions et bus":
      Tr("مركبات نفعية وشاحنات وحافلات", "Vans, trucks & buses", "商用车、卡车和客车"),
  // Contact d'urgence (alerte après un choc)
  "Contact d'urgence": Tr('جهة اتصال الطوارئ', 'Emergency contact', '紧急联系人'),
  'Aucun : personne ne sera prévenu': Tr('لا أحد: لن يتم إبلاغ أي شخص',
      'None: nobody will be alerted', '未设置：不会通知任何人'),
  'Comment ça marche ?': Tr('كيف يعمل؟', 'How does it work?', '如何运作？'),
  "Si le téléphone détecte une chute ou un choc violent pendant que l'application est ouverte, l'écran « Tout va bien ? » s'affiche 30 secondes. Sans réponse, ton contact reçoit un SMS avec ta position GPS et un lien vers une photo de la caméra avant et de la caméra arrière. Si tu réponds « Je vais bien », rien n'est envoyé.": Tr(
      'إذا رصد الهاتف سقوطًا أو صدمة عنيفة والتطبيق مفتوح، تظهر شاشة « هل أنت بخير؟ » لمدة 30 ثانية. بدون رد، تتلقى جهة الاتصال رسالة SMS بموقعك GPS ورابطًا لصورة من الكاميرا الأمامية والخلفية. إذا أجبت « أنا بخير »، لا يُرسل أي شيء.',
      "If the phone detects a fall or a violent shock while the app is open, the \"Are you OK?\" screen shows for 30 seconds. Without an answer, your contact receives an SMS with your GPS position and a link to a photo from the front and back cameras. If you answer \"I'm fine\", nothing is sent.",
      '如果应用打开时手机检测到跌落或剧烈撞击，将显示“你还好吗？”30秒。若无回应，你的联系人会收到一条短信，包含你的GPS位置以及前后摄像头照片的链接。如果你回答“我没事”，则不会发送任何内容。'),
  'Nom du contact': Tr('اسم جهة الاتصال', 'Contact name', '联系人姓名'),
  'Indique un nom.': Tr('أدخل اسمًا.', 'Enter a name.', '请输入姓名。'),
  'Numéro de téléphone': Tr('رقم الهاتف', 'Phone number', '电话号码'),
  'Numéro invalide (ex. 0661 23 45 67).': Tr(
      'رقم غير صالح (مثال: 0661 23 45 67).',
      'Invalid number (e.g. 0661 23 45 67).',
      '号码无效（例如 0661 23 45 67）。'),
  "Sur iPhone, l'alerte ouvre un SMS pré-rempli avec ta position : il suffit d'appuyer sur Envoyer. iOS ne permet pas l'envoi automatique ni la surveillance quand l'application est fermée.": Tr(
      'على آيفون، يفتح التنبيه رسالة SMS جاهزة بموقعك: يكفي الضغط على إرسال. لا يسمح iOS بالإرسال التلقائي ولا بالمراقبة عندما يكون التطبيق مغلقًا.',
      'On iPhone, the alert opens a pre-filled SMS with your location: just tap Send. iOS does not allow automatic sending or monitoring while the app is closed.',
      '在 iPhone 上，警报会打开一条已填好位置的短信，只需点击发送。iOS 不允许自动发送，也不允许在应用关闭时进行监测。'),
  'Continuer avec Apple':
      Tr('المتابعة باستخدام Apple', 'Continue with Apple', '通过 Apple 继续'),
  "La connexion Apple n'est pas encore activée sur cette version.": Tr(
      'تسجيل الدخول عبر Apple غير مفعّل بعد في هذه النسخة.',
      'Sign in with Apple is not enabled in this version yet.',
      '此版本尚未启用 Apple 登录。'),
  'Connexion Apple impossible. Réessaie plus tard.': Tr(
      'تعذّر تسجيل الدخول عبر Apple. حاول لاحقًا.',
      'Apple sign-in failed. Try again later.',
      'Apple 登录失败，请稍后再试。'),
  'Envoyer le SMS automatiquement':
      Tr('إرسال الرسالة تلقائيًا', 'Send the SMS automatically', '自动发送短信'),
  "Sinon, l'application SMS s'ouvre avec le message et il faut appuyer sur Envoyer.":
      Tr(
          'وإلا يُفتح تطبيق الرسائل مع النص ويجب الضغط على إرسال.',
          'Otherwise the SMS app opens with the message and you must tap Send.',
          '否则会打开短信应用并填好内容，需要手动点击发送。'),
  'Joindre les photos avant et arrière': Tr(
      'إرفاق صور الكاميرا الأمامية والخلفية',
      'Attach front and back photos',
      '附上前后摄像头照片'),
  'Nécessite un compte Google connecté et Internet. Photos visibles par lien privé, supprimées après 7 jours.': Tr(
      'يتطلب حساب Google متصلًا والإنترنت. الصور متاحة عبر رابط خاص وتُحذف بعد 7 أيام.',
      'Requires a signed-in Google account and Internet. Photos are visible through a private link and deleted after 7 days.',
      '需要已登录的Google账户和网络。照片通过私密链接查看，7天后删除。'),
  "J'accepte qu'en cas d'alerte sans réponse, ma position et ces photos soient transmises uniquement à ce contact (loi 18-07). J'ai informé cette personne.": Tr(
      'أوافق على أنه في حالة تنبيه بدون رد، يُرسل موقعي وهذه الصور إلى جهة الاتصال هذه فقط (القانون 18-07). لقد أبلغت هذا الشخص.',
      'I agree that, in case of an unanswered alert, my position and these photos are sent only to this contact (Law 18-07). I have informed this person.',
      '我同意在无人回应的警报中，仅将我的位置和这些照片发送给该联系人（第18-07号法律）。我已告知此人。'),
  'Coche la case de consentement pour continuer.': Tr(
      'ضع علامة على خانة الموافقة للمتابعة.',
      'Tick the consent box to continue.',
      '请勾选同意框以继续。'),
  "Contact d'urgence enregistré.":
      Tr('تم حفظ جهة اتصال الطوارئ.', 'Emergency contact saved.', '紧急联系人已保存。'),
  'Contact enregistré, mais permission refusée : {p}. Tu peux la donner dans les réglages du téléphone.': Tr(
      'تم الحفظ، لكن الإذن مرفوض: {p}. يمكنك منحه من إعدادات الهاتف.',
      'Contact saved, but permission denied: {p}. You can grant it in the phone settings.',
      '联系人已保存，但权限被拒绝：{p}。你可以在手机设置中授予。'),
  'SMS': Tr('الرسائل', 'SMS', '短信'),
  'caméra': Tr('الكاميرا', 'camera', '相机'),
  'position': Tr('الموقع', 'location', '位置'),
  'Prévenir {name} par SMS':
      Tr('إبلاغ {name} برسالة SMS', 'Let {name} know by SMS', '短信通知{name}'),
  'SMS envoyé à {name}.': Tr(
      'تم إرسال الرسالة إلى {name}.', 'SMS sent to {name}.', '短信已发送给{name}。'),
  'Supprimer le contact et mon consentement': Tr('حذف جهة الاتصال وموافقتي',
      'Delete the contact and my consent', '删除联系人和我的同意'),
  "Contact d'urgence supprimé.": Tr(
      'تم حذف جهة اتصال الطوارئ.', 'Emergency contact deleted.', '紧急联系人已删除。'),
  'Sans réponse, {name} recevra un SMS avec ta position et les photos des caméras avant et arrière.': Tr(
      'بدون رد، سيتلقى {name} رسالة SMS بموقعك وصور الكاميرا الأمامية والخلفية.',
      'Without an answer, {name} will receive an SMS with your position and the front and back camera photos.',
      '若无回应，{name}将收到包含你位置和前后摄像头照片的短信。'),
  'Sans réponse, {name} recevra un SMS avec ta position.': Tr(
      'بدون رد، سيتلقى {name} رسالة SMS بموقعك.',
      'Without an answer, {name} will receive an SMS with your position.',
      '若无回应，{name}将收到包含你位置的短信。'),
  "Envoi de l'alerte à {name} (position et photos)…": Tr(
      'جارٍ إرسال التنبيه إلى {name} (الموقع والصور)…',
      'Sending the alert to {name} (position and photos)…',
      '正在向{name}发送警报（位置和照片）…'),
  'Alerte envoyée à {name}':
      Tr('تم إرسال التنبيه إلى {name}', 'Alert sent to {name}', '警报已发送给{name}'),
  'SMS envoyé avec ta position et le lien des photos (supprimées après 7 jours).':
      Tr(
          'تم إرسال الرسالة بموقعك ورابط الصور (تُحذف بعد 7 أيام).',
          'SMS sent with your position and the photo link (deleted after 7 days).',
          '短信已发送，包含你的位置和照片链接（7天后删除）。'),
  'SMS envoyé avec ta position.': Tr('تم إرسال الرسالة بموقعك.',
      'SMS sent with your position.', '短信已发送，包含你的位置。'),
  'Appuie sur Envoyer dans ton application SMS': Tr(
      'اضغط على إرسال في تطبيق الرسائل',
      'Tap Send in your SMS app',
      '请在短信应用中点击发送'),
  "Le message d'alerte pour {name} est prêt. L'envoi automatique n'est pas autorisé sur ce téléphone.": Tr(
      'رسالة التنبيه إلى {name} جاهزة. الإرسال التلقائي غير مسموح على هذا الهاتف.',
      'The alert message for {name} is ready. Automatic sending is not allowed on this phone.',
      '给{name}的警报短信已准备好。此手机不允许自动发送。'),
  "L'alerte n'a pas pu partir":
      Tr('تعذر إرسال التنبيه', 'The alert could not be sent', '警报发送失败'),
  'Appelle toi-même les secours ou {name}.': Tr(
      'اتصل بنفسك بالنجدة أو بـ {name}.',
      'Call emergency services or {name} yourself.',
      '请自行拨打急救电话或联系{name}。'),
  "Renvoyer l'alerte": Tr('إعادة إرسال التنبيه', 'Resend the alert', '重新发送警报'),
  'Je vais bien, prévenir {name}':
      Tr('أنا بخير، أبلغ {name}', "I'm fine, tell {name}", '我没事，通知{name}'),
  'Message « je vais bien » envoyé à {name}.': Tr(
      'تم إرسال رسالة « أنا بخير » إلى {name}.',
      '"I\'m fine" message sent to {name}.',
      '已向{name}发送“我没事”消息。'),
  "Le message « je vais bien » n'a pas pu partir.": Tr(
      'تعذر إرسال رسالة « أنا بخير ».',
      'The "I\'m fine" message could not be sent.',
      '“我没事”消息发送失败。'),
  "Aussi quand l'application est fermée": Tr('حتى عندما يكون التطبيق مغلقًا',
      'Also when the app is closed', '应用关闭时也生效'),
  "Une notification discrète reste affichée tant que la surveillance est active (obligatoire sur Android). Après un redémarrage du téléphone, ouvre l'application une fois.": Tr(
      'يبقى إشعار صغير ظاهرًا طالما المراقبة مفعّلة (إلزامي في أندرويد). بعد إعادة تشغيل الهاتف، افتح التطبيق مرة واحدة.',
      'A discreet notification stays visible while monitoring is on (required by Android). After restarting the phone, open the app once.',
      '监测开启时会显示一条低调的通知（Android要求）。手机重启后，请打开一次应用。'),
  "Autoriser l'appli en arrière-plan (batterie)": Tr(
      'السماح للتطبيق بالعمل في الخلفية (البطارية)',
      'Allow the app in the background (battery)',
      '允许应用在后台运行（电池）'),
  // Scan de la carte grise
  "Scanner la carte grise":
      Tr("مسح البطاقة الرمادية", "Scan the registration card", "扫描行驶证"),
  "Prendre la carte grise en photo": Tr("التقاط صورة للبطاقة الرمادية",
      "Take a photo of the registration card", "拍摄行驶证"),
  "Choisir une photo": Tr("اختيار صورة", "Choose a photo", "选择照片"),
  "Carte grise illisible": Tr(
      "البطاقة الرمادية غير مقروءة", "Registration card unreadable", "行驶证无法识别"),
  "Pose la carte bien à plat, sans reflet, avec tout le cadre du véhicule visible, puis réessaie.": Tr(
      "ضع البطاقة مسطحة دون انعكاس مع ظهور إطار المركبة كاملًا، ثم أعد المحاولة.",
      "Lay the card flat, without glare, with the whole vehicle section visible, then try again.",
      "请将行驶证平放、避免反光并完整显示车辆信息栏，然后重试。"),
  "Lu sur la carte grise": Tr("ما تمت قراءته من البطاقة الرمادية",
      "Read from the registration card", "从行驶证读取"),
  "Non trouvé": Tr("غير موجود", "Not found", "未找到"),
  "Remplir la fiche": Tr("ملء البطاقة", "Fill in the form", "填写资料"),
  "Seules les données du véhicule sont lues. Nom, prénom, date de naissance et adresse sont ignorés, et la photo est supprimée. Vérifie avant d’enregistrer.": Tr(
      "تُقرأ بيانات المركبة فقط. يتم تجاهل الاسم واللقب وتاريخ الميلاد والعنوان، وتُحذف الصورة. تحقق قبل الحفظ.",
      "Only vehicle data is read. Name, date of birth and address are ignored, and the photo is deleted. Check before saving.",
      "仅读取车辆信息。姓名、出生日期和地址会被忽略，照片会被删除。保存前请核对。"),
  "Le VIN de la carte grise ne correspond pas à ce véhicule.": Tr(
      "رقم VIN في البطاقة الرمادية لا يطابق هذه المركبة.",
      "The VIN on the registration card does not match this vehicle.",
      "行驶证上的VIN与该车辆不符。"),
  // Carnet : suppression et véhicules payants
  "Carnet complet": Tr("الدفتر ممتلئ", "Logbook full", "保养手册已满"),
  "Le carnet d’entretien est gratuit pour {n} véhicules. Pour ajouter ce véhicule : {price} par an. Tu peux aussi supprimer un véhicule pour libérer une place.": Tr(
      "دفتر الصيانة مجاني لـ {n} مركبات. لإضافة هذه المركبة: {price} في السنة. يمكنك أيضًا حذف مركبة لتحرير مكان.",
      "The maintenance logbook is free for {n} vehicles. To add this vehicle: {price} per year. You can also delete a vehicle to free a slot.",
      "保养手册免费支持{n}辆车。添加此车辆：每年{price}。你也可以删除一辆车以腾出名额。"),
  "Payer {price}": Tr("ادفع {price}", "Pay {price}", "支付{price}"),
  "Carnet d'entretien : 1 véhicule, 1 an": Tr(
      "دفتر الصيانة: مركبة واحدة، سنة واحدة",
      "Maintenance logbook: 1 vehicle, 1 year",
      "保养手册：1辆车，1年"),
  "Paiement réussi ! Ce véhicule est actif dans ton carnet jusqu’au {date}.": Tr(
      "تم الدفع بنجاح! هذه المركبة مفعلة في دفترك حتى {date}.",
      "Payment successful! This vehicle is active in your logbook until {date}.",
      "支付成功！该车辆在你的手册中有效期至{date}。"),
  "Paiement impossible pour le moment. Vérifie ta connexion.": Tr(
      "الدفع غير ممكن حاليًا. تحقق من اتصالك.",
      "Payment not possible right now. Check your connection.",
      "暂时无法支付，请检查网络连接。"),
  "Véhicule gratuit": Tr("مركبة مجانية", "Free vehicle", "免费车辆"),
  "Actif jusqu’au {date}":
      Tr("مفعل حتى {date}", "Active until {date}", "有效期至{date}"),
  "Non activé · {price}/an": Tr("غير مفعل · {price}/سنة",
      "Not activated · {price}/year", "未激活 · {price}/年"),
  "Expiré le {date} · renouveler": Tr(
      "انتهى في {date} · جدد", "Expired on {date} · renew", "已于{date}到期 · 续费"),
  "Supprimer ce véhicule du carnet": Tr("حذف هذه المركبة من الدفتر",
      "Delete this vehicle from the logbook", "从手册中删除此车辆"),
  "Supprimer ce véhicule ?":
      Tr("حذف هذه المركبة؟", "Delete this vehicle?", "删除此车辆？"),
  "{car} sera retiré de ton carnet avec sa fiche, ses photos et ses dépenses. Les interventions déjà publiées restent dans l’historique du VIN. Cette action est définitive.": Tr(
      "سيتم حذف {car} من دفترك مع بطاقته وصوره ومصاريفه. تبقى التدخلات المنشورة في سجل رقم VIN. هذا الإجراء نهائي.",
      "{car} will be removed from your logbook with its record, photos and expenses. Interventions already published stay in the VIN history. This cannot be undone.",
      "{car}将连同资料、照片和支出从你的手册中删除。已发布的保养记录仍保留在VIN历史中。此操作不可撤销。"),
  "Véhicule supprimé du carnet.": Tr("تم حذف المركبة من الدفتر.",
      "Vehicle removed from the logbook.", "车辆已从手册中删除。"),
  "Suppression impossible. Vérifie ta connexion.": Tr(
      "تعذر الحذف. تحقق من اتصالك.",
      "Could not delete. Check your connection.",
      "删除失败，请检查网络连接。"),
  'SIMULATION': Tr('محاكاة', 'SIMULATION', '模拟'),
  'Simulation': Tr('محاكاة', 'Simulation', '模拟'),
  "Le SMS envoyé commence par « TEST, rien de grave ». N'appelle pas les secours.": Tr(
      'الرسالة المرسلة تبدأ بـ « TEST، لا شيء خطير ». لا تتصل بالنجدة.',
      'The SMS sent starts with "TEST, nothing serious". Do not call emergency services.',
      '发送的短信以“TEST，没事”开头。请勿拨打急救电话。'),
  "Tester l'alerte": Tr('اختبار التنبيه', 'Test the alert', '测试警报'),
  "Simule un choc sans faire tomber le téléphone. {name} reçoit un vrai SMS marqué « TEST, rien de grave ».": Tr(
      'يحاكي صدمة دون إسقاط الهاتف. يتلقى {name} رسالة حقيقية مكتوب عليها « TEST، لا شيء خطير ».',
      'Simulates a shock without dropping the phone. {name} gets a real SMS marked "TEST, nothing serious".',
      '无需摔手机即可模拟撞击。{name}会收到一条标有“TEST，没事”的真实短信。'),
  "Tester l'alerte (appli ouverte)": Tr('اختبار التنبيه (التطبيق مفتوح)',
      'Test the alert (app open)', '测试警报（应用打开）'),
  "Tester l'alerte appli fermée": Tr('اختبار التنبيه والتطبيق مغلق',
      'Test the alert with the app closed', '测试警报（应用关闭）'),
  "Ferme l'application maintenant : la notification d'alerte arrive dans 10 secondes.":
      Tr(
          'أغلق التطبيق الآن: سيصل إشعار التنبيه خلال 10 ثوانٍ.',
          'Close the app now: the alert notification will arrive in 10 seconds.',
          '现在关闭应用：警报通知将在10秒后出现。'),
  "La surveillance appli fermée n'est pas active. Vérifie les permissions (position, notifications).": Tr(
      'المراقبة والتطبيق مغلق غير مفعّلة. تحقق من الأذونات (الموقع، الإشعارات).',
      'Closed-app monitoring is not active. Check the permissions (location, notifications).',
      '应用关闭监测未开启。请检查权限（位置、通知）。'),
  "Supprimer le contact d'urgence ?":
      Tr('حذف جهة اتصال الطوارئ؟', 'Delete the emergency contact?', '删除紧急联系人？'),
  "Supprimer le contact d'urgence":
      Tr('حذف جهة اتصال الطوارئ', 'Delete the emergency contact', '删除紧急联系人'),
  "{name} ne sera plus prévenu en cas de choc et la surveillance appli fermée s'arrête. Ton consentement est retiré.": Tr(
      'لن يتم إبلاغ {name} بعد الآن عند حدوث صدمة، وتتوقف المراقبة والتطبيق مغلق. يتم سحب موافقتك.',
      '{name} will no longer be alerted after a shock and closed-app monitoring stops. Your consent is withdrawn.',
      '发生撞击时将不再通知{name}，应用关闭监测也会停止。你的同意将被撤回。'),
  // Connexion par e-mail
  "Continuer avec un e-mail":
      Tr("المتابعة بالبريد الإلكتروني", "Continue with email", "使用电子邮件继续"),
  "Connexion par e-mail":
      Tr("تسجيل الدخول بالبريد الإلكتروني", "Sign in with email", "电子邮件登录"),
  "Créer un compte": Tr("إنشاء حساب", "Create an account", "创建账户"),
  "Créer mon compte": Tr("إنشاء حسابي", "Create my account", "创建我的账户"),
  "Prénom ou pseudo": Tr("الاسم أو اللقب", "First name or nickname", "名字或昵称"),
  "Champ obligatoire": Tr("حقل إلزامي", "Required field", "必填项"),
  "Adresse e-mail": Tr("البريد الإلكتروني", "Email address", "电子邮件地址"),
  "Adresse e-mail invalide.":
      Tr("بريد إلكتروني غير صالح.", "Invalid email address.", "电子邮件地址无效。"),
  "Mot de passe": Tr("كلمة المرور", "Password", "密码"),
  "8 caractères minimum":
      Tr("8 أحرف على الأقل", "8 characters minimum", "至少8个字符"),
  "Confirme le mot de passe":
      Tr("أكد كلمة المرور", "Confirm the password", "确认密码"),
  "Les mots de passe ne correspondent pas.":
      Tr("كلمتا المرور غير متطابقتين.", "Passwords do not match.", "两次密码不一致。"),
  "Mot de passe oublié ?": Tr("نسيت كلمة المرور؟", "Forgot password?", "忘记密码？"),
  "E-mail ou mot de passe incorrect.": Tr(
      "البريد الإلكتروني أو كلمة المرور غير صحيحة.",
      "Wrong email or password.",
      "电子邮件或密码错误。"),
  "Un compte existe déjà avec cette adresse. Connecte-toi.": Tr(
      "يوجد حساب بهذا البريد بالفعل. سجّل الدخول.",
      "An account already exists with this address. Sign in.",
      "该地址已有账户，请登录。"),
  "Mot de passe trop faible : 8 caractères minimum.": Tr(
      "كلمة المرور ضعيفة: 8 أحرف على الأقل.",
      "Password too weak: 8 characters minimum.",
      "密码太弱：至少8个字符。"),
  "Trop de tentatives. Réessaie dans quelques minutes.": Tr(
      "محاولات كثيرة. أعد المحاولة بعد دقائق.",
      "Too many attempts. Try again in a few minutes.",
      "尝试次数过多，请几分钟后再试。"),
  "La connexion par e-mail n'est pas encore activée.": Tr(
      "تسجيل الدخول بالبريد غير مفعّل بعد.",
      "Email sign-in is not enabled yet.",
      "电子邮件登录尚未启用。"),
  "Connexion impossible. Réessaie plus tard.": Tr(
      "تعذر تسجيل الدخول. أعد المحاولة لاحقًا.",
      "Could not sign in. Try again later.",
      "无法登录，请稍后再试。"),
  "Compte créé": Tr("تم إنشاء الحساب", "Account created", "账户已创建"),
  "Un e-mail de vérification a été envoyé à {email}. Ouvre le lien qu’il contient pour confirmer ton adresse (pense à regarder dans les spams).": Tr(
      "تم إرسال بريد تحقق إلى {email}. افتح الرابط فيه لتأكيد عنوانك (تحقق من البريد المزعج).",
      "A verification email was sent to {email}. Open its link to confirm your address (check your spam folder).",
      "验证邮件已发送至{email}。请打开其中的链接确认地址（注意查看垃圾邮件）。"),
  "Saisis d’abord ton adresse e-mail.": Tr("أدخل بريدك الإلكتروني أولًا.",
      "Enter your email address first.", "请先输入电子邮件地址。"),
  "Si un compte existe pour {email}, un e-mail pour changer le mot de passe vient d’être envoyé.": Tr(
      "إذا كان هناك حساب لـ {email} فقد أُرسل بريد لتغيير كلمة المرور.",
      "If an account exists for {email}, a password reset email has been sent.",
      "如果{email}有账户，重置密码的邮件已发送。"),
  "Ton mot de passe est géré par Google Firebase : CarAudit365 ne le voit jamais.": Tr(
      "كلمة مرورك يديرها Google Firebase: لا يراها CarAudit365 أبدًا.",
      "Your password is handled by Google Firebase: CarAudit365 never sees it.",
      "你的密码由Google Firebase管理：CarAudit365永远看不到。"),
  // Erreurs de paiement
  "Ta session a expiré. Déconnecte-toi puis reconnecte-toi, et réessaie.": Tr(
      "انتهت جلستك. سجّل الخروج ثم الدخول من جديد وأعد المحاولة.",
      "Your session has expired. Sign out, sign back in and try again.",
      "会话已过期。请退出后重新登录再试。"),
  "Le serveur CarAudit365 n’est pas à jour pour ce paiement. Réessaie plus tard.": Tr(
      "خادم CarAudit365 غير محدّث لهذا الدفع. أعد المحاولة لاحقًا.",
      "The CarAudit365 server is not up to date for this payment. Try again later.",
      "CarAudit365 服务器尚未支持此付款，请稍后再试。"),
  "Numéro VIN invalide (17 caractères).": Tr("رقم الهيكل غير صالح (17 حرفًا).",
      "Invalid VIN (17 characters).", "车辆识别码无效（17 位）。"),
  "Ce paiement appartient à un autre compte.": Tr("هذا الدفع تابع لحساب آخر.",
      "This payment belongs to another account.", "此付款属于另一个账户。"),
  "Chargily Pay refuse le paiement pour le moment. Réessaie plus tard.": Tr(
      "Chargily Pay يرفض الدفع حاليًا. أعد المحاولة لاحقًا.",
      "Chargily Pay is refusing the payment right now. Try again later.",
      "Chargily Pay 暂时拒绝付款，请稍后再试。"),
  "Erreur du serveur CarAudit365. Réessaie plus tard.": Tr(
      "خطأ في خادم CarAudit365. أعد المحاولة لاحقًا.",
      "CarAudit365 server error. Try again later.",
      "CarAudit365 服务器错误，请稍后再试。"),
  "code": Tr("الرمز", "code", "代码"),
};
