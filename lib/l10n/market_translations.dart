import 'l10n.dart';

/// Traductions du Marketplace (arabe, anglais, chinois), indexées par le
/// texte français.
const Map<String, Tr> kMarketTranslations = {
  // Navigation et accueil
  'Marketplace': Tr('السوق', 'Marketplace', '商城'),
  'CarAudit365 Marketplace':
      Tr('سوق CarAudit365', 'CarAudit365 Marketplace', 'CarAudit365 商城'),
  'Marketplace automobile':
      Tr('سوق السيارات', 'Automotive marketplace', '汽车商城'),
  'Tout pour votre véhicule. En toute confiance.': Tr(
      'كل ما تحتاجه سيارتك. بكل ثقة.',
      'Everything for your vehicle. With confidence.',
      '爱车所需，一应俱全。安心可信。'),
  'Pièces, équipements, accessoires et véhicules vérifiés.': Tr(
      'قطع غيار، تجهيزات، إكسسوارات وسيارات مفحوصة.',
      'Parts, equipment, accessories and verified vehicles.',
      '配件、设备、饰品及已验车辆。'),
  'Que recherchez-vous ?':
      Tr('عمّ تبحث؟', 'What are you looking for?', '您在找什么？'),
  'Explorer les deux univers':
      Tr('استكشف العالمين', 'Explore both worlds', '探索两大板块'),
  'CarAudit365 Parts':
      Tr('CarAudit365 قطع الغيار', 'CarAudit365 Parts', 'CarAudit365 配件'),
  'CarAudit365 Cars':
      Tr('CarAudit365 سيارات', 'CarAudit365 Cars', 'CarAudit365 汽车'),
  'CarAudit365 Showroom':
      Tr('CarAudit365 معارض', 'CarAudit365 Showroom', 'CarAudit365 展厅'),
  'Pièces et accessoires':
      Tr('قطع الغيار والإكسسوارات', 'Parts and accessories', '配件与饰品'),
  'Pièces, huiles, consommables et équipements.': Tr(
      'قطع، زيوت، مستهلكات وتجهيزات.',
      'Parts, oils, consumables and equipment.',
      '配件、油品、耗材和设备。'),
  'Vente automobile': Tr('بيع السيارات', 'Car sales', '汽车买卖'),
  'Véhicules neufs et occasions vérifiés.': Tr('سيارات جديدة ومستعملة مفحوصة.',
      'Verified new and used vehicles.', '已验证的新车和二手车。'),
  'Showroom automobile': Tr('معرض سيارات', 'Car showroom', '汽车展厅'),
  "Vitrines des concessionnaires, distributeurs et professionnels de l'automobile.":
      Tr(
          'واجهات الوكلاء والموزعين ومهنيي السيارات.',
          'Showcases of dealers, distributors and automotive professionals.',
          '经销商、分销商及汽车专业人士的展示橱窗。'),
  'La confiance CarAudit365':
      Tr('ثقة CarAudit365', 'CarAudit365 trust', 'CarAudit365 信任保障'),
  'Les annonces automobiles sont soumises à un processus de vérification avant leur publication.': Tr(
      'تخضع إعلانات السيارات لعملية فحص قبل نشرها.',
      'Car listings go through a verification process before they are published.',
      '汽车广告在发布前须经过验证流程。'),
  'Comment ça marche ?': Tr('كيف يعمل ذلك؟', 'How does it work?', '如何运作？'),
  'Mes espaces': Tr('مساحاتي', 'My spaces', '我的空间'),
  'Mon espace': Tr('مساحتي', 'My space', '我的空间'),
  'Espace professionnel': Tr('فضاء المهنيين', 'Business space', '商家空间'),
  'Centre de vérification': Tr('مركز الفحص', 'Verification centre', '验证中心'),
  'Vendre mon véhicule': Tr('بيع سيارتي', 'Sell my vehicle', '出售我的车'),
  'Suggestions': Tr('اقتراحات', 'Suggestions', '推荐'),
  'Plaquettes': Tr('وسادات الفرامل', 'Brake pads', '刹车片'),
  'Huile 5W-30': Tr('زيت 5W-30', '5W-30 oil', '5W-30 机油'),
  'Batterie': Tr('بطارية', 'Battery', '蓄电池'),
  'Véhicules': Tr('السيارات', 'Vehicles', '车辆'),
  'Aucun véhicule vérifié ne correspond.': Tr('لا توجد سيارة مفحوصة مطابقة.',
      'No verified vehicle matches.', '没有符合条件的已验车辆。'),
  'Aucun produit ne correspond.':
      Tr('لا يوجد منتج مطابق.', 'No product matches.', '没有符合条件的商品。'),

  // Univers Pièces
  'Pièces de rechange': Tr('قطع الغيار', 'Spare parts', '备件'),
  'Freinage, moteur, suspension, transmission, électricité.': Tr(
      'فرامل، محرك، تعليق، ناقل حركة، كهرباء.',
      'Brakes, engine, suspension, transmission, electrics.',
      '制动、发动机、悬挂、传动、电气。'),
  'Huiles et lubrifiants':
      Tr('الزيوت ومواد التشحيم', 'Oils and lubricants', '油品与润滑剂'),
  'Huiles moteur, boîte, liquide de frein, refroidissement.': Tr(
      'زيوت المحرك وعلبة السرعات، سائل الفرامل، التبريد.',
      'Engine and gearbox oils, brake fluid, coolant.',
      '发动机油、变速箱油、刹车油、冷却液。'),
  'Consommables': Tr('المستهلكات', 'Consumables', '耗材'),
  'Filtres, bougies, essuie-glaces, batteries.': Tr(
      'فلاتر، شمعات، مساحات، بطاريات.',
      'Filters, spark plugs, wipers, batteries.',
      '滤清器、火花塞、雨刮、蓄电池。'),
  'Accessoires': Tr('الإكسسوارات', 'Accessories', '饰品'),
  'Multimédia, tapis, éclairage, équipements.': Tr(
      'وسائط متعددة، دواسات، إضاءة، تجهيزات.',
      'Multimedia, mats, lighting, equipment.',
      '多媒体、脚垫、照明、装备。'),
  'Pneumatiques et jantes': Tr('الإطارات والجنوط', 'Tyres and wheels', '轮胎与轮毂'),
  'Pneus, jantes, valves et accessoires.': Tr(
      'إطارات، جنوط، صمامات وإكسسوارات.',
      'Tyres, wheels, valves and accessories.',
      '轮胎、轮毂、气门嘴及配件。'),
  'Outillage et diagnostic':
      Tr('العُدّة والتشخيص', 'Tools and diagnostics', '工具与诊断'),
  'Valises OBD, outils et équipements de garage.': Tr(
      'أجهزة OBD، أدوات وتجهيزات الورشة.',
      'OBD scanners, tools and garage equipment.',
      'OBD诊断仪、工具及修理厂设备。'),
  'Freinage': Tr('الفرامل', 'Brakes', '制动'),
  'Moteur': Tr('المحرك', 'Engine', '发动机'),
  'Suspension': Tr('التعليق', 'Suspension', '悬挂'),
  'Transmission': Tr('ناقل الحركة', 'Transmission', '传动'),
  'Électricité': Tr('الكهرباء', 'Electrics', '电气'),
  'Huile moteur': Tr('زيت المحرك', 'Engine oil', '发动机油'),
  'Huile de boîte': Tr('زيت علبة السرعات', 'Gearbox oil', '变速箱油'),
  'Liquide de frein': Tr('سائل الفرامل', 'Brake fluid', '刹车油'),
  'Liquide de refroidissement': Tr('سائل التبريد', 'Coolant', '冷却液'),
  'Filtres': Tr('الفلاتر', 'Filters', '滤清器'),
  'Bougies': Tr('الشمعات', 'Spark plugs', '火花塞'),
  'Essuie-glaces': Tr('المساحات', 'Wipers', '雨刮'),
  'Batteries': Tr('البطاريات', 'Batteries', '蓄电池'),
  'Multimédia': Tr('الوسائط المتعددة', 'Multimedia', '多媒体'),
  'Tapis': Tr('الدواسات', 'Mats', '脚垫'),
  'Éclairage': Tr('الإضاءة', 'Lighting', '照明'),
  'Équipements': Tr('التجهيزات', 'Equipment', '装备'),
  'Pneus': Tr('الإطارات', 'Tyres', '轮胎'),
  'Jantes': Tr('الجنوط', 'Wheels', '轮毂'),
  'Valves': Tr('الصمامات', 'Valves', '气门嘴'),
  'Valises OBD': Tr('أجهزة OBD', 'OBD scanners', 'OBD诊断仪'),
  'Outils': Tr('الأدوات', 'Tools', '工具'),
  'Équipement garage': Tr('تجهيزات الورشة', 'Garage equipment', '修理厂设备'),
  'Neuf': Tr('جديد', 'New', '全新'),
  'Occasion': Tr('مستعمل', 'Used', '二手'),
  'Reconditionné': Tr('مجدَّد', 'Refurbished', '翻新'),
  'Magasin de pièces': Tr('محل قطع الغيار', 'Parts store', '配件店'),
  'Importateur / distributeur':
      Tr('مستورد / موزع', 'Importer / distributor', '进口商/分销商'),
  'Grossiste': Tr('تاجر جملة', 'Wholesaler', '批发商'),
  'Fabricant': Tr('مصنّع', 'Manufacturer', '制造商'),
  'Vendeur particulier': Tr('بائع خاص', 'Private seller', '个人卖家'),
  'Pièce, marque ou référence OEM': Tr(
      'قطعة، علامة أو مرجع OEM', 'Part, brand or OEM reference', '配件、品牌或OEM编号'),
  'Catégories principales': Tr('الفئات الرئيسية', 'Main categories', '主要类别'),
  'Boutiques professionnelles':
      Tr('المتاجر المهنية', 'Professional shops', '专业店铺'),
  'Magasins, importateurs, grossistes, fabricants et particuliers.': Tr(
      'محلات، مستوردون، تجار جملة، مصنّعون وخواص.',
      'Stores, importers, wholesalers, manufacturers and private sellers.',
      '门店、进口商、批发商、制造商和个人。'),
  'Qui peut vendre ?': Tr('من يمكنه البيع؟', 'Who can sell?', '谁可以出售？'),
  'Magasins de pièces de rechange, importateurs et distributeurs, grossistes, fabricants, et vendeurs particuliers selon la catégorie de produits autorisée.': Tr(
      'محلات قطع الغيار، المستوردون والموزعون، تجار الجملة، المصنّعون، والبائعون الخواص حسب فئة المنتجات المسموح بها.',
      'Spare-parts stores, importers and distributors, wholesalers, manufacturers, and private sellers depending on the authorised product category.',
      '配件店、进口商和分销商、批发商、制造商，以及按允许商品类别的个人卖家。'),
  'Recherche par véhicule':
      Tr('البحث حسب السيارة', 'Search by vehicle', '按车型搜索'),
  'Sélectionne ta voiture dans ton garage CarAudit365 : nous te proposons les pièces compatibles.': Tr(
      'اختر سيارتك من مرآب CarAudit365: نقترح عليك القطع المتوافقة.',
      'Pick your car from your CarAudit365 garage: we suggest compatible parts.',
      '从CarAudit365车库选择您的车：我们为您推荐兼容配件。'),
  'Choisir mon véhicule': Tr('اختيار سيارتي', 'Choose my vehicle', '选择我的车'),
  'Autre véhicule': Tr('سيارة أخرى', 'Another vehicle', '其他车辆'),
  'Marque du véhicule': Tr('علامة السيارة', 'Vehicle make', '车辆品牌'),
  'Modèle du véhicule': Tr('طراز السيارة', 'Vehicle model', '车型'),
  'Pièces compatibles avec {v}':
      Tr('قطع متوافقة مع {v}', 'Parts compatible with {v}', '适用于{v}的配件'),
  "Compatibilité indicative : confirme toujours avec la référence OEM ou la compatibilité constructeur avant l'achat.": Tr(
      'التوافق إرشادي: تأكد دائمًا من مرجع OEM أو توافق الصانع قبل الشراء.',
      'Compatibility is indicative: always confirm with the OEM reference or the manufacturer fitment before buying.',
      '兼容性仅供参考：购买前请务必核对OEM编号或厂家适配信息。'),
  '{n} produits': Tr('{n} منتجات', '{n} products', '{n} 件商品'),
  'En stock': Tr('متوفر', 'In stock', '有货'),
  'Rupture': Tr('نفد المخزون', 'Out of stock', '缺货'),
  'Filtres de recherche': Tr('فلاتر البحث', 'Search filters', '筛选条件'),
  'Marque du produit': Tr('علامة المنتج', 'Product brand', '商品品牌'),
  'Catégorie': Tr('الفئة', 'Category', '类别'),
  'Sous-catégorie': Tr('الفئة الفرعية', 'Subcategory', '子类别'),
  'Véhicule compatible': Tr('السيارة المتوافقة', 'Compatible vehicle', '适配车辆'),
  'Références': Tr('المراجع', 'References', '编号'),
  'Référence OEM': Tr('مرجع OEM', 'OEM reference', 'OEM编号'),
  'Référence fabricant': Tr('مرجع المصنّع', 'Manufacturer reference', '厂商编号'),
  'Localisation du vendeur': Tr('موقع البائع', 'Seller location', '卖家所在地'),
  'Disponible en stock uniquement': Tr('المتوفر فقط', 'In stock only', '仅显示有货'),
  '{n} en stock': Tr('{n} متوفرة', '{n} in stock', '库存 {n}'),
  'Compatibilité': Tr('التوافق', 'Compatibility', '兼容性'),
  'Produit universel.':
      Tr('منتج عام لكل السيارات.', 'Universal product.', '通用商品。'),
  "Vérifie la référence avant l'achat": Tr('تحقق من المرجع قبل الشراء',
      'Check the reference before buying', '购买前请核对编号'),
  'Description': Tr('الوصف', 'Description', '描述'),
  'Bonjour, je suis intéressé par « {p} » vu sur CarAudit365.': Tr(
      'مرحبًا، أنا مهتم بـ « {p} » الذي رأيته على CarAudit365.',
      'Hello, I am interested in "{p}" seen on CarAudit365.',
      '您好，我对在CarAudit365上看到的“{p}”感兴趣。'),
  'Produits': Tr('المنتجات', 'Products', '商品'),
  'Note / 5': Tr('التقييم / 5', 'Rating / 5', '评分 / 5'),
  'Bonjour, je vous contacte via CarAudit365.': Tr(
      'مرحبًا، أتواصل معكم عبر CarAudit365.',
      'Hello, I am contacting you via CarAudit365.',
      '您好，我通过CarAudit365联系您。'),
  'Catalogue': Tr('الكتالوج', 'Catalogue', '商品目录'),
  'Avis et évaluations':
      Tr('الآراء والتقييمات', 'Reviews and ratings', '评价与评分'),
  'Professionnel vérifié': Tr('مهني موثَّق', 'Verified professional', '认证商家'),
  'Appeler': Tr('اتصال', 'Call', '致电'),
  'WhatsApp': Tr('واتساب', 'WhatsApp', 'WhatsApp'),
  'Tous': Tr('الكل', 'All', '全部'),
  'Minimum': Tr('الحد الأدنى', 'Minimum', '最低'),
  'Maximum': Tr('الحد الأقصى', 'Maximum', '最高'),
  'Réinitialiser': Tr('إعادة الضبط', 'Reset', '重置'),
  'Afficher': Tr('عرض', 'Show', '显示'),
  'Wilaya': Tr('الولاية', 'Wilaya', '省'),
  'Prix (DA)': Tr('السعر (دج)', 'Price (DA)', '价格（第纳尔）'),

  // Pièces de démonstration
  'Kit plaquettes de frein avant':
      Tr('طقم وسادات الفرامل الأمامية', 'Front brake pad kit', '前刹车片套装'),
  "Plaquettes avant avec témoin d'usure.": Tr('وسادات أمامية مع مؤشر التآكل.',
      'Front pads with wear indicator.', '带磨损指示的前刹车片。'),
  'Disques de frein avant (paire)': Tr(
      'أقراص الفرامل الأمامية (زوج)', 'Front brake discs (pair)', '前刹车盘（一对）'),
  'Kit de distribution + pompe à eau': Tr('طقم التوزيع + مضخة الماء',
      'Timing belt kit + water pump', '正时皮带套件 + 水泵'),
  'Amortisseurs avant (paire)': Tr('ممتصات الصدمات الأمامية (زوج)',
      'Front shock absorbers (pair)', '前减震器（一对）'),
  'Huile moteur 5W-30 · 5 L':
      Tr('زيت محرك 5W-30 · 5 ل', 'Engine oil 5W-30 · 5 L', '5W-30 发动机油 · 5升'),
  'Liquide de frein DOT 4 · 1 L':
      Tr('سائل فرامل DOT 4 · 1 ل', 'Brake fluid DOT 4 · 1 L', 'DOT 4 刹车油 · 1升'),
  'Filtre à huile': Tr('فلتر الزيت', 'Oil filter', '机油滤清器'),
  'Batterie 12 V 70 Ah':
      Tr('بطارية 12 فولت 70 أمبير', '12 V 70 Ah battery', '12V 70Ah 蓄电池'),
  "Bougies d'allumage (x4)":
      Tr('شمعات الإشعال (×4)', 'Spark plugs (x4)', '火花塞（4只）'),
  'Tapis de sol caoutchouc (jeu de 4)':
      Tr('دواسات مطاطية (طقم 4)', 'Rubber floor mats (set of 4)', '橡胶脚垫（4件套）'),
  'Autoradio Android 9" CarPlay': Tr('راديو أندرويد 9" CarPlay',
      'Android 9" CarPlay head unit', '9英寸安卓CarPlay车机'),
  'Pneu 185/65 R15 88H':
      Tr('إطار 185/65 R15 88H', 'Tyre 185/65 R15 88H', '轮胎 185/65 R15 88H'),
  'Jantes alu 16" (jeu de 4)': Tr('جنوط ألمنيوم 16" (طقم 4)',
      '16" alloy wheels (set of 4)', '16英寸铝合金轮毂（4只）'),
  'Valise diagnostic OBD2 Bluetooth': Tr('جهاز تشخيص OBD2 بلوتوث',
      'Bluetooth OBD2 diagnostic scanner', '蓝牙OBD2诊断仪'),
  "Pièces de rechange toutes marques, livraison dans l'Est algérien.": Tr(
      'قطع غيار لكل العلامات، توصيل في الشرق الجزائري.',
      'Spare parts for all makes, delivery across eastern Algeria.',
      '全品牌配件，配送阿尔及利亚东部。'),
  "Importateur d'huiles et lubrifiants, distribution nationale.": Tr(
      'مستورد زيوت ومواد تشحيم، توزيع وطني.',
      'Importer of oils and lubricants, nationwide distribution.',
      '油品与润滑剂进口商，全国分销。'),
  'Grossiste pneumatiques et jantes.': Tr(
      'تاجر جملة للإطارات والجنوط.', 'Tyre and wheel wholesaler.', '轮胎轮毂批发商。'),
  'Vendeur particulier (accessoires uniquement).': Tr(
      'بائع خاص (إكسسوارات فقط).',
      'Private seller (accessories only).',
      '个人卖家（仅限饰品）。'),

  // Univers Véhicules
  'Véhicules neufs': Tr('سيارات جديدة', 'New vehicles', '新车'),
  'Véhicules zéro kilomètre, vendus par concessionnaires ou professionnels autorisés.':
      Tr(
          'سيارات بصفر كيلومتر، يبيعها الوكلاء أو المهنيون المعتمدون.',
          'Zero-kilometre vehicles sold by dealers or authorised professionals.',
          '零公里车辆，由经销商或授权专业商家出售。'),
  "Véhicules d'occasion": Tr('سيارات مستعملة', 'Used vehicles', '二手车'),
  'Véhicules de particuliers et professionnels, avec historique et rapport de vérification.': Tr(
      'سيارات الخواص والمهنيين، مع السجل وتقرير الفحص.',
      'Vehicles from private and professional sellers, with history and verification report.',
      '个人及商家车辆，附历史记录和验证报告。'),
  'Véhicules de moins de 3 ans':
      Tr('سيارات أقل من 3 سنوات', 'Vehicles under 3 years old', '3年内车辆'),
  'Véhicules récents, de moins de 36 mois, avec kilométrage et historique documentés.':
      Tr(
          'سيارات حديثة، أقل من 36 شهرًا، مع عدد كيلومترات وسجل موثقين.',
          'Recent vehicles under 36 months, with documented mileage and history.',
          '36个月内的新近车辆，里程和历史均有记录。'),
  'Vitrines des concessionnaires, distributeurs et vendeurs automobiles professionnels.':
      Tr(
          'واجهات الوكلاء والموزعين وبائعي السيارات المهنيين.',
          'Showcases of dealers, distributors and professional car sellers.',
          '经销商、分销商及专业汽车卖家的展示橱窗。'),
  'Particulier': Tr('خاص', 'Private', '个人'),
  'Professionnel': Tr('مهني', 'Professional', '商家'),
  'GPL': Tr('غاز البترول المميع', 'LPG', '液化石油气'),
  'Berline': Tr('سيدان', 'Sedan', '轿车'),
  'Citadine': Tr('سيارة مدينة', 'Hatchback', '两厢车'),
  'SUV': Tr('رباعية الدفع SUV', 'SUV', 'SUV'),
  'Break': Tr('ستيشن', 'Estate', '旅行车'),
  'Coupé': Tr('كوبيه', 'Coupé', '轿跑'),
  'Pick-up': Tr('بيك آب', 'Pick-up', '皮卡'),
  'Utilitaire': Tr('نفعية', 'Van', '商用车'),
  'Brouillon': Tr('مسودة', 'Draft', '草稿'),
  'En attente de vérification':
      Tr('في انتظار الفحص', 'Awaiting verification', '等待验证'),
  'Inspection programmée': Tr('الفحص مبرمج', 'Inspection scheduled', '已预约检测'),
  'Inspection réalisée': Tr('تم الفحص', 'Inspection done', '检测已完成'),
  'Validation en cours': Tr('المصادقة جارية', 'Validation in progress', '审核中'),
  'Publiée': Tr('منشور', 'Published', '已发布'),
  'Refusée': Tr('مرفوض', 'Refused', '已拒绝'),
  'Vendue': Tr('مُباع', 'Sold', '已售出'),
  'Véhicule vérifié': Tr('سيارة مفحوصة', 'Verified vehicle', '已验车辆'),
  'Inspection physique réalisée et rapport disponible.': Tr(
      'تم الفحص الميداني والتقرير متاح.',
      'Physical inspection done and report available.',
      '已完成实车检测，报告可查。'),
  'Documents contrôlés': Tr('وثائق مراقَبة', 'Documents checked', '证件已核'),
  'Documents examinés et identité vérifiée.': Tr(
      'تم فحص الوثائق والتحقق من الهوية.',
      'Documents examined and identity verified.',
      '证件已审核，身份已验证。'),
  'Réserves constatées': Tr('تحفظات مسجلة', 'Reservations noted', '存在保留意见'),
  'Anomalies relevées dans le rapport.': Tr(
      'عيوب مسجلة في التقرير.', 'Anomalies noted in the report.', '报告中记录了异常。'),
  'Carrosserie et peinture': Tr('الهيكل والطلاء', 'Body and paint', '车身与漆面'),
  'Châssis et structure':
      Tr('الشاسي والبنية', 'Chassis and structure', '底盘与结构'),
  'Moteur et transmission':
      Tr('المحرك وناقل الحركة', 'Engine and transmission', '发动机与传动'),
  'Électronique et diagnostic':
      Tr('الإلكترونيات والتشخيص', 'Electronics and diagnostics', '电子与诊断'),
  'Kilométrage et cohérence des informations': Tr(
      'عدد الكيلومترات وتطابق المعلومات',
      'Mileage and data consistency',
      '里程及信息一致性'),
  'Intérieur et extérieur':
      Tr('الداخل والخارج', 'Interior and exterior', '内饰与外观'),
  'Documents': Tr('الوثائق', 'Documents', '证件'),
  'Mes favoris': Tr('مفضلاتي', 'My favourites', '我的收藏'),
  'Déposer une annonce': Tr('نشر إعلان', 'Post a listing', '发布广告'),
  'Marque, modèle, wilaya…':
      Tr('العلامة، الطراز، الولاية…', 'Make, model, wilaya…', '品牌、车型、省份…'),
  'Seules les annonces ayant passé la vérification obligatoire sont publiées.':
      Tr(
          'لا تُنشر إلا الإعلانات التي اجتازت الفحص الإجباري.',
          'Only listings that passed the mandatory verification are published.',
          '仅发布已通过强制验证的广告。'),
  'Toutes les annonces': Tr('كل الإعلانات', 'All listings', '全部广告'),
  '{n} véhicules': Tr('{n} سيارات', '{n} vehicles', '{n} 辆车'),
  'Neufs': Tr('جديدة', 'New', '新车'),
  'Occasions': Tr('مستعملة', 'Used', '二手车'),
  'Moins de 3 ans': Tr('أقل من 3 سنوات', 'Under 3 years', '3年内'),
  'Plus de 3 ans': Tr('أكثر من 3 سنوات', 'Over 3 years', '3年以上'),
  'Showrooms': Tr('المعارض', 'Showrooms', '展厅'),
  'Moteur de recherche automobile':
      Tr('محرك البحث عن السيارات', 'Car search engine', '汽车搜索'),
  'État': Tr('الحالة', 'Condition', '状况'),
  'Année min.': Tr('السنة من', 'Year from', '最早年份'),
  'Année max.': Tr('السنة إلى', 'Year to', '最晚年份'),
  'Boîte': Tr('علبة السرعات', 'Gearbox', '变速箱'),
  'Puissance min. (ch)':
      Tr('القوة الدنيا (حصان)', 'Min. power (hp)', '最低功率（马力）'),
  '1 ch = 0,7355 kW':
      Tr('1 حصان = 0.7355 كيلوواط', '1 hp = 0.7355 kW', '1马力 = 0.7355千瓦'),
  'Vendeur': Tr('البائع', 'Seller', '卖家'),
  'Vérification': Tr('الفحص', 'Verification', '验证'),
  'Vérifié : seules les annonces vérifiées sont publiées.': Tr(
      'مفحوص: لا تُنشر إلا الإعلانات المفحوصة.',
      'Verified: only verified listings are published.',
      '已验证：仅发布已验证的广告。'),
  'Bonjour, je suis intéressé par votre {v} ({p}) vue sur CarAudit365.': Tr(
      'مرحبًا، أنا مهتم بسيارتك {v} ({p}) التي رأيتها على CarAudit365.',
      'Hello, I am interested in your {v} ({p}) seen on CarAudit365.',
      '您好，我对您在CarAudit365上的{v}（{p}）感兴趣。'),
  'Favoris': Tr('المفضلة', 'Favourites', '收藏'),
  'Partager': Tr('مشاركة', 'Share', '分享'),
  '{v} · {p} · Véhicule vérifié CarAudit365': Tr(
      '{v} · {p} · سيارة مفحوصة من CarAudit365',
      '{v} · {p} · CarAudit365 verified vehicle',
      '{v} · {p} · CarAudit365已验车辆'),
  'Prix demandé': Tr('السعر المطلوب', 'Asking price', '要价'),
  'Identification': Tr('التعريف', 'Identification', '车辆识别'),
  'VIN (partiellement masqué)':
      Tr('VIN (مخفي جزئيًا)', 'VIN (partly hidden)', 'VIN（部分隐藏）'),
  'Caractéristiques': Tr('المواصفات', 'Specifications', '参数'),
  'Inspection CarAudit365':
      Tr('فحص CarAudit365', 'CarAudit365 inspection', 'CarAudit365 检测'),
  'Inspection non réalisée': Tr('لم يتم الفحص', 'Inspection not done', '未检测'),
  'Historique': Tr('السجل', 'History', '历史记录'),
  'Aucun entretien documenté.':
      Tr('لا توجد صيانة موثقة.', 'No documented maintenance.', '无保养记录。'),
  'Vendeur vérifié': Tr('بائع موثَّق', 'Verified seller', '认证卖家'),
  'Vendeur non vérifié': Tr('بائع غير موثَّق', 'Unverified seller', '未认证卖家'),
  'Bonjour, je souhaite visiter votre {v} vue sur CarAudit365. Quand seriez-vous disponible ?': Tr(
      'مرحبًا، أرغب في معاينة سيارتك {v} التي رأيتها على CarAudit365. متى تكون متاحًا؟',
      'Hello, I would like to view your {v} seen on CarAudit365. When would you be available?',
      '您好，我想看看您在CarAudit365上的{v}，您什么时候方便？'),
  'Demander une visite': Tr('طلب معاينة', 'Request a viewing', '预约看车'),
  'Signaler cette annonce':
      Tr('الإبلاغ عن هذا الإعلان', 'Report this listing', '举报此广告'),
  'Signalement CarAudit365 · annonce {id} ({v}) : {r}': Tr(
      'بلاغ CarAudit365 · الإعلان {id} ({v}): {r}',
      'CarAudit365 report · listing {id} ({v}): {r}',
      'CarAudit365举报 · 广告 {id}（{v}）：{r}'),
  "Badge valide jusqu'au {d}":
      Tr('الشارة صالحة حتى {d}', 'Badge valid until {d}', '徽章有效期至 {d}'),
  'Badge expiré le {d} : nouvelle inspection nécessaire': Tr(
      'انتهت صلاحية الشارة في {d}: يلزم فحص جديد',
      'Badge expired on {d}: new inspection required',
      '徽章已于 {d} 过期：需重新检测'),
  "Date de l'inspection": Tr('تاريخ الفحص', 'Inspection date', '检测日期'),
  'Kilométrage constaté': Tr('الكيلومترات المسجلة', 'Recorded mileage', '实测里程'),
  'Centre': Tr('المركز', 'Centre', '检测中心'),
  'Photos et vidéos': Tr('الصور والفيديوهات', 'Photos and videos', '照片与视频'),
  'photos': Tr('صور', 'photos', '张照片'),
  'vidéos': Tr('فيديوهات', 'videos', '段视频'),
  'Périmètre des contrôles': Tr('نطاق الفحوصات', 'Scope of checks', '检测范围'),
  'Rapport complet': Tr('التقرير الكامل', 'Full report', '完整报告'),
  "Le rapport complet est consultable avec l'autorisation du vendeur. Il n'expose ni les informations personnelles du propriétaire ni le VIN intégral.": Tr(
      'يمكن الاطلاع على التقرير الكامل بإذن البائع. لا يكشف المعلومات الشخصية للمالك ولا رقم VIN كاملًا.',
      "The full report can be viewed with the seller's permission. It exposes neither the owner's personal data nor the full VIN.",
      '完整报告须经卖家授权方可查看，不会公开车主个人信息或完整VIN。'),
  'Fermer': Tr('إغلاق', 'Close', '关闭'),
  "Bonjour, pouvez-vous m'autoriser à consulter le rapport CarAudit365 de votre {v} ?": Tr(
      'مرحبًا، هل يمكنك السماح لي بالاطلاع على تقرير CarAudit365 لسيارتك {v}؟',
      'Hello, could you allow me to view the CarAudit365 report for your {v}?',
      '您好，能否授权我查看您的{v}的CarAudit365报告？'),
  'Demander au vendeur': Tr('اطلب من البائع', 'Ask the seller', '向卖家申请'),
  'Consulter le rapport complet':
      Tr('الاطلاع على التقرير الكامل', 'View the full report', '查看完整报告'),
  'Vérifiés': Tr('مفحوصة', 'Verified', '已验证'),
  'Présentation': Tr('التعريف بالمعرض', 'About', '简介'),
  'Bonjour, je vous contacte via votre showroom CarAudit365.': Tr(
      'مرحبًا، أتواصل معكم عبر معرضكم على CarAudit365.',
      'Hello, I am contacting you via your CarAudit365 showroom.',
      '您好，我通过您在CarAudit365的展厅联系您。'),
  'Galerie photos et vidéos':
      Tr('معرض الصور والفيديوهات', 'Photo and video gallery', '照片与视频'),
  'Véhicules disponibles': Tr('السيارات المتاحة', 'Available vehicles', '在售车辆'),
  'Offres promotionnelles': Tr('العروض الترويجية', 'Special offers', '促销优惠'),
  'Financement automobile': Tr('تمويل السيارات', 'Car financing', '汽车金融'),
  'Financement disponible': Tr('التمويل متاح', 'Financing available', '可提供贷款'),
  'Exemple fictif de présentation.': Tr(
      'مثال وهمي للعرض.', 'Fictitious example for illustration.', '虚构示例，仅供展示。'),
  'Sponsorisé': Tr('ممول', 'Sponsored', '推广'),
  "Un badge ne garantit pas l'absence de défauts": Tr(
      'الشارة لا تضمن خلو السيارة من العيوب',
      'A badge does not guarantee the absence of defects',
      '徽章不代表车辆没有缺陷'),
  'Le rapport précise la date, le kilométrage et le périmètre des contrôles. Les réserves constatées sont toujours affichées.': Tr(
      'يحدد التقرير التاريخ وعدد الكيلومترات ونطاق الفحوصات. وتُعرض التحفظات المسجلة دائمًا.',
      'The report states the date, mileage and scope of the checks. Any reservations are always displayed.',
      '报告注明检测日期、里程和范围，所有保留意见均会显示。'),
  'Entretien offert la première année sur les véhicules neufs': Tr(
      'صيانة مجانية في السنة الأولى للسيارات الجديدة',
      'Free servicing for the first year on new vehicles',
      '新车首年免费保养'),
  'Reprise de votre ancien véhicule après inspection': Tr(
      'استرجاع سيارتك القديمة بعد الفحص',
      'Trade-in of your old vehicle after inspection',
      '检测后可置换旧车'),
  'Financement possible via les banques partenaires.': Tr(
      'تمويل ممكن عبر البنوك الشريكة.',
      'Financing available through partner banks.',
      '可通过合作银行贷款。'),
  'Showroom multimarque : véhicules neufs et occasions récentes, reprise et financement.': Tr(
      'معرض متعدد العلامات: سيارات جديدة ومستعملة حديثة، استرجاع وتمويل.',
      'Multi-brand showroom: new and recent used vehicles, trade-in and financing.',
      '多品牌展厅：新车与准新二手车，支持置换和贷款。'),
  'Distributeur de véhicules neufs, flotte entreprise.': Tr(
      'موزع سيارات جديدة، أساطيل المؤسسات.',
      'New vehicle distributor, corporate fleets.',
      '新车分销商，企业车队。'),
  'Remise flotte dès 3 véhicules': Tr('تخفيض للأساطيل ابتداءً من 3 سيارات',
      'Fleet discount from 3 vehicles', '3辆起享车队折扣'),
  "Accueil sérieux, rapport d'inspection remis avant l'achat.": Tr(
      'استقبال جاد، وتسليم تقرير الفحص قبل الشراء.',
      'Serious welcome, inspection report handed over before purchase.',
      '接待认真，购车前提供了检测报告。'),
  "Véhicule conforme à l'annonce.":
      Tr('السيارة مطابقة للإعلان.', 'Vehicle as advertised.', '车辆与广告相符。'),
  'Bon suivi, délai de livraison un peu long.': Tr(
      'متابعة جيدة، مدة التسليم طويلة قليلًا.',
      'Good follow-up, delivery a bit slow.',
      '跟进良好，交车稍慢。'),
  'Bons prix sur les utilitaires.':
      Tr('أسعار جيدة للسيارات النفعية.', 'Good prices on vans.', '商用车价格实惠。'),
  'Bon état général': Tr('حالة عامة جيدة', 'Good overall condition', '整体状况良好'),
  'Bon état, deux réserves esthétiques': Tr('حالة جيدة، تحفظان جماليان',
      'Good condition, two cosmetic reservations', '状况良好，两处外观保留意见'),
  "État correct pour l'âge": Tr(
      'حالة مقبولة بالنسبة لعمرها', 'Fair condition for its age', '就车龄而言状况尚可'),
  'Neuf, zéro kilomètre':
      Tr('جديدة، صفر كيلومتر', 'New, zero kilometres', '全新，零公里'),
  'Rayure profonde porte arrière droite': Tr('خدش عميق في الباب الخلفي الأيمن',
      'Deep scratch on rear right door', '右后门深划痕'),
  'Usure siège conducteur':
      Tr('تآكل مقعد السائق', "Wear on driver's seat", '驾驶座磨损'),
  'Traces de corrosion bas de caisse':
      Tr('آثار صدأ أسفل الهيكل', 'Signs of corrosion on the sills', '门槛处有锈蚀痕迹'),
  'Révision 15 000 km chez le concessionnaire (facture)': Tr(
      'مراجعة 15 000 كم عند الوكيل (فاتورة)',
      '15,000 km service at the dealer (invoice)',
      '经销商15 000公里保养（有发票）'),
  'Vidange 20 000 km (facture)': Tr('تغيير الزيت 20 000 كم (فاتورة)',
      'Oil change at 20,000 km (invoice)', '20 000公里换油（有发票）'),
  'Remplacement plaquettes avant (facture)': Tr(
      'تغيير الوسادات الأمامية (فاتورة)',
      'Front pads replaced (invoice)',
      '更换前刹车片（有发票）'),
  'Distribution changée à 100 000 km (facture)': Tr(
      'تغيير التوزيع عند 100 000 كم (فاتورة)',
      'Timing belt replaced at 100,000 km (invoice)',
      '100 000公里更换正时皮带（有发票）'),
  'Centre partenaire Constantine':
      Tr('المركز الشريك قسنطينة', 'Partner centre Constantine', '君士坦丁合作中心'),
  'Centre partenaire Alger':
      Tr('المركز الشريك الجزائر', 'Partner centre Algiers', '阿尔及尔合作中心'),
  'Centre partenaire Oran':
      Tr('المركز الشريك وهران', 'Partner centre Oran', '奥兰合作中心'),
  'Centre partenaire Sétif':
      Tr('المركز الشريك سطيف', 'Partner centre Sétif', '塞蒂夫合作中心'),

  // Vérification, espaces
  "Dépôt de l'annonce": Tr('إيداع الإعلان', 'Listing submission', '提交广告'),
  'Le vendeur crée son compte, renseigne les caractéristiques du véhicule, le prix et les documents nécessaires.': Tr(
      'ينشئ البائع حسابه ويدخل مواصفات السيارة والسعر والوثائق اللازمة.',
      'The seller creates an account and enters the vehicle details, price and required documents.',
      '卖家创建账户，填写车辆参数、价格及所需证件。'),
  'Identification du véhicule':
      Tr('تعريف السيارة', 'Vehicle identification', '车辆识别'),
  "Vérification du VIN, de la carte grise, de l'identité du vendeur et de la concordance des informations.": Tr(
      'التحقق من رقم VIN والبطاقة الرمادية وهوية البائع وتطابق المعلومات.',
      'Check of the VIN, registration card, seller identity and data consistency.',
      '核对VIN、行驶证、卖家身份及信息一致性。'),
  'Prise de rendez-vous': Tr('حجز موعد', 'Appointment booking', '预约'),
  'Le vendeur choisit un centre de contrôle partenaire CarAudit365 ou demande une inspection mobile.': Tr(
      'يختار البائع مركز فحص شريكًا لـ CarAudit365 أو يطلب فحصًا متنقلًا.',
      'The seller chooses a CarAudit365 partner inspection centre or requests a mobile inspection.',
      '卖家选择CarAudit365合作检测中心或申请上门检测。'),
  'Inspection physique': Tr('الفحص الميداني', 'Physical inspection', '实车检测'),
  'Carrosserie, châssis, moteur, électronique, kilométrage, intérieur, extérieur et documents.': Tr(
      'الهيكل، الشاسي، المحرك، الإلكترونيات، الكيلومترات، الداخل، الخارج والوثائق.',
      'Body, chassis, engine, electronics, mileage, interior, exterior and documents.',
      '车身、底盘、发动机、电子、里程、内饰、外观及证件。'),
  'Photos et vidéos obligatoires':
      Tr('صور وفيديوهات إجبارية', 'Mandatory photos and videos', '必备照片与视频'),
  'Photos normalisées, vidéos de fonctionnement, relevé kilométrique et anomalies constatées.': Tr(
      'صور موحدة، فيديوهات التشغيل، قراءة العداد والعيوب المسجلة.',
      'Standardised photos, running videos, odometer reading and anomalies found.',
      '标准化照片、运行视频、里程读数及发现的异常。'),
  'Rapport CarAudit365':
      Tr('تقرير CarAudit365', 'CarAudit365 report', 'CarAudit365 报告'),
  'Résultats, observations, photos, vidéos et réserves éventuelles.': Tr(
      'النتائج، الملاحظات، الصور، الفيديوهات والتحفظات المحتملة.',
      'Results, observations, photos, videos and any reservations.',
      '结果、观察、照片、视频及保留意见。'),
  'Validation et publication':
      Tr('المصادقة والنشر', 'Validation and publication', '审核与发布'),
  "L'annonce est publiée avec son statut de vérification et un lien vers le rapport.": Tr(
      'يُنشر الإعلان مع حالة الفحص ورابط نحو التقرير.',
      'The listing is published with its verification status and a link to the report.',
      '广告发布时附带验证状态和报告链接。'),
  'Oui': Tr('نعم', 'Yes', '是'),
  'Non': Tr('لا', 'No', '否'),
  'Limité': Tr('محدود', 'Limited', '有限'),
  'Basiques': Tr('أساسية', 'Basic', '基础'),
  'Avancées': Tr('متقدمة', 'Advanced', '高级'),
  'Vérification obligatoire':
      Tr('فحص إجباري', 'Mandatory verification', '强制验证'),
  'Ajouter photos et vidéos':
      Tr('إضافة صور وفيديوهات', 'Add photos and videos', '添加照片和视频'),
  'Consulter les rapports': Tr('الاطلاع على التقارير', 'View reports', '查看报告'),
  'Gérer plusieurs véhicules':
      Tr('إدارة عدة سيارات', 'Manage several vehicles', '管理多辆车'),
  'Créer un showroom': Tr('إنشاء معرض', 'Create a showroom', '创建展厅'),
  'Gérer les collaborateurs':
      Tr('إدارة المعاونين', 'Manage team members', '管理员工'),
  'Statistiques commerciales':
      Tr('إحصائيات تجارية', 'Sales statistics', '销售统计'),
  'Gestion du stock': Tr('إدارة المخزون', 'Stock management', '库存管理'),
  'Badge vendeur vérifié':
      Tr('شارة بائع موثَّق', 'Verified seller badge', '认证卖家徽章'),
  'Vente de pièces': Tr('بيع القطع', 'Parts sales', '配件销售'),
  'Commission sur transaction':
      Tr('عمولة على المعاملة', 'Commission per transaction', '交易佣金'),
  'Vente automobile particulier':
      Tr('بيع سيارة من خاص', 'Private car sale', '个人售车'),
  'Frais de vérification + options de visibilité': Tr(
      'رسوم الفحص + خيارات الظهور',
      'Verification fee + visibility options',
      '验证费 + 曝光选项'),
  'Vente automobile professionnel':
      Tr('بيع سيارة من مهني', 'Professional car sale', '商家售车'),
  'Abonnement mensuel': Tr('اشتراك شهري', 'Monthly subscription', '月度订阅'),
  'Abonnement Premium': Tr('اشتراك مميز', 'Premium subscription', '高级订阅'),
  'Inspection véhicule': Tr('فحص السيارة', 'Vehicle inspection', '车辆检测'),
  'Facturation par inspection':
      Tr('فوترة لكل فحص', 'Billed per inspection', '按次计费'),
  'Annonces sponsorisées': Tr('إعلانات ممولة', 'Sponsored listings', '推广广告'),
  'Publicité payante': Tr('إشهار مدفوع', 'Paid advertising', '付费广告'),
  'Mise en avant': Tr('إبراز', 'Featured placement', '置顶推荐'),
  'Paiement pour visibilité supplémentaire':
      Tr('دفع مقابل ظهور إضافي', 'Payment for extra visibility', '付费获取额外曝光'),
  'Vente de rapports complémentaires':
      Tr('بيع تقارير إضافية', 'Sale of additional reports', '出售附加报告'),
  'Annonce frauduleuse': Tr('إعلان احتيالي', 'Fraudulent listing', '欺诈广告'),
  'Véhicule déjà vendu': Tr('السيارة بيعت', 'Vehicle already sold', '车辆已售出'),
  'Prix ou caractéristiques incohérents': Tr('سعر أو مواصفات غير متناسقة',
      'Inconsistent price or specifications', '价格或参数不一致'),
  'Photos ne correspondant pas au véhicule':
      Tr('صور لا تطابق السيارة', 'Photos do not match the vehicle', '照片与车辆不符'),
  'Mes annonces': Tr('إعلاناتي', 'My listings', '我的广告'),
  'Mes messages': Tr('رسائلي', 'My messages', '我的消息'),
  'Tes échanges avec les vendeurs passent par WhatsApp ou par téléphone. La messagerie intégrée arrive avec les comptes Marketplace.': Tr(
      'تتم محادثاتك مع البائعين عبر واتساب أو الهاتف. المراسلة المدمجة قادمة مع حسابات السوق.',
      'Your exchanges with sellers go through WhatsApp or phone. Built-in messaging comes with Marketplace accounts.',
      '您与卖家的沟通通过WhatsApp或电话进行。内置消息将随商城账户推出。'),
  'Mes achats': Tr('مشترياتي', 'My purchases', '我的购买'),
  'Aucun achat pour le moment.':
      Tr('لا توجد مشتريات حاليًا.', 'No purchases yet.', '暂无购买记录。'),
  'Mes ventes': Tr('مبيعاتي', 'My sales', '我的销售'),
  'Mes inspections': Tr('فحوصاتي', 'My inspections', '我的检测'),
  'Aucune annonce pour le moment.':
      Tr('لا توجد إعلانات حاليًا.', 'No listings yet.', '暂无广告。'),
  "Touche le cœur d'une annonce pour la retrouver ici.": Tr(
      'المس القلب في إعلان لتجده هنا.',
      'Tap the heart on a listing to find it here.',
      '点击广告上的爱心即可在此找到。'),
  "Cet outil s'ouvre après la validation de ton compte professionnel (registre du commerce, NIF). Contacte-nous pour créer ton espace.": Tr(
      'تُفتح هذه الأداة بعد المصادقة على حسابك المهني (السجل التجاري، رقم التعريف الجبائي). اتصل بنا لإنشاء فضائك.',
      'This tool opens once your business account is validated (trade register, tax ID). Contact us to create your space.',
      '商家账户（商业登记、税号）审核通过后即可使用此工具。请联系我们开通。'),
  'Concessionnaires, distributeurs, magasins de pièces, importateurs, grossistes et fabricants.': Tr(
      'الوكلاء، الموزعون، محلات القطع، المستوردون، تجار الجملة والمصنّعون.',
      'Dealers, distributors, parts stores, importers, wholesalers and manufacturers.',
      '经销商、分销商、配件店、进口商、批发商和制造商。'),
  'Ma boutique': Tr('متجري', 'My shop', '我的店铺'),
  'Mon showroom': Tr('معرضي', 'My showroom', '我的展厅'),
  'Mon stock': Tr('مخزوني', 'My stock', '我的库存'),
  'Mes collaborateurs': Tr('معاونيّ', 'My team', '我的员工'),
  'Statistiques': Tr('الإحصائيات', 'Statistics', '统计'),
  'Particulier ou professionnel':
      Tr('خاص أو مهني', 'Private or professional', '个人或商家'),
  'Fonctionnalité': Tr('الخاصية', 'Feature', '功能'),
  'Modèle économique': Tr('النموذج الاقتصادي', 'Business model', '商业模式'),
  "Dépôt d'annonce gratuit": Tr('نشر الإعلان مجاني', 'Free listing', '免费发布广告'),
  "Seule l'inspection obligatoire est facturée, pour garder une barrière d'entrée basse.": Tr(
      'يُفوتر الفحص الإجباري فقط، لإبقاء عتبة الدخول منخفضة.',
      'Only the mandatory inspection is charged, to keep the entry barrier low.',
      '仅收取强制检测费用，以降低入驻门槛。'),
  'Signature CarAudit365':
      Tr('بصمة CarAudit365', 'CarAudit365 signature', 'CarAudit365 标志'),
  'Aucune annonce de vente automobile ne peut être publiée sans vérification préalable.':
      Tr(
          'لا يمكن نشر أي إعلان لبيع سيارة دون فحص مسبق.',
          'No car sale listing can be published without prior verification.',
          '任何售车广告未经事先验证均不得发布。'),
  "Demande d'inspection": Tr('طلب فحص', 'Inspection request', '申请检测'),
  'Le processus de vérification':
      Tr('مسار الفحص', 'The verification process', '验证流程'),
  'Points de contrôle': Tr('نقاط المراقبة', 'Checkpoints', '检测项目'),
  'Les badges des annonces': Tr('شارات الإعلانات', 'Listing badges', '广告徽章'),
  'Validité du badge : {n} jours':
      Tr('صلاحية الشارة: {n} يومًا', 'Badge validity: {n} days', '徽章有效期：{n}天'),
  'Chaque inspection est datée et liée au kilométrage constaté. Un rapport ne peut pas être réutilisé pour un autre véhicule (empreinte du VIN).': Tr(
      'كل فحص مؤرخ ومرتبط بالكيلومترات المسجلة. لا يمكن إعادة استعمال تقرير لسيارة أخرى (بصمة VIN).',
      'Each inspection is dated and linked to the recorded mileage. A report cannot be reused for another vehicle (VIN fingerprint).',
      '每次检测均注明日期并关联实测里程。报告不能用于其他车辆（VIN指纹）。'),
  'Centres partenaires': Tr('المراكز الشريكة', 'Partner centres', '合作中心'),
  'Rendez-vous en centre ou inspection mobile.': Tr(
      'موعد في المركز أو فحص متنقل.',
      'Appointment at a centre or mobile inspection.',
      '到店预约或上门检测。'),
  'Inspection mobile': Tr('فحص متنقل', 'Mobile inspection', '上门检测'),
  'Carte grise': Tr('البطاقة الرمادية', 'Registration card', '行驶证'),
  "Pièce d'identité du vendeur":
      Tr('بطاقة هوية البائع', "Seller's ID", '卖家身份证件'),
  "Procuration (si le vendeur n'est pas le propriétaire)": Tr(
      'وكالة (إذا لم يكن البائع هو المالك)',
      'Power of attorney (if the seller is not the owner)',
      '授权书（若卖家非车主）'),
  "Factures d'entretien (facultatif)":
      Tr('فواتير الصيانة (اختياري)', 'Service invoices (optional)', '保养发票（可选）'),
  'Type de vendeur': Tr('نوع البائع', 'Seller type', '卖家类型'),
  'Véhicule': Tr('السيارة', 'Vehicle', '车辆'),
  'Prix': Tr('السعر', 'Price', '价格'),
  'Inspection': Tr('الفحص', 'Inspection', '检测'),
  'Frais': Tr('الرسوم', 'Fees', '费用'),
  'Suivi de la vérification':
      Tr('متابعة الفحص', 'Verification tracking', '验证进度'),
  'Publication': Tr('النشر', 'Publication', '发布'),
  "Choisis la marque, le modèle et l'année.": Tr('اختر العلامة والطراز والسنة.',
      'Choose the make, model and year.', '请选择品牌、车型和年份。'),
  'Choisis la wilaya.': Tr('اختر الولاية.', 'Choose the wilaya.', '请选择省份。'),
  'Indique le kilométrage.':
      Tr('أدخل عدد الكيلومترات.', 'Enter the mileage.', '请填写里程。'),
  'Indique le prix en DA.':
      Tr('أدخل السعر بالدينار.', 'Enter the price in DA.', '请填写价格（第纳尔）。'),
  "La carte grise et la pièce d'identité sont obligatoires.": Tr(
      'البطاقة الرمادية وبطاقة الهوية إجباريتان.',
      'The registration card and ID are mandatory.',
      '行驶证和身份证件为必需。'),
  "Choisis un centre partenaire ou l'inspection mobile.": Tr(
      'اختر مركزًا شريكًا أو الفحص المتنقل.',
      'Choose a partner centre or mobile inspection.',
      '请选择合作中心或上门检测。'),
  "Accepte les conditions de l'inspection.":
      Tr('وافق على شروط الفحص.', 'Accept the inspection terms.', '请接受检测条款。'),
  'Retour': Tr('رجوع', 'Back', '返回'),
  'Continuer': Tr('متابعة', 'Continue', '继续'),
  'Envoyer pour vérification':
      Tr('إرسال للفحص', 'Send for verification', '提交验证'),
  'Je vends ma voiture personnelle.':
      Tr('أبيع سيارتي الشخصية.', 'I am selling my personal car.', '我出售自己的私家车。'),
  'Concessionnaire, distributeur ou négociant (registre du commerce).': Tr(
      'وكيل، موزع أو تاجر (سجل تجاري).',
      'Dealer, distributor or trader (trade register).',
      '经销商、分销商或车商（商业登记）。'),
  'Espace de vente': Tr('فضاء البيع', 'Sales space', '销售板块'),
  'Version': Tr('النسخة', 'Version', '版本'),
  'Numéro VIN (carte grise, case E)': Tr('رقم VIN (البطاقة الرمادية، الخانة E)',
      'VIN (registration card, box E)', 'VIN码（行驶证E栏）'),
  'Puissance (ch)': Tr('القوة (حصان)', 'Power (hp)', '功率（马力）'),
  "20 photos et vidéos minimum recommandées. Les photos normalisées, les vidéos de fonctionnement et le relevé kilométrique sont réalisés pendant l'inspection.": Tr(
      'يُنصح بـ 20 صورة وفيديو على الأقل. تُلتقط الصور الموحدة وفيديوهات التشغيل وقراءة العداد أثناء الفحص.',
      'At least 20 photos and videos recommended. Standardised photos, running videos and the odometer reading are taken during the inspection.',
      '建议至少20张照片和视频。标准化照片、运行视频和里程读数将在检测时拍摄。'),
  'Avant': Tr('الأمام', 'Front', '前部'),
  'Arrière': Tr('الخلف', 'Rear', '后部'),
  'Côté gauche': Tr('الجانب الأيسر', 'Left side', '左侧'),
  'Côté droit': Tr('الجانب الأيمن', 'Right side', '右侧'),
  'Intérieur': Tr('الداخل', 'Interior', '内饰'),
  'Tableau de bord': Tr('لوحة القيادة', 'Dashboard', '仪表台'),
  'Compteur': Tr('العداد', 'Odometer', '里程表'),
  'Coffre': Tr('الصندوق', 'Boot', '后备箱'),
  'Ajouter des photos': Tr('إضافة صور', 'Add photos', '添加照片'),
  '{n} photos ajoutées': Tr('{n} صور مضافة', '{n} photos added', '已添加 {n} 张照片'),
  'Prix demandé (DA)': Tr('السعر المطلوب (دج)', 'Asking price (DA)', '要价（第纳尔）'),
  'Contrôle de cohérence': Tr('مراقبة التناسق', 'Consistency check', '一致性检查'),
  'Le prix et les caractéristiques sont comparés aux annonces similaires avant validation.': Tr(
      'يُقارن السعر والمواصفات بالإعلانات المماثلة قبل المصادقة.',
      'Price and specifications are compared with similar listings before validation.',
      '审核前会将价格和参数与同类广告比较。'),
  'Vérification documentaire': Tr('الفحص الوثائقي', 'Document check', '证件审核'),
  "Les originaux sont contrôlés pendant l'inspection : concordance du VIN, de la carte grise et de l'identité du vendeur, et droit de vendre le véhicule.": Tr(
      'تُراقب النسخ الأصلية أثناء الفحص: تطابق VIN والبطاقة الرمادية وهوية البائع، وحقه في بيع السيارة.',
      "Originals are checked during the inspection: VIN, registration card and seller identity must match, and the seller's right to sell the vehicle.",
      '检测时核验原件：VIN、行驶证与卖家身份是否一致，以及卖家是否有权出售该车。'),
  'Inspection mobile (à domicile)':
      Tr('فحص متنقل (في المنزل)', 'Mobile inspection (at home)', '上门检测'),
  'Le centre te contacte pour fixer la date du rendez-vous.': Tr(
      'يتصل بك المركز لتحديد موعد.',
      'The centre will contact you to set the appointment date.',
      '检测中心将联系您确定预约日期。'),
  "Seule l'inspection obligatoire est facturée. Son tarif t'est communiqué par le centre au moment du rendez-vous.": Tr(
      'يُفوتر الفحص الإجباري فقط. يبلغك المركز بسعره عند تحديد الموعد.',
      'Only the mandatory inspection is charged. The centre tells you its price when booking.',
      '仅收取强制检测费用，具体价格由检测中心在预约时告知。'),
  "J'accepte que l'annonce ne soit publiée qu'après l'inspection et la validation par CarAudit365.": Tr(
      'أوافق على ألا يُنشر الإعلان إلا بعد الفحص ومصادقة CarAudit365.',
      'I accept that the listing will only be published after inspection and validation by CarAudit365.',
      '我同意广告仅在CarAudit365检测和审核通过后发布。'),
  "Tu suis l'avancement de ton annonce dans « Mes annonces » :": Tr(
      'تتابع تقدم إعلانك في « إعلاناتي »:',
      'Track your listing\'s progress in "My listings":',
      '您可在“我的广告”中跟踪进度：'),
  'Publication après validation':
      Tr('النشر بعد المصادقة', 'Publication after validation', '审核后发布'),
  "Après validation, l'annonce est publiée avec son statut de vérification et un lien vers le rapport consultable selon les droits accordés.": Tr(
      'بعد المصادقة، يُنشر الإعلان مع حالة الفحص ورابط نحو التقرير حسب الصلاحيات الممنوحة.',
      'After validation, the listing is published with its verification status and a link to the report, viewable according to the rights granted.',
      '审核通过后，广告将附带验证状态和报告链接发布，报告按授权查看。'),
  'Statut': Tr('الحالة', 'Status', '状态'),
  'Marque': Tr('العلامة', 'Make', '品牌'),
  'Modèle': Tr('الطراز', 'Model', '车型'),
  'Année': Tr('السنة', 'Year', '年份'),
  'Kilométrage': Tr('عدد الكيلومترات', 'Mileage', '里程'),
  'Motorisation': Tr('المحرك', 'Engine', '动力'),
  'Cylindrée': Tr('السعة', 'Displacement', '排量'),
  'Carrosserie': Tr('الهيكل', 'Body type', '车身类型'),
  'Puissance': Tr('القوة', 'Power', '功率'),
  'Essence': Tr('بنزين', 'Petrol', '汽油'),
  'Diesel': Tr('ديزل', 'Diesel', '柴油'),
  'Hybride': Tr('هجين', 'Hybrid', '混动'),
  'Électrique': Tr('كهربائي', 'Electric', '纯电'),
  'Manuelle': Tr('يدوية', 'Manual', '手动'),
  'Automatique': Tr('أوتوماتيكية', 'Automatic', '自动'),
  'Autre': Tr('أخرى', 'Other', '其他'),
  // Messagerie chiffrée
  'Envoyer un message': Tr('إرسال رسالة', 'Send a message', '发送消息'),
  'Voir les messages reçus': Tr('عرض الرسائل الواردة', 'See received messages', '查看收到的消息'),
  "Le vendeur doit ouvrir l'application une fois pour activer la messagerie chiffrée.": Tr(
      'يجب أن يفتح البائع التطبيق مرة واحدة لتفعيل المراسلة المشفرة.',
      'The seller must open the app once to activate encrypted messaging.',
      '卖家需打开一次应用以启用加密消息。'),
  'Fichier trop lourd (25 Mo au maximum).': Tr(
      'الملف كبير جدًا (25 ميغابايت كحد أقصى).',
      'File too large (25 MB maximum).',
      '文件过大（最大25MB）。'),
  'Message trop long (2 000 caractères au maximum).': Tr(
      'الرسالة طويلة جدًا (2000 حرف كحد أقصى).',
      'Message too long (2,000 characters maximum).',
      '消息过长（最多2000字）。'),
  'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.': Tr(
      'تعذر الإرسال حاليًا. تحقق من اتصالك ثم أعد المحاولة.',
      'Cannot send right now. Check your connection and try again.',
      '暂时无法发送，请检查网络后重试。'),
  'Message vocal': Tr('رسالة صوتية', 'Voice message', '语音消息'),
  'Position partagée': Tr('موقع تمت مشاركته', 'Shared location', '共享位置'),
  'Message': Tr('رسالة', 'Message', '消息'),
  'Connecte-toi pour écrire aux vendeurs et recevoir les messages des acheteurs.': Tr(
      'سجّل الدخول لمراسلة البائعين واستقبال رسائل المشترين.',
      'Sign in to write to sellers and receive messages from buyers.',
      '登录后即可联系卖家并接收买家消息。'),
  'Messagerie indisponible pour le moment.': Tr(
      'المراسلة غير متاحة حاليًا.', 'Messaging unavailable right now.', '消息功能暂不可用。'),
  'Vérifie ta connexion puis réessaie.': Tr(
      'تحقق من اتصالك ثم أعد المحاولة.', 'Check your connection and try again.', '请检查网络后重试。'),
  'Aucune conversation. Ouvre une annonce et touche « Envoyer un message ».': Tr(
      'لا توجد محادثات. افتح إعلانًا ثم المس « إرسال رسالة ».',
      'No conversations. Open a listing and tap "Send a message".',
      '暂无对话。打开广告并点击“发送消息”。'),
  'Nouvelle conversation': Tr('محادثة جديدة', 'New conversation', '新对话'),
  'Message chiffré': Tr('رسالة مشفرة', 'Encrypted message', '加密消息'),
  'Utilisateur': Tr('مستخدم', 'User', '用户'),
  'Acheteur': Tr('المشتري', 'Buyer', '买家'),
  'Messages, photos, vidéos, vocaux et positions sont chiffrés de bout en bout. Personne en dehors de cette conversation, pas même CarAudit365, ne peut les lire.': Tr(
      'الرسائل والصور والفيديوهات والرسائل الصوتية والمواقع مشفرة من طرف إلى طرف. لا يمكن لأحد خارج هذه المحادثة، ولا حتى CarAudit365، قراءتها.',
      'Messages, photos, videos, voice notes and locations are end-to-end encrypted. No one outside this conversation, not even CarAudit365, can read them.',
      '消息、照片、视频、语音和位置均为端到端加密。对话之外的任何人（包括CarAudit365）都无法读取。'),
  'Partager ma position ?': Tr('مشاركة موقعي؟', 'Share my location?', '分享我的位置？'),
  'Ta position actuelle sera envoyée, chiffrée, à ton interlocuteur uniquement. Pour un premier rendez-vous, préfère un lieu public.': Tr(
      'سيُرسل موقعك الحالي مشفرًا إلى محاورك فقط. في أول لقاء، فضّل مكانًا عامًا.',
      'Your current location will be sent, encrypted, to the other person only. For a first meeting, choose a public place.',
      '您的当前位置将加密发送给对方。首次见面请选择公共场所。'),
  'Position indisponible. Active la localisation.': Tr(
      'الموقع غير متاح. فعّل تحديد الموقع.', 'Location unavailable. Turn on location.', '无法获取位置，请开启定位。'),
  'Annuler': Tr('إلغاء', 'Cancel', '取消'),
  'Prendre une photo': Tr('التقاط صورة', 'Take a photo', '拍照'),
  'Photo de la galerie': Tr('صورة من المعرض', 'Photo from gallery', '从相册选择'),
  'Vidéo (2 min max.)': Tr('فيديو (دقيقتان كحد أقصى)', 'Video (2 min max.)', '视频（最长2分钟）'),
  'Ma position': Tr('موقعي', 'My location', '我的位置'),
  'Micro indisponible. Autorise le micro pour CarAudit365.': Tr(
      'الميكروفون غير متاح. اسمح لـ CarAudit365 باستعمال الميكروفون.',
      'Microphone unavailable. Allow the microphone for CarAudit365.',
      '麦克风不可用，请允许CarAudit365使用麦克风。'),
  'Enregistrement…': Tr('جارٍ التسجيل…', 'Recording…', '录音中…'),
  'Chiffrement de bout en bout': Tr('التشفير من طرف إلى طرف', 'End-to-end encryption', '端到端加密'),
  "Compare ce code de sécurité avec celui affiché sur le téléphone de ton interlocuteur. S'ils sont identiques, personne ne peut lire vos échanges.": Tr(
      'قارن رمز الأمان هذا بالرمز الظاهر على هاتف محاورك. إذا كانا متطابقين، فلا أحد يستطيع قراءة محادثتكما.',
      "Compare this security code with the one shown on the other person's phone. If they match, no one can read your exchanges.",
      '将此安全码与对方手机上显示的进行比对。若一致，则无人能读取你们的对话。'),
  'Conseil de sécurité': Tr('نصيحة أمان', 'Safety tip', '安全提示'),
  "Ne verse jamais d'acompte avant d'avoir vu le véhicule, ses papiers et son rapport CarAudit365. Rencontre le vendeur dans un lieu public.": Tr(
      'لا تدفع أي عربون قبل رؤية السيارة ووثائقها وتقرير CarAudit365. التقِ بالبائع في مكان عام.',
      'Never pay a deposit before seeing the vehicle, its papers and its CarAudit365 report. Meet the seller in a public place.',
      '在看到车辆、证件及CarAudit365报告之前，切勿支付定金。请在公共场所与卖家见面。'),
  'Joindre': Tr('إرفاق', 'Attach', '附件'),
  'Envoyer': Tr('إرسال', 'Send', '发送'),
  'Message illisible sur cet appareil': Tr(
      'رسالة غير قابلة للقراءة على هذا الجهاز', 'Message unreadable on this device', '此设备无法读取该消息'),
  'Ouvrir dans Maps': Tr('فتح في الخرائط', 'Open in Maps', '在地图中打开'),
  'Connecte-toi pour déposer une annonce : ton compte Marketplace reçoit les messages des acheteurs et suit la vérification.': Tr(
      'سجّل الدخول لنشر إعلان: يستقبل حسابك في السوق رسائل المشترين ويتابع الفحص.',
      'Sign in to post a listing: your Marketplace account receives buyers\' messages and tracks verification.',
      '登录后即可发布广告：您的商城账户将接收买家消息并跟踪验证进度。'),
  "Téléphone (facultatif, affiché sur l'annonce)": Tr(
      'الهاتف (اختياري، يظهر في الإعلان)', 'Phone (optional, shown on the listing)', '电话（可选，显示在广告上）'),
  'Annonce introuvable ou retirée.': Tr('الإعلان غير موجود أو تم سحبه.',
      'Listing not found or removed.', '广告不存在或已下架。'),
};
