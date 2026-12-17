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
      ft_p: 'Vehicle verification in Algeria and Africa.', ft_c: 'Contact', ft_l: 'Links'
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
      ft_p: 'التحقق من السيارات في الجزائر وإفريقيا.', ft_c: 'اتصل بنا', ft_l: 'روابط'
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
  apply(saved || (nav === 'ar' ? 'ar' : nav === 'en' ? 'en' : 'fr'));
})();
