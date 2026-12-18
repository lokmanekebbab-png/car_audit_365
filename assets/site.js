// CarAudit365 — site vitrine : langues (fr/ar/en), thème, animations, scan.
(function () {
  var T = {
    en: {
      nav_report: 'The report', nav_features: 'Features', nav_offers: 'Pricing', nav_faq: 'FAQ', login: 'Sign in',
      hero_lbl: 'Scanner ready · Algeria', hero_h1: 'Check a car\u2019s history <b>before you buy it</b>',
      hero_sub: 'Mileage, accidents, theft, manufacturer recalls and photos: CarAudit365 brings data from several international databases into one report.',
      plate: 'DZ PLATE', ph_vin: 'VIN · 17 characters', ph_plate: 'e.g. 01750 108 25', scan_btn: 'Start the scan',
      hint_vin: 'The VIN is on the registration card (box E) or at the bottom of the windscreen.',
      hint_plate: 'Works when the owner made the car findable by its plate in CarAudit365.',
      t_sources: 'data sources', t_langs: 'languages · ar fr en zh', t_pdf: 'downloadable report',
      fl_km: 'Consistent mileage', fl_acc: '2 claims found', fl_theft: 'Not reported stolen',
      r_lbl: 'The CarAudit365 report', r_h2: 'Everything the seller won\u2019t tell you', r_p: 'A clear report, section by section, in the app or as a PDF.',
      c1: 'Mileage', c1p: 'Dated readings to spot a tampered odometer.', c2: 'Damage and accidents', c2p: 'Reported claims, damaged areas and photos when available.',
      c3: 'Theft check', c3p: 'Is the car reported stolen? Alert and report in one tap.', c4: 'Manufacturer recalls', c4p: 'Open recall campaigns for this model.',
      c5: 'Vehicle photos', c5p: 'Photos from past listings and sales to compare.', c6: 'Specifications', c6p: 'Make, model, year, engine and equipment decoded from the VIN.',
      c7: 'Service history', c7p: 'Work recorded in the CarAudit365 logbook.', c8: 'PDF report', c8p: 'Download it and share it with the seller or your mechanic.',
      see_sample: 'See a sample report \u2192', h_lbl: 'How it works', h_h2: 'Your report in 3 steps',
      s1: 'Enter the VIN or plate', s1p: 'Type it, or scan the registration card: the app reads the VIN for you.',
      s2: 'Free preview', s2p: 'Make, model, year and first checks, at no cost.', s3: 'Unlock the full report', s3p: 'Secure payment with Edahabia or CIB, full report and PDF.',
      f1_lbl: 'Maintenance logbook', f1_h2: 'Your car\u2019s health record', f1_p: 'Keep every service, invoice and photo in one place. A well-documented car sells for more.',
      f1_l1: 'Reminders: inspection, insurance, road tax, oil changes', f1_l2: 'Health score and personalised advice', f1_l3: 'Fuel consumption and spending', f1_l4: 'Scan the registration card to fill in the details',
      f2_lbl: 'AI diagnosis', f2_h2: 'A breakdown? Describe it, the AI guides you', f2_p: 'Text, photos or engine sound: CarAudit365 suggests likely causes and what to have checked, to show your mechanic.',
      f2_l1: 'Clear urgency level: drive, slow down or stop', f2_l2: 'Causes ranked from most to least likely', f2_l3: 'Result as a PDF or sent to your mechanic on WhatsApp',
      f3_lbl: 'Marketplace', f3_h2: 'Buy and sell with confidence', f3_p: 'Cars, parts and accessories, with a \u201cVerified\u201d badge when the car has its CarAudit365 report.',
      f3_l1: 'Listings from individuals and verified professionals', f3_l2: 'Reels, stories and built-in messaging', f3_l3: 'On-platform payment for parts',
      sec_lbl: 'Safety', sec_h2: 'Always with you on the road', sec1: 'SOS alert', sec1p: 'After an impact, your emergency contact receives your location.',
      sec2: 'Report an incident', sec2p: 'Theft, accident or other: call 17, 1548, 1055 or 14 in one tap.', sec3: 'Insurance', sec3p: 'Direct access to official insurers.',
      sec4: '4 languages', sec4p: 'Arabic, French, English and Chinese, in light or dark mode.',
      o_lbl: 'Pricing · Edahabia / CIB', o_h2: 'Simple prices, no subscription', o_p: 'Buy credits and use them whenever you like: 1 credit = 1 full report.',
      o_rep1: 'report', o_rep: 'reports', o_each: 'report', o_secure: 'Secure payment by Chargily',
      dl_lbl: 'Mobile app', dl_h2: 'CarAudit365 in your pocket', dl_p: 'Scan the registration card, track maintenance, get reminders and SOS alerts: it\u2019s all in the app.',
      dl_web: 'Use the web version', dl_play: 'Coming soon on Google Play', q_h2: 'Frequently asked questions',
      q1: 'What is a VIN?', a1: 'It is the 17-character chassis number, unique to each vehicle. It is on the registration card (box E), at the bottom of the windscreen and on the door pillar.',
      q2: 'Where does the data come from?', a2: 'CarAudit365 automatically queries several international databases (VIN decoding, history, photos, recalls) and the CarAudit365 database fed by maintenance logbooks. We never invent data: missing information is shown as such.',
      q3: 'Can I search with an Algerian plate?', a3: 'Yes, when the owner made the car findable by its plate in CarAudit365. Otherwise, VIN search remains the most reliable.',
      q4: 'How do I pay?', a4: 'With an Edahabia or CIB card, through Chargily Pay. Credits never expire and are non-refundable.',
      q5: 'Is my data protected?', a5: 'Yes. No owner name is ever shown, in line with Algerian law 18-07 on personal data protection.',
      ft_p: 'Vehicle verification in Algeria and Africa.', ft_c: 'Contact', ft_l: 'Links', dev_by: 'Developed by SARL ELEGANCE EVENTS'
    },
    ar: {
      nav_report: 'التقرير', nav_features: 'الميزات', nav_offers: 'العروض', nav_faq: 'الأسئلة', login: 'تسجيل الدخول',
      hero_lbl: 'الماسح جاهز · الجزائر', hero_h1: 'تحقّق من تاريخ السيارة <b>قبل شرائها</b>',
      hero_sub: 'العداد، الحوادث، السرقة، استدعاءات الشركة المصنّعة والصور: يجمع CarAudit365 بيانات عدة قواعد دولية في تقرير واحد.',
      plate: 'لوحة DZ', ph_vin: 'رقم الهيكل · 17 خانة', ph_plate: 'مثال: 01750 108 25', scan_btn: 'ابدأ الفحص',
      hint_vin: 'رقم الهيكل موجود في البطاقة الرمادية (الخانة E) أو أسفل الزجاج الأمامي.',
      hint_plate: 'يعمل عندما يجعل المالك سيارته قابلة للبحث بلوحتها في CarAudit365.',
      t_sources: 'مصادر بيانات', t_langs: 'لغات · ar fr en zh', t_pdf: 'تقرير قابل للتحميل',
      fl_km: 'عداد متناسق', fl_acc: 'تم العثور على حادثين', fl_theft: 'غير مُبلّغ عنها كمسروقة',
      r_lbl: 'تقرير CarAudit365', r_h2: 'كل ما لا يخبرك به البائع', r_p: 'تقرير واضح، قسماً بقسم، في التطبيق أو بصيغة PDF.',
      c1: 'العداد', c1p: 'قراءات مؤرخة لكشف العداد المُتلاعب به.', c2: 'الأضرار والحوادث', c2p: 'الحوادث المصرّح بها، المناطق المتضررة والصور إن وُجدت.',
      c3: 'فحص السرقة', c3p: 'هل السيارة مُبلّغ عنها كمسروقة؟ تنبيه وبلاغ بلمسة واحدة.', c4: 'استدعاءات المصنّع', c4p: 'حملات الاستدعاء المفتوحة لهذا الطراز.',
      c5: 'صور السيارة', c5p: 'صور من إعلانات ومبيعات سابقة للمقارنة.', c6: 'المواصفات', c6p: 'العلامة، الطراز، السنة، المحرك والتجهيزات من رقم الهيكل.',
      c7: 'سجل الصيانة', c7p: 'التدخلات المسجّلة في دفتر CarAudit365.', c8: 'تقرير PDF', c8p: 'حمّله وشاركه مع البائع أو الميكانيكي.',
      see_sample: 'شاهد مثال تقرير ←', h_lbl: 'كيف يعمل', h_h2: 'تقريرك في 3 خطوات',
      s1: 'أدخل رقم الهيكل أو اللوحة', s1p: 'اكتبه أو امسح البطاقة الرمادية: التطبيق يقرأ الرقم بدلاً منك.',
      s2: 'معاينة مجانية', s2p: 'العلامة، الطراز، السنة وأولى الفحوصات، دون دفع.', s3: 'افتح التقرير الكامل', s3p: 'دفع آمن بالذهبية أو CIB، تقرير كامل وملف PDF.',
      f1_lbl: 'دفتر الصيانة', f1_h2: 'الدفتر الصحي لسيارتك', f1_p: 'احتفظ بكل التدخلات والفواتير والصور في مكان واحد. السيارة المتابَعة جيداً تُباع بسعر أفضل.',
      f1_l1: 'المواعيد: المراقبة التقنية، التأمين، القسيمة، تغيير الزيت', f1_l2: 'مؤشر صحة ونصائح مخصّصة', f1_l3: 'متابعة الاستهلاك والمصاريف', f1_l4: 'مسح البطاقة الرمادية لملء البطاقة',
      f2_lbl: 'التشخيص بالذكاء الاصطناعي', f2_h2: 'عطل؟ صِفه والذكاء الاصطناعي يوجّهك', f2_p: 'نص أو صور أو صوت المحرك: يقترح CarAudit365 الأسباب المحتملة وما يجب فحصه لتريه للميكانيكي.',
      f2_l1: 'درجة استعجال واضحة: واصل، خفّف أو توقّف', f2_l2: 'أسباب مرتبة من الأكثر إلى الأقل احتمالاً', f2_l3: 'النتيجة بصيغة PDF أو عبر واتساب للميكانيكي',
      f3_lbl: 'السوق', f3_h2: 'اشترِ وبِع بثقة', f3_p: 'سيارات، قطع غيار وإكسسوارات، مع شارة «موثّق» عندما يكون للسيارة تقرير CarAudit365.',
      f3_l1: 'إعلانات أفراد ومحترفين موثّقين', f3_l2: 'ريلز، قصص ومراسلة مدمجة', f3_l3: 'الدفع عبر المنصة لقطع الغيار',
      sec_lbl: 'الأمان', sec_h2: 'معك دائماً على الطريق', sec1: 'تنبيه SOS', sec1p: 'بعد صدمة، يتلقى جهة اتصال الطوارئ موقعك.',
      sec2: 'الإبلاغ عن حادث', sec2p: 'سرقة أو حادث أو غيره: 17، 1548، 1055 أو 14 بلمسة.', sec3: 'التأمين', sec3p: 'وصول مباشر إلى شركات التأمين الرسمية.',
      sec4: '4 لغات', sec4p: 'العربية، الفرنسية، الإنجليزية والصينية، بالوضع الفاتح أو الداكن.',
      o_lbl: 'العروض · الذهبية / CIB', o_h2: 'أسعار بسيطة دون اشتراك', o_p: 'اشترِ رصيداً واستعمله متى شئت: 1 رصيد = تقرير كامل.',
      o_rep1: 'تقرير', o_rep: 'تقارير', o_each: 'تقرير', o_secure: 'دفع آمن عبر Chargily',
      dl_lbl: 'تطبيق الهاتف', dl_h2: 'CarAudit365 في جيبك', dl_p: 'امسح البطاقة الرمادية، تابع الصيانة، استقبل المواعيد وتنبيه SOS: كل شيء في التطبيق.',
      dl_web: 'استعمل نسخة الويب', dl_play: 'قريباً على Google Play', q_h2: 'أسئلة شائعة',
      q1: 'ما هو رقم الهيكل (VIN)؟', a1: 'هو رقم الشاسيه المكوّن من 17 خانة، فريد لكل سيارة. تجده في البطاقة الرمادية (الخانة E)، أسفل الزجاج الأمامي وعلى إطار الباب.',
      q2: 'من أين تأتي البيانات؟', a2: 'يستعلم CarAudit365 تلقائياً عدة قواعد دولية (فك رقم الهيكل، التاريخ، الصور، الاستدعاءات) وقاعدة CarAudit365 التي تغذّيها دفاتر الصيانة. لا نخترع أي معلومة: المعلومة الغائبة تُذكر كذلك.',
      q3: 'هل يمكنني البحث بلوحة جزائرية؟', a3: 'نعم، عندما يجعل المالك سيارته قابلة للبحث بلوحتها في CarAudit365. وإلا يبقى البحث برقم الهيكل الأكثر موثوقية.',
      q4: 'كيف أدفع؟', a4: 'ببطاقة الذهبية أو CIB عبر Chargily Pay. الرصيد لا تنتهي صلاحيته وغير قابل للاسترداد.',
      q5: 'هل بياناتي محمية؟', a5: 'نعم. لا يُعرض أي اسم مالك، وفقاً للقانون 18-07 المتعلق بحماية المعطيات الشخصية.',
      ft_p: 'التحقق من السيارات في الجزائر وإفريقيا.', ft_c: 'اتصل بنا', ft_l: 'روابط', dev_by: 'تم التطوير بواسطة SARL ELEGANCE EVENTS'
    },
    zh: {
      nav_report: '报告', nav_features: '功能', nav_offers: '价格', nav_faq: '常见问题', login: '登录',
      hero_lbl: '扫描就绪 · 阿尔及利亚', hero_h1: '<b>购车前</b>查询车辆历史',
      hero_sub: '里程、事故、盗抢、厂家召回和照片：CarAudit365 将多个国际数据库的数据汇集成一份报告。',
      plate: 'DZ 车牌', ph_vin: 'VIN · 17 位字符', ph_plate: '例如 01750 108 25', scan_btn: '开始扫描',
      hint_vin: 'VIN 位于行驶证（E 栏）或前挡风玻璃下方。',
      hint_plate: '车主在 CarAudit365 中允许通过车牌查找其车辆时可用。',
      t_sources: '数据来源', t_langs: '种语言 · ar fr en zh', t_pdf: '可下载报告',
      fl_km: '里程一致', fl_acc: '发现 2 起事故', fl_theft: '未登记被盗',
      r_lbl: 'CarAudit365 报告', r_h2: '卖家不会告诉你的一切', r_p: '清晰的分项报告，可在应用中查看或下载 PDF。',
      c1: '里程', c1p: '带日期的里程记录，识别被篡改的里程表。', c2: '损伤与事故', c2p: '已申报的事故、受损部位及现有照片。',
      c3: '盗抢查询', c3p: '车辆是否登记被盗？一键提醒和举报。', c4: '厂家召回', c4p: '该车型尚未完成的召回活动。',
      c5: '车辆照片', c5p: '来自以往广告和销售记录的照片，便于对比。', c6: '技术参数', c6p: '由 VIN 解码的品牌、型号、年份、发动机和配置。',
      c7: '保养记录', c7p: 'CarAudit365 保养手册中登记的维修保养。', c8: 'PDF 报告', c8p: '下载并分享给卖家或你的修理师。',
      see_sample: '查看报告示例 \u2192', h_lbl: '使用方法', h_h2: '3 步获取报告',
      s1: '输入 VIN 或车牌', s1p: '手动输入，或扫描行驶证：应用会自动读取 VIN。',
      s2: '免费预览', s2p: '品牌、型号、年份和初步检查，免费查看。', s3: '解锁完整报告', s3p: '使用 Edahabia 或 CIB 安全支付，获取完整报告和 PDF。',
      f1_lbl: '保养手册', f1_h2: '你爱车的健康档案', f1_p: '把每次保养、发票和照片集中保存。保养记录完整的车卖得更好。',
      f1_l1: '提醒：年检、保险、车船税、换机油', f1_l2: '健康评分和个性化建议', f1_l3: '油耗与费用统计', f1_l4: '扫描行驶证自动填写车辆信息',
      f2_lbl: 'AI 诊断', f2_h2: '车出故障？描述一下，AI 帮你分析', f2_p: '文字、照片或发动机声音：CarAudit365 给出可能原因和检查建议，方便你给修理师看。',
      f2_l1: '明确的紧急程度：继续行驶、减速或停车', f2_l2: '按可能性从高到低排列原因', f2_l3: '结果可导出 PDF 或通过 WhatsApp 发给修理师',
      f3_lbl: '交易市场', f3_h2: '放心买卖', f3_p: '汽车、配件和用品；车辆拥有 CarAudit365 报告时显示「已验证」标志。',
      f3_l1: '个人和认证商家的广告', f3_l2: '短视频、快拍和内置聊天', f3_l3: '配件可在平台内付款',
      sec_lbl: '安全', sec_h2: '一路随行', sec1: 'SOS 警报', sec1p: '发生撞击后，你的紧急联系人会收到你的位置。',
      sec2: '报告事件', sec2p: '盗抢、事故或其他：一键拨打 17、1548、1055 或 14。', sec3: '保险', sec3p: '直达官方保险公司。',
      sec4: '4 种语言', sec4p: '阿拉伯语、法语、英语和中文，支持浅色和深色模式。',
      o_lbl: '价格 · Edahabia / CIB', o_h2: '价格简单，无需订阅', o_p: '购买点数，随时使用：1 点 = 1 份完整报告。',
      o_rep1: '份报告', o_rep: '份报告', o_each: '份', o_secure: '由 Chargily 提供安全支付',
      dl_lbl: '手机应用', dl_h2: 'CarAudit365 随身带', dl_p: '扫描行驶证、跟踪保养、接收提醒和 SOS 警报：一切尽在应用中。',
      dl_web: '使用网页版', dl_play: '即将登陆 Google Play', q_h2: '常见问题',
      q1: '什么是 VIN？', a1: 'VIN 是 17 位车架号，每辆车唯一。它位于行驶证（E 栏）、前挡风玻璃下方和车门立柱上。',
      q2: '数据从哪里来？', a2: 'CarAudit365 自动查询多个国际数据库（VIN 解码、历史、照片、召回）以及由保养手册汇集的 CarAudit365 数据库。我们从不编造数据：缺失的信息会如实标明。',
      q3: '可以用阿尔及利亚车牌查询吗？', a3: '可以，前提是车主在 CarAudit365 中允许通过车牌查找其车辆。否则，VIN 查询仍是最可靠的方式。',
      q4: '如何付款？', a4: '通过 Chargily Pay 使用 Edahabia 或 CIB 卡付款。点数永不过期，且不可退款。',
      q5: '我的数据受保护吗？', a5: '是的。根据阿尔及利亚关于个人数据保护的第 18-07 号法律，绝不显示车主姓名。',
      ft_p: '阿尔及利亚和非洲的车辆查询服务。', ft_c: '联系我们', ft_l: '链接', dev_by: '由 SARL ELEGANCE EVENTS 开发'
    }
  };
  var FR = {}, root = document.documentElement;
  document.querySelectorAll('[data-i]').forEach(function (el) {
    var k = el.dataset.i; if (!(k in FR)) FR[k] = el.innerHTML;
  });
  document.querySelectorAll('[data-ph]').forEach(function (el) { FR[el.dataset.ph] = el.placeholder; });
  FR.ph_plate = 'ex. 01750 108 25';
  FR.hint_plate = 'Fonctionne quand le propriétaire a rendu sa voiture trouvable par sa plaque dans CarAudit365.';
  var lang = 'fr';
  function t(k) { return (T[lang] && T[lang][k]) || FR[k] || ''; }
  function apply(l) {
    lang = l; root.lang = l; root.dir = l === 'ar' ? 'rtl' : 'ltr';
    document.querySelectorAll('[data-i]').forEach(function (el) { el.innerHTML = t(el.dataset.i); });
    setMode(mode);
    try { localStorage.setItem('ca-lang', l); } catch (e) {}
    document.getElementById('lang').value = l;
  }

  // Recherche : VIN ou plaque, puis ouverture de l'application web.
  var mode = 'vin', q = document.getElementById('q'), hint = document.querySelector('.hint');
  function setMode(m) {
    mode = m;
    document.querySelectorAll('.seg button').forEach(function (b) { b.classList.toggle('on', b.dataset.mode === m); });
    q.placeholder = t(m === 'vin' ? 'ph_vin' : 'ph_plate');
    q.maxLength = m === 'vin' ? 17 : 14;
    hint.innerHTML = t(m === 'vin' ? 'hint_vin' : 'hint_plate');
  }
  document.querySelectorAll('.seg button').forEach(function (b) {
    b.addEventListener('click', function () { setMode(b.dataset.mode); q.value = ''; q.focus(); });
  });
  q.addEventListener('input', function () {
    if (mode === 'vin') q.value = q.value.toUpperCase().replace(/[^A-HJ-NPR-Z0-9]/g, '');
  });
  document.getElementById('scan').addEventListener('submit', function (e) {
    e.preventDefault();
    var v = q.value.trim();
    location.href = '/app/' + (v ? '?' + mode + '=' + encodeURIComponent(v) : '');
  });

  // Thème clair / sombre.
  document.getElementById('theme').addEventListener('click', function () {
    var n = root.dataset.theme === 'dark' ? 'light' : 'dark';
    root.dataset.theme = n; try { localStorage.setItem('ca-theme', n); } catch (e) {}
  });
  document.getElementById('lang').addEventListener('change', function (e) { apply(e.target.value); });

  // En-tête et apparition des blocs au défilement.
  var hd = document.querySelector('header');
  addEventListener('scroll', function () { hd.classList.toggle('sc', scrollY > 8); }, { passive: true });
  var io = 'IntersectionObserver' in window ? new IntersectionObserver(function (es) {
    es.forEach(function (x) { if (x.isIntersecting) { x.target.classList.add('in'); io.unobserve(x.target); } });
  }, { threshold: .12 }) : null;
  document.querySelectorAll('.rv').forEach(function (el) { io ? io.observe(el) : el.classList.add('in'); });
  document.getElementById('yr').textContent = new Date().getFullYear();

  var saved = null; try { saved = localStorage.getItem('ca-lang'); } catch (e) {}
  var nav = (navigator.language || 'fr').slice(0, 2);
  apply(saved || (nav === 'ar' || nav === 'en' || nav === 'zh' ? nav : 'fr'));
})();
