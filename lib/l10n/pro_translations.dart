import 'l10n.dart';

/// Traductions : compte professionnel, ventes de pièces, avis (ar, en, zh).
const Map<String, Tr> kProTranslations = {
  'Limite des particuliers atteinte':
      Tr('تم بلوغ حدّ الأفراد', 'Private seller limit reached', '已达个人卖家上限'),
  'Passer professionnel':
      Tr('التحويل إلى حساب مهني', 'Go professional', '升级为专业卖家'),
  'Abonnement professionnel actif jusqu\'au {date}.': Tr(
      'الاشتراك المهني نشط حتى {date}.',
      'Professional subscription active until {date}.',
      '专业订阅有效期至 {date}。'),
  'Abonnement professionnel · 30 jours': Tr('اشتراك مهني · 30 يومًا',
      'Professional subscription · 30 days', '专业订阅 · 30 天'),
  'Connecte-toi pour créer ton compte professionnel.': Tr(
      'سجّل الدخول لإنشاء حسابك المهني.',
      'Sign in to create your professional account.',
      '登录以创建专业账户。'),
  'Crée ton compte professionnel':
      Tr('أنشئ حسابك المهني', 'Create your professional account', '创建你的专业账户'),
  'Magasins de pièces et accessoires, showrooms : importe ton registre du commerce, ton NIF et ton NIS. Après validation, l\'abonnement est de {p} par mois.': Tr(
      'محلات قطع الغيار والإكسسوارات وصالات العرض: حمّل السجل التجاري ورقم التعريف الجبائي NIF ورقم التعريف الإحصائي NIS. بعد المصادقة، الاشتراك {p} شهريًا.',
      'Parts and accessories shops, showrooms: upload your trade register, NIF and NIS. Once approved, the subscription is {p} per month.',
      '配件与饰品商店、展厅：上传商业登记、NIF 和 NIS。审核通过后，订阅费为每月 {p}。'),
  'Créer mon compte professionnel':
      Tr('إنشاء حسابي المهني', 'Create my professional account', '创建我的专业账户'),
  'Documents en cours de vérification':
      Tr('الوثائق قيد التحقق', 'Documents under review', '文件审核中'),
  '{name} · demande envoyée le {date}. Tu seras activé dès que l\'équipe CarAudit365 aura vérifié ton registre du commerce, ton NIF et ton NIS.': Tr(
      '{name} · أُرسل الطلب في {date}. سيتم تفعيل حسابك بعد أن يتحقق فريق CarAudit365 من السجل التجاري وNIF وNIS.',
      '{name} · request sent on {date}. You\'ll be activated once the CarAudit365 team has checked your trade register, NIF and NIS.',
      '{name} · 申请已于 {date} 提交。CarAudit365 团队核实你的商业登记、NIF 和 NIS 后即可启用。'),
  'Voir ma demande': Tr('عرض طلبي', 'View my request', '查看我的申请'),
  'Demande refusée': Tr('الطلب مرفوض', 'Request rejected', '申请被拒绝'),
  'Un document est illisible ou ne correspond pas. Corrige ta demande puis renvoie-la.': Tr(
      'إحدى الوثائق غير مقروءة أو غير مطابقة. صحّح طلبك ثم أعد إرساله.',
      'A document is unreadable or doesn\'t match. Fix your request and send it again.',
      '有文件无法辨认或不符。请修改申请后重新提交。'),
  'Motif : {note}': Tr('السبب: {note}', 'Reason: {note}', '原因：{note}'),
  'Corriger ma demande': Tr('تصحيح طلبي', 'Fix my request', '修改我的申请'),
  'Compte validé : active ton abonnement': Tr(
      'تمت المصادقة على الحساب: فعّل اشتراكك',
      'Account approved: activate your subscription',
      '账户已通过：请开通订阅'),
  '{name} est vérifié. Active l\'abonnement professionnel ({p} / 30 jours) pour vendre sans limite.': Tr(
      'تم التحقق من {name}. فعّل الاشتراك المهني ({p} / 30 يومًا) للبيع دون حدود.',
      '{name} is verified. Activate the professional subscription ({p} / 30 days) to sell without limits.',
      '{name} 已认证。开通专业订阅（{p} / 30 天）即可无限销售。'),
  'Ton abonnement a expiré le {date}. Renouvelle-le pour vendre sans limite.': Tr(
      'انتهى اشتراكك في {date}. جدّده للبيع دون حدود.',
      'Your subscription expired on {date}. Renew it to sell without limits.',
      '你的订阅已于 {date} 到期。续订即可无限销售。'),
  'Payer {p}': Tr('ادفع {p}', 'Pay {p}', '支付 {p}'),
  '{name} · professionnel vérifié': Tr('{name} · مهني موثّق',
      '{name} · verified professional', '{name} · 认证专业卖家'),
  'Abonnement actif jusqu\'au {date} ({n} jours). Annonces illimitées.': Tr(
      'الاشتراك نشط حتى {date} ({n} يومًا). إعلانات غير محدودة.',
      'Subscription active until {date} ({n} days). Unlimited listings.',
      '订阅有效期至 {date}（{n} 天）。不限刊登数量。'),
  'Prolonger de 30 jours':
      Tr('التمديد 30 يومًا', 'Extend by 30 days', '延长 30 天'),
  'Réservé aux professionnels':
      Tr('مخصص للمهنيين', 'Professionals only', '仅限专业卖家'),
  'Cet outil s\'ouvre quand ton compte professionnel est validé et ton abonnement actif.': Tr(
      'تُفتح هذه الأداة عند المصادقة على حسابك المهني وتفعيل اشتراكك.',
      'This tool opens once your professional account is approved and your subscription is active.',
      '专业账户通过审核且订阅有效后即可使用此工具。'),
  'Vendre une pièce ou un accessoire':
      Tr('بيع قطعة غيار أو إكسسوار', 'Sell a part or accessory', '出售配件或饰品'),
  'Mes ventes à expédier': Tr('مبيعاتي للشحن', 'My sales to ship', '待发货的订单'),
  'Administration : comptes professionnels': Tr(
      'الإدارة: الحسابات المهنية', 'Admin: professional accounts', '管理：专业账户'),
  'Administration : vendeurs à payer':
      Tr('الإدارة: بائعون يجب الدفع لهم', 'Admin: sellers to pay', '管理：待付款卖家'),
  'Administration : signalements':
      Tr('الإدارة: البلاغات', 'Admin: reports', '管理：举报'),
  'Commission sur les ventes de pièces':
      Tr('العمولة على مبيعات القطع', 'Commission on parts sales', '配件销售佣金'),
  'Paiement obligatoire sur CarAudit365. Commission prélevée sur le prix de l\'article, pas sur la livraison.': Tr(
      'الدفع إلزامي عبر CarAudit365. تُقتطع العمولة من سعر المنتج وليس من التوصيل.',
      'Payment through CarAudit365 is mandatory. Commission is taken on the item price, not on delivery.',
      '必须通过 CarAudit365 付款。佣金按商品价格收取，不含运费。'),
  'Voitures': Tr('السيارات', 'Cars', '汽车'),
  '1 tous les 3 mois': Tr('1 كل 3 أشهر', '1 every 3 months', '每 3 个月 1 辆'),
  'Illimité': Tr('غير محدود', 'Unlimited', '不限'),
  '10 par mois': Tr('10 شهريًا', '10 per month', '每月 10 件'),
  'Documents exigés': Tr('الوثائق المطلوبة', 'Required documents', '所需文件'),
  'Pièce d\'identité': Tr('بطاقة الهوية', 'ID card', '身份证件'),
  'RC, NIF, NIS': Tr('RC، NIF، NIS', 'RC, NIF, NIS', 'RC、NIF、NIS'),
  '{p} / mois': Tr('{p} / شهر', '{p} / month', '{p} / 月'),
  'Indique le nom commercial.':
      Tr('أدخل الاسم التجاري.', 'Enter the business name.', '请填写商号名称。'),
  'Numéro de registre du commerce invalide (ex. 24B0074622-00/25).': Tr(
      'رقم السجل التجاري غير صالح (مثال: 24B0074622-00/25).',
      'Invalid trade register number (e.g. 24B0074622-00/25).',
      '商业登记号无效（例如 24B0074622-00/25）。'),
  'NIF invalide : 15 à 20 chiffres.': Tr('NIF غير صالح: من 15 إلى 20 رقمًا.',
      'Invalid NIF: 15 to 20 digits.', 'NIF 无效：应为 15 至 20 位数字。'),
  'NIS invalide : 12 à 20 chiffres.': Tr('NIS غير صالح: من 12 إلى 20 رقمًا.',
      'Invalid NIS: 12 to 20 digits.', 'NIS 无效：应为 12 至 20 位数字。'),
  'Ajoute la photo ou le scan des 3 documents.': Tr(
      'أضف صورة أو مسحًا ضوئيًا للوثائق الثلاث.',
      'Add a photo or scan of all 3 documents.',
      '请添加 3 份文件的照片或扫描件。'),
  'Certifie que les informations sont exactes.': Tr('أكّد أن المعلومات صحيحة.',
      'Certify that the information is accurate.', '请确认信息准确无误。'),
  'Demande envoyée. Nous vérifions tes documents (24 à 48 h ouvrées).': Tr(
      'تم إرسال الطلب. نتحقق من وثائقك (24 إلى 48 ساعة عمل).',
      'Request sent. We\'re checking your documents (24 to 48 business hours).',
      '申请已提交。我们正在审核你的文件（24 至 48 个工作小时）。'),
  'Compte professionnel': Tr('الحساب المهني', 'Professional account', '专业账户'),
  'Réservé aux commerçants inscrits au registre du commerce : magasins de pièces de rechange et d\'accessoires, showrooms automobiles.': Tr(
      'مخصص للتجار المسجلين في السجل التجاري: محلات قطع الغيار والإكسسوارات وصالات عرض السيارات.',
      'For merchants listed in the trade register: spare parts and accessories shops, car showrooms.',
      '仅限已在商业登记注册的商家：配件与饰品商店、汽车展厅。'),
  'Toute modification repasse en vérification avant d\'être réactivée.': Tr(
      'أي تعديل يعود إلى التحقق قبل إعادة التفعيل.',
      'Any change goes back to review before being reactivated.',
      '任何修改都需重新审核后才能恢复启用。'),
  'Activité': Tr('النشاط', 'Business type', '业务类型'),
  'Entreprise': Tr('المؤسسة', 'Company', '企业'),
  'Nom commercial (enseigne)':
      Tr('الاسم التجاري (اللافتة)', 'Business name (trade name)', '商号名称（招牌）'),
  'N° du registre du commerce (RC)':
      Tr('رقم السجل التجاري (RC)', 'Trade register no. (RC)', '商业登记号（RC）'),
  'NIF (15 chiffres)': Tr('NIF (15 رقمًا)', 'NIF (15 digits)', 'NIF（15 位数字）'),
  'NIS (15 chiffres)': Tr('NIS (15 رقمًا)', 'NIS (15 digits)', 'NIS（15 位数字）'),
  'Adresse': Tr('العنوان', 'Address', '地址'),
  'Téléphone professionnel': Tr('الهاتف المهني', 'Business phone', '商务电话'),
  'Documents fiscaux': Tr('الوثائق الجبائية', 'Tax documents', '税务文件'),
  'Photo nette ou scan de chaque document. Ils restent privés : seule l\'équipe de vérification CarAudit365 peut les voir.': Tr(
      'صورة واضحة أو مسح ضوئي لكل وثيقة. تبقى خاصة: فريق التحقق في CarAudit365 فقط يمكنه رؤيتها.',
      'A sharp photo or scan of each document. They stay private: only the CarAudit365 review team can see them.',
      '每份文件的清晰照片或扫描件。文件保密，仅 CarAudit365 审核团队可见。'),
  'Prêt à envoyer': Tr('جاهز للإرسال', 'Ready to send', '可提交'),
  'Déjà envoyé · touche pour remplacer': Tr('أُرسل مسبقًا · المس للاستبدال',
      'Already sent · tap to replace', '已提交 · 点按以替换'),
  'Ajouter une photo ou un scan':
      Tr('إضافة صورة أو مسح ضوئي', 'Add a photo or scan', '添加照片或扫描件'),
  'Je certifie que ces informations et documents sont exacts et à jour. Je comprends que l\'abonnement professionnel ({p} / mois) est payable après validation.': Tr(
      'أشهد أن هذه المعلومات والوثائق صحيحة ومحدّثة. وأفهم أن الاشتراك المهني ({p} / شهر) يُدفع بعد المصادقة.',
      'I certify that this information and these documents are accurate and up to date. I understand the professional subscription ({p} / month) is payable after approval.',
      '我确认上述信息和文件真实且最新。我了解专业订阅（{p} / 月）需在审核通过后支付。'),
  'Comptes professionnels':
      Tr('الحسابات المهنية', 'Professional accounts', '专业账户'),
  'Aucune demande pour le moment.':
      Tr('لا توجد طلبات حاليًا.', 'No requests yet.', '暂无申请。'),
  'Demandeur': Tr('مقدّم الطلب', 'Applicant', '申请人'),
  'Téléphone': Tr('الهاتف', 'Phone', '电话'),
  'Abonnement jusqu\'au': Tr('الاشتراك حتى', 'Subscription until', '订阅至'),
  'Motif (en cas de refus)':
      Tr('السبب (في حالة الرفض)', 'Reason (if rejected)', '原因（如拒绝）'),
  'Refuser': Tr('رفض', 'Reject', '拒绝'),
  'Document illisible ou introuvable.': Tr('الوثيقة غير مقروءة أو غير موجودة.',
      'Document unreadable or not found.', '文件无法读取或不存在。'),
  'Vendeurs à payer': Tr('بائعون يجب الدفع لهم', 'Sellers to pay', '待付款卖家'),
  'Commissions encaissées : {a}':
      Tr('العمولات المحصلة: {a}', 'Commissions collected: {a}', '已收佣金：{a}'),
  'Aucun paiement en attente.':
      Tr('لا توجد مدفوعات معلّقة.', 'No pending payments.', '暂无待付款项。'),
  'À reverser': Tr('للتحويل', 'To pay out', '应付'),
  'Commission': Tr('العمولة', 'Commission', '佣金'),
  'Payé': Tr('مدفوع', 'Paid', '已付'),
  'Le vendeur est payé après la confirmation de réception par l\'acheteur. Les coordonnées de versement (CCP / RIP) sont dans la fiche privée de l\'annonce.': Tr(
      'يُدفع للبائع بعد تأكيد المشتري للاستلام. بيانات التحويل (CCP / RIP) موجودة في البطاقة الخاصة للإعلان.',
      'The seller is paid once the buyer confirms receipt. Payout details (CCP / RIP) are in the listing\'s private record.',
      '买家确认收货后向卖家付款。收款信息（CCP / RIP）在刊登的私密资料中。'),
  'Retirée': Tr('مسحوب', 'Removed', '已下架'),
  'Gérer les photos et vidéos':
      Tr('إدارة الصور والفيديوهات', 'Manage photos and videos', '管理照片和视频'),
  'Livraison': Tr('التوصيل', 'Delivery', '配送'),
  'Gratuite': Tr('مجاني', 'Free', '免费'),
  'Achat protégé par CarAudit365': Tr('شراء محمي من CarAudit365',
      'Purchase protected by CarAudit365', 'CarAudit365 保障购买'),
  'Tu paies sur la plateforme (Edahabia ou CIB). Le vendeur et toi restez anonymes jusqu\'à la confirmation du paiement : ensuite vous voyez vos coordonnées et pouvez discuter. Le vendeur est payé après ta confirmation de réception.': Tr(
      'تدفع عبر المنصة (الذهبية أو CIB). تبقى أنت والبائع مجهولين حتى تأكيد الدفع: بعدها تريان بيانات الاتصال ويمكنكما التحدث. يُدفع للبائع بعد تأكيدك للاستلام.',
      'You pay on the platform (Edahabia or CIB). You and the seller stay anonymous until payment is confirmed: then you see each other\'s contact details and can chat. The seller is paid after you confirm receipt.',
      '你在平台上付款（Edahabia 或 CIB）。付款确认前你和卖家互不知晓身份；确认后双方可看到联系方式并聊天。你确认收货后卖家才会收到货款。'),
  'Retirer l\'annonce': Tr('سحب الإعلان', 'Remove listing', '下架刊登'),
  'Acheter · {p}': Tr('شراء · {p}', 'Buy · {p}', '购买 · {p}'),
  'Article vendu': Tr('تم بيع المنتج', 'Item sold', '商品已售出'),
  'Indique ton nom et prénom.':
      Tr('أدخل اسمك ولقبك.', 'Enter your full name.', '请填写姓名。'),
  'Numéro de mobile invalide (05, 06 ou 07 + 8 chiffres).': Tr(
      'رقم الجوال غير صالح (05 أو 06 أو 07 + 8 أرقام).',
      'Invalid mobile number (05, 06 or 07 + 8 digits).',
      '手机号无效（05、06 或 07 + 8 位数字）。'),
  'Indique la commune et l\'adresse de livraison.': Tr(
      'أدخل البلدية وعنوان التوصيل.',
      'Enter the town and delivery address.',
      '请填写市镇和收货地址。'),
  'Indique l\'agence stop desk (société et commune).': Tr(
      'أدخل وكالة الاستلام stop desk (الشركة والبلدية).',
      'Enter the stop desk agency (company and town).',
      '请填写自提点（快递公司和市镇）。'),
  'Cet article a été vendu juste avant ton paiement. Tu seras remboursé intégralement.': Tr(
      'بيع هذا المنتج قبل دفعك مباشرة. سيتم تعويضك بالكامل.',
      'This item was sold just before your payment. You\'ll get a full refund.',
      '该商品在你付款前刚刚售出。你将获得全额退款。'),
  'Paiement confirmé ! Les coordonnées du vendeur sont dans « Mes achats » et tu peux lui écrire.': Tr(
      'تم تأكيد الدفع! بيانات البائع في «مشترياتي» ويمكنك مراسلته.',
      'Payment confirmed! The seller\'s details are in "My purchases" and you can message them.',
      '付款已确认！卖家联系方式在“我的购买”中，你可以给对方发消息。'),
  'Acheter': Tr('شراء', 'Buy', '购买'),
  'Mode de livraison': Tr('طريقة التوصيل', 'Delivery method', '配送方式'),
  'Livré à ton adresse.':
      Tr('يُسلَّم إلى عنوانك.', 'Delivered to your address.', '送货上门。'),
  'Tu récupères le colis dans l\'agence de ton choix.': Tr(
      'تستلم الطرد من الوكالة التي تختارها.',
      'You pick up the parcel at the agency of your choice.',
      '你在自选网点取件。'),
  'Destinataire': Tr('المستلم', 'Recipient', '收件人'),
  'Transmis au vendeur seulement après la confirmation du paiement.': Tr(
      'لا تُرسل للبائع إلا بعد تأكيد الدفع.',
      'Shared with the seller only after payment is confirmed.',
      '仅在付款确认后提供给卖家。'),
  'Nom et prénom': Tr('الاسم واللقب', 'Full name', '姓名'),
  'Téléphone mobile': Tr('الهاتف الجوال', 'Mobile phone', '手机号'),
  'Commune': Tr('البلدية', 'Town', '市镇'),
  'Adresse (rue, cité, bâtiment)': Tr('العنوان (الشارع، الحي، العمارة)',
      'Address (street, estate, building)', '地址（街道、小区、楼栋）'),
  'Agence stop desk': Tr('وكالة stop desk', 'Stop desk agency', '自提网点'),
  'Ex. Yalidine El Khroub': Tr('مثال: Yalidine الخروب',
      'E.g. Yalidine El Khroub', '例如 Yalidine El Khroub'),
  'Récapitulatif': Tr('الملخص', 'Summary', '摘要'),
  'Article': Tr('المنتج', 'Item', '商品'),
  'Total à payer': Tr('المجموع للدفع', 'Total to pay', '应付总额'),
  'Paiement sécurisé par Chargily Pay. Ton nom et ton numéro restent cachés au vendeur jusqu\'au paiement.': Tr(
      'دفع آمن عبر Chargily Pay. يبقى اسمك ورقمك مخفيين عن البائع حتى الدفع.',
      'Secure payment by Chargily Pay. Your name and number stay hidden from the seller until payment.',
      '由 Chargily Pay 安全支付。付款前你的姓名和号码对卖家保密。'),
  'Indique le nom de l\'article.':
      Tr('أدخل اسم المنتج.', 'Enter the item name.', '请填写商品名称。'),
  'Propose au moins un mode de livraison (domicile ou stop desk).': Tr(
      'اقترح طريقة توصيل واحدة على الأقل (منزل أو stop desk).',
      'Offer at least one delivery method (home or stop desk).',
      '请至少提供一种配送方式（送货上门或自提点）。'),
  'Frais de livraison : 5 000 DA au maximum.': Tr(
      'رسوم التوصيل: 5 000 دج كحد أقصى.',
      'Delivery fee: 5,000 DA maximum.',
      '运费最高 5 000 第纳尔。'),
  'Indique ton nom et un numéro de mobile valide (révélés à l\'acheteur après paiement).': Tr(
      'أدخل اسمك ورقم جوال صالحًا (يظهران للمشتري بعد الدفع).',
      'Enter your name and a valid mobile number (shown to the buyer after payment).',
      '请填写姓名和有效手机号（付款后向买家显示）。'),
  'Un particulier peut publier 10 articles par mois. Pour vendre davantage, crée un compte professionnel (commerçant inscrit au registre du commerce).': Tr(
      'يمكن للفرد نشر 10 منتجات شهريًا. لبيع المزيد، أنشئ حسابًا مهنيًا (تاجر مسجل في السجل التجاري).',
      'A private seller can list 10 items per month. To sell more, create a professional account (merchant listed in the trade register).',
      '个人卖家每月可刊登 10 件商品。如需更多，请创建专业账户（已在商业登记注册的商家）。'),
  'Publication refusée : limite atteinte ou connexion impossible. Réessaie.':
      Tr(
          'رُفض النشر: تم بلوغ الحد أو تعذّر الاتصال. أعد المحاولة.',
          'Publishing refused: limit reached or no connection. Try again.',
          '发布失败：已达上限或无法连接。请重试。'),
  'Vendre une pièce': Tr('بيع قطعة', 'Sell a part', '出售配件'),
  'Compte professionnel : annonces illimitées': Tr(
      'حساب مهني: إعلانات غير محدودة',
      'Professional account: unlimited listings',
      '专业账户：不限刊登'),
  'Particulier : {n} annonce(s) restante(s) ce mois-ci': Tr(
      'فرد: {n} إعلان(ات) متبقية هذا الشهر',
      'Private: {n} listing(s) left this month',
      '个人：本月剩余 {n} 条刊登'),
  'Limite : 10 articles par mois. Au-delà, il faut un compte professionnel.': Tr(
      'الحد: 10 منتجات شهريًا. بعدها يلزم حساب مهني.',
      'Limit: 10 items per month. Beyond that, a professional account is required.',
      '上限：每月 10 件。超出需专业账户。'),
  'Nom de l\'article': Tr('اسم المنتج', 'Item name', '商品名称'),
  'Ex. Rétroviseur gauche Clio 4':
      Tr('مثال: مرآة يسرى Clio 4', 'E.g. Clio 4 left mirror', '例如 Clio 4 左后视镜'),
  'Compatibilité (marque, modèle, années)': Tr(
      'التوافق (العلامة، الطراز، السنوات)',
      'Compatibility (make, model, years)',
      '适配（品牌、车型、年份）'),
  '6 photos et 3 vidéos au maximum. Touche un élément pour le remplacer ou le supprimer.':
      Tr(
          '6 صور و3 فيديوهات كحد أقصى. المس عنصرًا لاستبداله أو حذفه.',
          'Up to 6 photos and 3 videos. Tap an item to replace or delete it.',
          '最多 6 张照片和 3 个视频。点按某项可替换或删除。'),
  'Livraison proposée': Tr('التوصيل المقترح', 'Delivery offered', '提供的配送方式'),
  'L\'acheteur choisit au moment de l\'achat. Les frais s\'ajoutent au prix et te sont reversés.': Tr(
      'يختار المشتري عند الشراء. تُضاف الرسوم إلى السعر وتُحوَّل إليك.',
      'The buyer chooses at checkout. Fees are added to the price and paid to you.',
      '买家下单时选择。运费加在价格上并支付给你。'),
  'Frais à domicile (DA)':
      Tr('رسوم التوصيل للمنزل (دج)', 'Home delivery fee (DA)', '送货上门费用（第纳尔）'),
  'Frais stop desk (DA)':
      Tr('رسوم stop desk (دج)', 'Stop desk fee (DA)', '自提点费用（第纳尔）'),
  'Coordonnées privées': Tr('بيانات خاصة', 'Private contact details', '私密联系方式'),
  'Jamais affichées dans l\'annonce : révélées à l\'acheteur seulement après son paiement.':
      Tr(
          'لا تظهر أبدًا في الإعلان: تُكشف للمشتري فقط بعد دفعه.',
          'Never shown in the listing: revealed to the buyer only after payment.',
          '绝不显示在刊登中：仅在买家付款后向其显示。'),
  'Nom de la boutique': Tr('اسم المحل', 'Shop name', '店铺名称'),
  'CCP ou RIP pour recevoir le paiement': Tr('CCP أو RIP لاستلام المبلغ',
      'CCP or RIP to receive payment', '收款用 CCP 或 RIP'),
  'Ce que tu reçois': Tr('ما تستلمه', 'What you receive', '你将收到'),
  'Prix de vente': Tr('سعر البيع', 'Sale price', '售价'),
  'Commission CarAudit365 ({r} %)': Tr('عمولة CarAudit365 ({r} %)',
      'CarAudit365 commission ({r}%)', 'CarAudit365 佣金（{r}%）'),
  'Tu reçois (hors livraison)':
      Tr('تستلم (بدون التوصيل)', 'You receive (excl. delivery)', '你将收到（不含运费）'),
  'Paiement obligatoire sur la plateforme. Tu es payé après la confirmation de réception par l\'acheteur.': Tr(
      'الدفع إلزامي عبر المنصة. تستلم المبلغ بعد تأكيد المشتري للاستلام.',
      'Payment on the platform is mandatory. You\'re paid once the buyer confirms receipt.',
      '必须在平台付款。买家确认收货后你将收到货款。'),
  'Publier l\'annonce': Tr('نشر الإعلان', 'Publish listing', '发布刊登'),
  'Mes pièces en vente':
      Tr('قطعي المعروضة للبيع', 'My parts for sale', '我在售的配件'),
  'Aucune vente pour le moment.':
      Tr('لا توجد مبيعات حاليًا.', 'No sales yet.', '暂无销售。'),
  'Commande': Tr('الطلبية', 'Order', '订单'),
  'L\'article a été vendu juste avant ton paiement. CarAudit365 te rembourse intégralement.': Tr(
      'بيع المنتج قبل دفعك مباشرة. ستعوّضك CarAudit365 بالكامل.',
      'The item was sold just before your payment. CarAudit365 will refund you in full.',
      '该商品在你付款前刚刚售出。CarAudit365 将全额退款。'),
  'Montants': Tr('المبالغ', 'Amounts', '金额'),
  'Total payé': Tr('المجموع المدفوع', 'Total paid', '已付总额'),
  'Tu reçois': Tr('تستلم', 'You receive', '你将收到'),
  'Livrer à': Tr('التسليم إلى', 'Deliver to', '收货信息'),
  'Nom': Tr('الاسم', 'Name', '姓名'),
  'N° de suivi': Tr('رقم التتبع', 'Tracking no.', '运单号'),
  'Écrire à l\'acheteur': Tr('مراسلة المشتري', 'Message the buyer', '联系买家'),
  'Écrire au vendeur': Tr('مراسلة البائع', 'Message the seller', '联系卖家'),
  'N° de suivi du colis (facultatif)': Tr('رقم تتبع الطرد (اختياري)',
      'Parcel tracking no. (optional)', '包裹运单号（可选）'),
  'Marquer comme expédiée': Tr('تحديد كمشحونة', 'Mark as shipped', '标记为已发货'),
  'J\'ai reçu l\'article':
      Tr('استلمت المنتج', 'I\'ve received the item', '我已收到商品'),
  'Noter le vendeur': Tr('تقييم البائع', 'Rate the seller', '评价卖家'),
  'Merci ! Tu as noté ce vendeur.': Tr('شكرًا! لقد قيّمت هذا البائع.',
      'Thanks! You\'ve rated this seller.', '谢谢！你已评价该卖家。'),
  'Signaler un problème avec le vendeur': Tr('الإبلاغ عن مشكلة مع البائع',
      'Report a problem with the seller', '举报与卖家的问题'),
  'Filmer une vidéo': Tr('تصوير فيديو', 'Record a video', '拍摄视频'),
  'Vidéo trop lourde (50 Mo au maximum).': Tr(
      'الفيديو كبير جدًا (50 ميغابايت كحد أقصى).',
      'Video too large (50 MB maximum).',
      '视频过大（最大 50 MB）。'),
  'Vidéos ({n}/{m})':
      Tr('الفيديوهات ({n}/{m})', 'Videos ({n}/{m})', '视频（{n}/{m}）'),
  'Photos ({n}/{m})': Tr('الصور ({n}/{m})', 'Photos ({n}/{m})', '照片（{n}/{m}）'),
  'Mettre en photo principale':
      Tr('جعلها الصورة الرئيسية', 'Set as main photo', '设为主图'),
  'Remplacer la vidéo': Tr('استبدال الفيديو', 'Replace video', '替换视频'),
  'Remplacer la photo': Tr('استبدال الصورة', 'Replace photo', '替换照片'),
  'Principale': Tr('رئيسية', 'Main', '主图'),
  'Touche une photo ou une vidéo pour la remplacer, la supprimer ou la mettre en principale.':
      Tr(
          'المس صورة أو فيديو لاستبداله أو حذفه أو جعله رئيسيًا.',
          'Tap a photo or video to replace it, delete it or make it the main one.',
          '点按照片或视频可替换、删除或设为主图。'),
  'Vidéo indisponible pour le moment.': Tr(
      'الفيديو غير متاح حاليًا.', 'Video unavailable right now.', '视频暂时无法播放。'),
  'Pas encore d\'avis': Tr('لا توجد تقييمات بعد', 'No reviews yet', '暂无评价'),
  '{a} · {n} avis': Tr('{a} · {n} تقييم', '{a} · {n} reviews', '{a} · {n} 条评价'),
  'Avis sur le vendeur': Tr('تقييمات البائع', 'Seller reviews', '卖家评价'),
  '{n} avis d\'acheteurs vérifiés': Tr('{n} تقييم من مشترين موثّقين',
      '{n} reviews from verified buyers', '{n} 条认证买家评价'),
  'Seuls les acheteurs ayant reçu leur commande (ou échangé avec le vendeur pour une voiture) peuvent laisser un avis.': Tr(
      'فقط المشترون الذين استلموا طلبيتهم (أو تواصلوا مع البائع بخصوص سيارة) يمكنهم ترك تقييم.',
      'Only buyers who received their order (or chatted with the seller about a car) can leave a review.',
      '只有已收货的买家（或就汽车与卖家沟通过的买家）才能评价。'),
  'Merci ! Ton avis est publié.': Tr('شكرًا! تم نشر تقييمك.',
      'Thanks! Your review is published.', '谢谢！你的评价已发布。'),
  'Choisis une note de 1 à 5 étoiles.': Tr('اختر تقييمًا من 1 إلى 5 نجوم.',
      'Choose a rating from 1 to 5 stars.', '请选择 1 至 5 星评分。'),
  'Avis refusé : tu as déjà noté cet achat, ou la commande n\'est pas encore reçue.': Tr(
      'رُفض التقييم: سبق أن قيّمت هذا الشراء، أو لم تُستلم الطلبية بعد.',
      'Review refused: you\'ve already rated this purchase, or the order hasn\'t been received yet.',
      '评价失败：你已评价过此次购买，或尚未收货。'),
  'Commentaire (facultatif)':
      Tr('تعليق (اختياري)', 'Comment (optional)', '评论（可选）'),
  'Publier mon avis': Tr('نشر تقييمي', 'Publish my review', '发布评价'),
  'Signalement envoyé. L\'équipe CarAudit365 va l\'examiner.': Tr(
      'تم إرسال البلاغ. سيدرسه فريق CarAudit365.',
      'Report sent. The CarAudit365 team will review it.',
      '举报已提交。CarAudit365 团队将进行审核。'),
  'Choisis un motif.': Tr('اختر سببًا.', 'Choose a reason.', '请选择原因。'),
  'Signaler le vendeur': Tr('الإبلاغ عن البائع', 'Report the seller', '举报卖家'),
  'Explique ce qui s\'est passé':
      Tr('اشرح ما حدث', 'Explain what happened', '说明发生了什么'),
  'Envoyer le signalement': Tr('إرسال البلاغ', 'Send report', '提交举报'),
  'Signalements': Tr('البلاغات', 'Reports', '举报'),
  'Aucun signalement.': Tr('لا توجد بلاغات.', 'No reports.', '暂无举报。'),
  'Traité': Tr('تمت المعالجة', 'Handled', '已处理'),
  'Pièces de rechange et accessoires':
      Tr('قطع الغيار والإكسسوارات', 'Spare parts and accessories', '配件与饰品'),
  'Pièces et showroom':
      Tr('قطع الغيار وصالة العرض', 'Parts and showroom', '配件与展厅'),
  'Aucun compte professionnel':
      Tr('لا يوجد حساب مهني', 'No professional account', '无专业账户'),
  'Validé': Tr('مصادق عليه', 'Approved', '已通过'),
  'Registre du commerce': Tr('السجل التجاري', 'Trade register', '商业登记'),
  'NIF (numéro d\'identification fiscale)':
      Tr('NIF (رقم التعريف الجبائي)', 'NIF (tax ID number)', 'NIF（税务识别号）'),
  'NIS (numéro d\'identification statistique)': Tr('NIS (رقم التعريف الإحصائي)',
      'NIS (statistical ID number)', 'NIS（统计识别号）'),
  'Livraison à domicile': Tr('التوصيل إلى المنزل', 'Home delivery', '送货上门'),
  'Stop desk (point relais)':
      Tr('Stop desk (نقطة استلام)', 'Stop desk (pickup point)', '自提点'),
  'En attente de paiement': Tr('في انتظار الدفع', 'Awaiting payment', '待付款'),
  'Payée · à expédier': Tr('مدفوعة · للشحن', 'Paid · to ship', '已付款 · 待发货'),
  'Expédiée': Tr('مشحونة', 'Shipped', '已发货'),
  'Reçue': Tr('مستلمة', 'Received', '已收货'),
  'Remboursement en cours': Tr('التعويض جارٍ', 'Refund in progress', '退款处理中'),
  'Article non reçu': Tr('لم يتم استلام المنتج', 'Item not received', '未收到商品'),
  'Article non conforme à l\'annonce':
      Tr('المنتج غير مطابق للإعلان', 'Item not as described', '商品与描述不符'),
  'Article défectueux ou contrefait':
      Tr('منتج معيب أو مقلّد', 'Defective or counterfeit item', '商品有缺陷或为假冒'),
  'Comportement abusif ou menaces':
      Tr('سلوك مسيء أو تهديدات', 'Abusive behaviour or threats', '辱骂或威胁'),
  'Tentative d\'arnaque ou paiement hors plateforme': Tr(
      'محاولة احتيال أو دفع خارج المنصة',
      'Scam attempt or off-platform payment',
      '诈骗企图或平台外付款'),
  'Autre problème': Tr('مشكلة أخرى', 'Other problem', '其他问题'),
  'Professionnel : annonces illimitées': Tr('مهني: إعلانات غير محدودة',
      'Professional: unlimited listings', '专业卖家：不限刊登'),
  'Mes limites de particulier':
      Tr('حدودي كفرد', 'My private seller limits', '我的个人卖家额度'),
  'Voiture : 1 annonce disponible (1 tous les 3 mois).': Tr(
      'سيارة: إعلان واحد متاح (1 كل 3 أشهر).',
      'Car: 1 listing available (1 every 3 months).',
      '汽车：可刊登 1 条（每 3 个月 1 条）。'),
  'Voiture : prochaine annonce possible le {date}.': Tr(
      'سيارة: الإعلان القادم ممكن في {date}.',
      'Car: next listing possible on {date}.',
      '汽车：下次可刊登日期 {date}。'),
  'Pièces et accessoires : {n} sur 10 restantes ce mois-ci.': Tr(
      'قطع وإكسسوارات: {n} من 10 متبقية هذا الشهر.',
      'Parts and accessories: {n} of 10 left this month.',
      '配件与饰品：本月剩余 {n}/10。'),
  'Un particulier peut vendre 1 voiture tous les 3 mois. Pour vendre davantage, crée un compte professionnel (commerçant inscrit au registre du commerce).': Tr(
      'يمكن للفرد بيع سيارة واحدة كل 3 أشهر. لبيع المزيد، أنشئ حسابًا مهنيًا (تاجر مسجل في السجل التجاري).',
      'A private seller can sell 1 car every 3 months. To sell more, create a professional account (merchant listed in the trade register).',
      '个人卖家每 3 个月可出售 1 辆车。如需更多，请创建专业账户（已在商业登记注册的商家）。'),
  'Vendeur professionnel : {name}':
      Tr('بائع مهني: {name}', 'Professional seller: {name}', '专业卖家：{name}'),
  'Annonces illimitées tant que ton abonnement est actif.': Tr(
      'إعلانات غير محدودة ما دام اشتراكك نشطًا.',
      'Unlimited listings while your subscription is active.',
      '订阅有效期间不限刊登。'),
  'Un particulier peut vendre 1 voiture tous les 3 mois. Au-delà, il faut un compte professionnel.': Tr(
      'يمكن للفرد بيع سيارة واحدة كل 3 أشهر. بعدها يلزم حساب مهني.',
      'A private seller can sell 1 car every 3 months. Beyond that, a professional account is required.',
      '个人卖家每 3 个月可出售 1 辆车。超出需专业账户。'),
  'Tu as déjà déposé une voiture il y a moins de 3 mois. Prochaine annonce possible le {date}, ou passe professionnel.': Tr(
      'لقد نشرت سيارة منذ أقل من 3 أشهر. الإعلان القادم ممكن في {date}، أو انتقل إلى حساب مهني.',
      'You already listed a car less than 3 months ago. Next listing possible on {date}, or go professional.',
      '你在 3 个月内已刊登过一辆车。下次可刊登日期 {date}，或升级为专业卖家。'),
  'Je suis un professionnel (RC, NIF, NIS)': Tr('أنا مهني (RC، NIF، NIS)',
      'I\'m a professional (RC, NIF, NIS)', '我是专业卖家（RC、NIF、NIS）'),
  'Ton compte professionnel doit d\'abord être validé (documents vérifiés).': Tr(
      'يجب أولًا المصادقة على حسابك المهني (التحقق من الوثائق).',
      'Your professional account must be approved first (documents checked).',
      '你的专业账户需先通过审核（文件核实）。'),
  'Cet article vient d\'être vendu ou retiré.': Tr(
      'تم بيع هذا المنتج أو سحبه للتو.',
      'This item has just been sold or removed.',
      '该商品刚刚售出或已下架。'),
  'Ce mode de livraison n\'est pas proposé par le vendeur.': Tr(
      'طريقة التوصيل هذه غير مقترحة من البائع.',
      'The seller doesn\'t offer this delivery method.',
      '卖家未提供此配送方式。'),
  'Adresse de livraison incomplète ou numéro de téléphone invalide.': Tr(
      'عنوان التوصيل ناقص أو رقم الهاتف غير صالح.',
      'Incomplete delivery address or invalid phone number.',
      '收货地址不完整或电话号码无效。'),
  'C\'est ta propre annonce.':
      Tr('هذا إعلانك.', 'This is your own listing.', '这是你自己的刊登。'),
  'Annonces de pièces': Tr('إعلانات القطع', 'Parts listings', '配件刊登'),
  'Achat payé sur CarAudit365, livraison à domicile ou stop desk.': Tr(
      'شراء مدفوع عبر CarAudit365، توصيل للمنزل أو stop desk.',
      'Paid on CarAudit365, home delivery or stop desk.',
      '在 CarAudit365 付款，送货上门或自提。'),
  'Vendre': Tr('بيع', 'Sell', '出售'),
  'Adresse de livraison': Tr('عنوان التوصيل', 'Delivery address', '收货地址'),
  // Communauté : type de compte, invitations, discussions directes.
  'Discussion privée': Tr('محادثة خاصة', 'Private chat', '私聊'),
  'Discussion privée chiffrée':
      Tr('محادثة خاصة مشفّرة', 'Encrypted private chat', '加密私聊'),
  'Signaler cet utilisateur':
      Tr('الإبلاغ عن هذا المستخدم', 'Report this user', '举报该用户'),
  'Nouvelle discussion': Tr('محادثة جديدة', 'New chat', '新对话'),
  'Aucune conversation. Écris à un ami avec « Nouvelle discussion » ou ouvre une annonce et touche « Envoyer un message ».': Tr(
      'لا توجد محادثات. راسل صديقًا عبر «محادثة جديدة» أو افتح إعلانًا واضغط «إرسال رسالة».',
      'No conversations. Write to a friend with “New chat” or open a listing and tap “Send a message”.',
      '暂无对话。点击“新对话”给朋友发消息，或打开一条刊登并点击“发送消息”。'),
  'Quel type de compte ?':
      Tr('ما نوع الحساب؟', 'Which type of account?', '选择账户类型'),
  'Tu pourras changer plus tard dans Compte › Communauté.': Tr(
      'يمكنك التغيير لاحقًا من الحساب › المجتمع.',
      'You can change it later in Account › Community.',
      '之后可在 账户 › 社区 中更改。'),
  'Gratuit': Tr('مجاني', 'Free', '免费'),
  'Vérifier des véhicules, carnet d\'entretien, messagerie': Tr(
      'فحص المركبات، دفتر الصيانة، المراسلة',
      'Vehicle checks, maintenance logbook, messaging',
      '车辆查询、保养手册、消息'),
  'Vendre 1 voiture tous les 3 mois et 10 pièces par mois': Tr(
      'بيع سيارة واحدة كل 3 أشهر و10 قطع شهريًا',
      'Sell 1 car every 3 months and 10 parts per month',
      '每 3 个月可卖 1 辆车，每月 10 件配件'),
  'Magasins de pièces, accessoires et showrooms': Tr(
      'محلات قطع الغيار والإكسسوارات وصالات العرض',
      'Parts and accessories shops, showrooms',
      '配件与饰品商店、展厅'),
  'Registre du commerce, NIF et NIS vérifiés': Tr('سجل تجاري وNIF وNIS موثّقة',
      'Verified trade register, NIF and NIS', '已核实商业登记、NIF 和 NIS'),
  'Ventes illimitées · 5 000 DA / mois': Tr('مبيعات غير محدودة · 5000 دج / شهر',
      'Unlimited sales · 5,000 DA / month', '无限销售 · 每月 5,000 DA'),
  'Communauté': Tr('المجتمع', 'Community', '社区'),
  'Type de compte': Tr('نوع الحساب', 'Account type', '账户类型'),
  'Connecte-toi pour choisir':
      Tr('سجّل الدخول للاختيار', 'Sign in to choose', '登录后选择'),
  'À choisir': Tr('لم يُحدَّد بعد', 'Not chosen yet', '尚未选择'),
  'Inviter des amis': Tr('دعوة الأصدقاء', 'Invite friends', '邀请好友'),
  'Mon identifiant': Tr('معرّفي', 'My ID', '我的 ID'),
  'Discussions': Tr('المحادثات', 'Chats', '对话'),
  'contacts': Tr('جهات اتصال', 'contacts', '位联系人'),
  'Identifiant introuvable. Vérifie les 6 caractères.': Tr(
      'المعرّف غير موجود. تحقّق من الأحرف الستة.',
      'ID not found. Check the 6 characters.',
      '未找到该 ID，请检查 6 个字符。'),
  'C\'est ton propre identifiant.':
      Tr('هذا معرّفك أنت.', 'That\'s your own ID.', '这是你自己的 ID。'),
  'Tu as déjà utilisé un code d\'invitation.': Tr(
      'لقد استعملت رمز دعوة من قبل.',
      'You\'ve already used an invitation code.',
      '你已使用过邀请码。'),
  'Impossible pour le moment. Vérifie ta connexion puis réessaie.': Tr(
      'غير ممكن حاليًا. تحقّق من الاتصال ثم أعد المحاولة.',
      'Not possible right now. Check your connection and try again.',
      '暂时无法完成，请检查网络后重试。'),
  'Rejoins-moi sur CarAudit365 : vérification de véhicules, carnet d\'entretien et Marketplace en Algérie. Mon identifiant :': Tr(
      'انضمّ إليّ على CarAudit365: فحص المركبات، دفتر الصيانة والسوق في الجزائر. معرّفي:',
      'Join me on CarAudit365: vehicle checks, maintenance logbook and Marketplace in Algeria. My ID:',
      '来 CarAudit365 找我：阿尔及利亚的车辆查询、保养手册和交易市场。我的 ID：'),
  'Invitation copiée': Tr('تم نسخ الدعوة', 'Invitation copied', '邀请已复制'),
  'Tu es maintenant en contact avec':
      Tr('أنت الآن على تواصل مع', 'You\'re now connected with', '你已与以下用户建立联系：'),
  'Mon identifiant CarAudit365':
      Tr('معرّفي على CarAudit365', 'My CarAudit365 ID', '我的 CarAudit365 ID'),
  'Donne-le à tes amis : ils pourront t\'écrire directement, en toute confidentialité.':
      Tr(
          'أعطه لأصدقائك: سيتمكّنون من مراسلتك مباشرة وبسرية تامة.',
          'Give it to your friends: they can write to you directly and privately.',
          '把它告诉朋友：他们就能直接、私密地给你发消息。'),
  'Identifiant copié': Tr('تم نسخ المعرّف', 'ID copied', 'ID 已复制'),
  'Copier': Tr('نسخ', 'Copy', '复制'),
  'Inviter': Tr('دعوة', 'Invite', '邀请'),
  'J\'ai un code d\'invitation':
      Tr('لديّ رمز دعوة', 'I have an invitation code', '我有邀请码'),
  'Code de l\'ami': Tr('رمز الصديق', 'Friend\'s code', '好友的代码'),
  'Valider': Tr('تأكيد', 'Confirm', '确认'),
  'Mes contacts': Tr('جهات اتصالي', 'My contacts', '我的联系人'),
  'Aucun contact pour l\'instant. Invite tes amis ou saisis le code d\'un ami.':
      Tr(
          'لا توجد جهات اتصال حاليًا. ادعُ أصدقاءك أو أدخل رمز صديق.',
          'No contacts yet. Invite your friends or enter a friend\'s code.',
          '暂无联系人。邀请好友或输入好友的代码。'),
  'Vie privée': Tr('الخصوصية', 'Privacy', '隐私'),
  'Seuls ton prénom et ton identifiant sont visibles. Ton e-mail et ton téléphone ne sont jamais montrés. Les messages sont chiffrés de bout en bout.': Tr(
      'يظهر اسمك الأول ومعرّفك فقط. لا يُعرض بريدك الإلكتروني ولا هاتفك أبدًا. الرسائل مشفّرة من طرف إلى طرف.',
      'Only your first name and ID are visible. Your e-mail and phone are never shown. Messages are end-to-end encrypted.',
      '仅显示你的名字和 ID，绝不显示邮箱和电话。消息采用端到端加密。'),
  'm\'a invité': Tr('دعاني', 'invited me', '邀请了我'),
  'invité par moi': Tr('دعوتُه', 'invited by me', '由我邀请'),
  'Écrire': Tr('مراسلة', 'Write', '发消息'),
  'Identifiant d\'un utilisateur': Tr('معرّف مستخدم', 'A user\'s ID', '用户 ID'),
  'Mon compte': Tr('حسابي', 'My account', '我的账户'),
  'Un seul compte Google pour tout : le compte personnel est inclus, le professionnel s\'ajoute en plus.': Tr(
      'حساب Google واحد لكل شيء: الحساب الشخصي مُدرج، والحساب المهني يُضاف إليه.',
      'One Google account for everything: the personal account is included, professional is added on top.',
      '一个 Google 账户搞定一切：已包含个人账户，专业账户可额外添加。'),
  'Personnel': Tr('شخصي', 'Personal', '个人'),
  'Inclus · gratuit': Tr('مُدرج · مجاني', 'Included · free', '已包含 · 免费'),
  'Professionnel · actif':
      Tr('مهني · نشط', 'Professional · active', '专业 · 已启用'),
  'Ajouter le professionnel':
      Tr('إضافة الحساب المهني', 'Add professional', '添加专业账户'),
  'Garde tous les avantages du compte personnel': Tr(
      'تحتفظ بكل مزايا الحساب الشخصي',
      'Keeps all personal account benefits',
      '保留个人账户的全部权益'),
  'Connecte-toi': Tr('سجّل الدخول', 'Sign in', '请登录'),
  'Personnel + Professionnel':
      Tr('شخصي + مهني', 'Personal + Professional', '个人 + 专业'),
  'Documents reçus : active ton abonnement': Tr(
      'تم استلام الوثائق: فعّل اشتراكك',
      'Documents received: activate your subscription',
      '文件已收到：请开通订阅'),
  '{name} · paie {p} pour 30 jours et profite tout de suite des avantages pro. L\'équipe CarAudit365 vérifie ensuite ton RC, ton NIF et ton NIS.': Tr(
      '{name} · ادفع {p} مقابل 30 يومًا واستفد فورًا من المزايا المهنية. يتحقق فريق CarAudit365 بعد ذلك من السجل التجاري وNIF وNIS.',
      '{name} · pay {p} for 30 days and get pro benefits right away. The CarAudit365 team then checks your RC, NIF and NIS.',
      '{name} · 支付 {p}（30 天）即可立即享受专业权益。之后 CarAudit365 团队会核实你的 RC、NIF 和 NIS。'),
  '{name} · professionnel actif': Tr('{name} · حساب مهني نشط',
      '{name} · professional active', '{name} · 专业账户已启用'),
  'Abonnement actif jusqu\'au {date} ({n} jours). Vérification de tes documents en cours.': Tr(
      'الاشتراك نشط حتى {date} ({n} يومًا). التحقق من وثائقك جارٍ.',
      'Subscription active until {date} ({n} days). Your documents are being checked.',
      '订阅有效期至 {date}（{n} 天）。文件审核中。'),
  'Ajoute le compte professionnel':
      Tr('أضف الحساب المهني', 'Add the professional account', '添加专业账户'),
  'Même compte, avantages en plus. Magasins de pièces et accessoires, showrooms : importe ton registre du commerce, ton NIF et ton NIS, puis paie {p} par mois. Tu gardes tous les avantages du compte personnel.': Tr(
      'نفس الحساب مع مزايا إضافية. محلات قطع الغيار والإكسسوارات وصالات العرض: حمّل السجل التجاري وNIF وNIS ثم ادفع {p} شهريًا. تحتفظ بكل مزايا الحساب الشخصي.',
      'Same account, extra benefits. Parts and accessories shops, showrooms: upload your trade register, NIF and NIS, then pay {p} per month. You keep all personal account benefits.',
      '同一账户，更多权益。配件与饰品商店、展厅：上传商业登记、NIF 和 NIS，然后每月支付 {p}。个人账户的全部权益保留。'),
  'Envoie d\'abord ton registre du commerce, ton NIF et ton NIS pour activer le compte professionnel.': Tr(
      'أرسل أولًا السجل التجاري وNIF وNIS لتفعيل الحساب المهني.',
      'First send your trade register, NIF and NIS to activate the professional account.',
      '请先提交商业登记、NIF 和 NIS 以启用专业账户。'),
  'Vous êtes déjà amis.':
      Tr('أنتما صديقان بالفعل.', 'You\'re already friends.', '你们已经是好友。'),
  'Demande déjà envoyée, en attente de réponse.': Tr(
      'تم إرسال الطلب مسبقًا، في انتظار الرد.',
      'Request already sent, waiting for a reply.',
      '请求已发送，等待回复。'),
  'Vous êtes maintenant amis :':
      Tr('أصبحتما صديقين:', 'You\'re now friends:', '你们已成为好友：'),
  'Demande d\'ami envoyée à':
      Tr('تم إرسال طلب صداقة إلى', 'Friend request sent to', '好友请求已发送给'),
  'Amis': Tr('الأصدقاء', 'Friends', '好友'),
  'Donne-le à tes amis : ils pourront t\'ajouter et t\'écrire directement, en toute confidentialité.': Tr(
      'أعطه لأصدقائك: سيتمكنون من إضافتك ومراسلتك مباشرة وبسرية تامة.',
      'Give it to your friends: they can add you and write to you directly and privately.',
      '把它告诉朋友：他们就能加你为好友并私密地给你发消息。'),
  'Ajouter un ami': Tr('إضافة صديق', 'Add a friend', '添加好友'),
  'Identifiant de l\'ami': Tr('معرّف الصديق', 'Friend\'s ID', '好友 ID'),
  'Ajouter': Tr('إضافة', 'Add', '添加'),
  'Demandes reçues': Tr('الطلبات الواردة', 'Requests received', '收到的请求'),
  'Mes amis': Tr('أصدقائي', 'My friends', '我的好友'),
  'Aucun ami pour l\'instant. Invite tes amis ou ajoute-les avec leur identifiant.':
      Tr(
          'لا يوجد أصدقاء حاليًا. ادعُ أصدقاءك أو أضفهم بمعرّفهم.',
          'No friends yet. Invite your friends or add them with their ID.',
          '暂无好友。邀请朋友或用 ID 添加他们。'),
  'Demandes envoyées': Tr('الطلبات المرسلة', 'Requests sent', '已发送的请求'),
  'En attente de réponse': Tr('في انتظار الرد', 'Waiting for a reply', '等待回复'),
  'veut devenir ton ami':
      Tr('يريد أن يصبح صديقك', 'wants to be your friend', '想加你为好友'),
  'Accepter': Tr('قبول', 'Accept', '接受'),
  'Ami': Tr('صديق', 'Friend', '好友'),
  'Retirer cet ami ?': Tr('إزالة هذا الصديق؟', 'Remove this friend?', '删除该好友？'),
  'Retirer': Tr('إزالة', 'Remove', '删除'),
  'Retirer cet ami': Tr('إزالة هذا الصديق', 'Remove this friend', '删除该好友'),
  'Amis et invitations':
      Tr('الأصدقاء والدعوات', 'Friends and invitations', '好友与邀请'),
  'amis': Tr('أصدقاء', 'friends', '位好友'),
  // Appels audio / vidéo.
  'Appel illisible sur ce téléphone (clé de chiffrement changée).': Tr(
      'تعذّرت قراءة المكالمة على هذا الهاتف (تغيّر مفتاح التشفير).',
      'Call unreadable on this phone (encryption key changed).',
      '此手机无法读取该通话（加密密钥已更改）。'),
  'Appel impossible : réponse illisible.': Tr(
      'تعذّرت المكالمة: الرد غير مقروء.',
      'Call failed: unreadable answer.',
      '通话失败：无法读取应答。'),
  'Appel impossible pour le moment.': Tr('المكالمة غير ممكنة حاليًا.',
      'Calling isn\'t possible right now.', '暂时无法通话。'),
  'Ton contact doit ouvrir l\'application une fois pour activer les appels chiffrés.':
      Tr(
          'يجب أن يفتح جهة اتصالك التطبيق مرة واحدة لتفعيل المكالمات المشفّرة.',
          'Your contact must open the app once to enable encrypted calls.',
          '对方需要打开一次应用以启用加密通话。'),
  'La voix et l\'image passent chiffrées directement entre vos deux téléphones. Comparez ce code de vive voix : s\'il est identique des deux côtés, personne ne s\'est interposé.': Tr(
      'يمرّ الصوت والصورة مشفّرين مباشرة بين هاتفيكما. قارنا هذا الرمز شفهيًا: إذا كان متطابقًا لدى الطرفين، فلا أحد يتنصّت.',
      'Voice and video travel encrypted directly between your two phones. Compare this code out loud: if it matches on both sides, nobody is listening in.',
      '语音和画面在两部手机之间直接加密传输。请口头核对此代码：两边一致则说明没有人介入。'),
  'Appel manqué': Tr('مكالمة فائتة', 'Missed call', '未接来电'),
  'Appel refusé': Tr('تم رفض المكالمة', 'Call declined', '通话被拒绝'),
  'Appel terminé': Tr('انتهت المكالمة', 'Call ended', '通话结束'),
  'Appel vidéo': Tr('مكالمة فيديو', 'Video call', '视频通话'),
  'Appel vidéo entrant':
      Tr('مكالمة فيديو واردة', 'Incoming video call', '视频来电'),
  'Appel vocal': Tr('مكالمة صوتية', 'Voice call', '语音通话'),
  'Appel vocal entrant':
      Tr('مكالمة صوتية واردة', 'Incoming voice call', '语音来电'),
  'Autorise le micro et la caméra pour appeler.': Tr(
      'اسمح بالميكروفون والكاميرا لإجراء المكالمة.',
      'Allow the microphone and camera to call.',
      '请允许麦克风和摄像头以拨打电话。'),
  'Autorise le micro et la caméra pour répondre.': Tr(
      'اسمح بالميكروفون والكاميرا للرد.',
      'Allow the microphone and camera to answer.',
      '请允许麦克风和摄像头以接听。'),
  'Autorise le micro pour appeler.': Tr('اسمح بالميكروفون لإجراء المكالمة.',
      'Allow the microphone to call.', '请允许麦克风以拨打电话。'),
  'Autorise le micro pour répondre.': Tr('اسمح بالميكروفون للرد.',
      'Allow the microphone to answer.', '请允许麦克风以接听。'),
  'Caméra': Tr('الكاميرا', 'Camera', '摄像头'),
  'Chiffré de bout en bout':
      Tr('مشفّر من طرف إلى طرف', 'End-to-end encrypted', '端到端加密'),
  'Connexion perdue': Tr('انقطع الاتصال', 'Connection lost', '连接中断'),
  'Connexion sécurisée…': Tr('اتصال آمن…', 'Secure connection…', '正在建立安全连接…'),
  'Haut-parleur': Tr('مكبّر الصوت', 'Speaker', '扬声器'),
  'Micro': Tr('الميكروفون', 'Mic', '麦克风'),
  'Micro coupé': Tr('الميكروفون مكتوم', 'Muted', '已静音'),
  'Pas de réponse': Tr('لا يوجد رد', 'No answer', '无人接听'),
  'Préparation de l\'appel…':
      Tr('جارٍ تحضير المكالمة…', 'Preparing the call…', '正在准备通话…'),
  'Raccrocher': Tr('إنهاء', 'Hang up', '挂断'),
  'Retourner': Tr('تبديل', 'Flip', '翻转'),
  'Répondre': Tr('رد', 'Answer', '接听'),
  'Un appel est déjà en cours.': Tr('هناك مكالمة جارية بالفعل.',
      'A call is already in progress.', '已有通话正在进行。'),
  'Ça sonne…': Tr('يرنّ…', 'Ringing…', '正在呼叫…'),
  // Messagerie : envois groupés, PDF, émojis.
  'Document PDF': Tr('مستند PDF', 'PDF document', 'PDF 文件'),
  'Photos et vidéos de la galerie': Tr(
      'صور وفيديوهات من المعرض', 'Photos and videos from gallery', '相册中的照片和视频'),
  '10 photos et 5 vidéos maximum': Tr('10 صور و5 فيديوهات كحد أقصى',
      'Up to 10 photos and 5 videos', '最多 10 张照片和 5 个视频'),
  'Filmer une vidéo (2 min max.)': Tr('تصوير فيديو (دقيقتان كحد أقصى)',
      'Record a video (2 min max.)', '拍摄视频（最长 2 分钟）'),
  '10 photos et 5 vidéos au maximum par envoi : les premières ont été gardées.':
      Tr(
          '10 صور و5 فيديوهات كحد أقصى في كل إرسال: تم الاحتفاظ بالأولى.',
          'Up to 10 photos and 5 videos per send: the first ones were kept.',
          '每次最多发送 10 张照片和 5 个视频：已保留前几个。'),
  'Fichier illisible.': Tr('ملف غير مقروء.', 'Unreadable file.', '文件无法读取。'),
  'Seuls les fichiers PDF sont acceptés.':
      Tr('تُقبل ملفات PDF فقط.', 'Only PDF files are accepted.', '仅接受 PDF 文件。'),
  'Envoi': Tr('إرسال', 'Sending', '发送中'),
  'Émojis': Tr('الرموز التعبيرية', 'Emojis', '表情'),
  'Toucher pour ouvrir': Tr('اضغط للفتح', 'Tap to open', '点击打开'),
  'Voir mon profil public':
      Tr('عرض ملفي العام', 'View my public profile', '查看我的公开资料'),
  'Profil public': Tr('الملف العام', 'Public profile', '公开资料'),
  'Envoyer une invitation d\'amitié':
      Tr('إرسال دعوة صداقة', 'Send a friend invitation', '发送好友邀请'),
  'Vous êtes amis': Tr('أنتما صديقان', 'You are friends', '你们是好友'),
  'Accepter sa demande d\'ami':
      Tr('قبول طلب الصداقة', 'Accept friend request', '接受好友请求'),
  'Demande envoyée · Annuler':
      Tr('تم إرسال الطلب · إلغاء', 'Request sent · Cancel', '请求已发送 · 取消'),
  'Membre depuis {d}': Tr('عضو منذ {d}', 'Member since {d}', '{d} 加入'),
  'Messages chiffrés': Tr('رسائل مشفّرة', 'Encrypted messages', '加密消息'),
  'Modifier mon profil public':
      Tr('تعديل ملفي العام', 'Edit my public profile', '编辑我的公开资料'),
  'Partager mon profil': Tr('مشاركة ملفي', 'Share my profile', '分享我的资料'),
  'C\'est ce que voient les autres utilisateurs. Ton e-mail et ton téléphone ne sont jamais montrés.': Tr(
      'هذا ما يراه المستخدمون الآخرون. لا يظهر بريدك الإلكتروني ولا هاتفك أبدًا.',
      'This is what other users see. Your e-mail and phone are never shown.',
      '这是其他用户看到的内容。你的邮箱和电话永远不会显示。'),
  'Entrer en contact': Tr('التواصل', 'Get in touch', '联系'),
  'Partager mon invitation':
      Tr('مشاركة دعوتي', 'Share my invitation', '分享我的邀请'),
  'Non précisée': Tr('غير محددة', 'Not specified', '未指定'),
  'Ex. : passionné de mécanique, je vends des pièces Peugeot.': Tr(
      'مثال: شغوف بالميكانيك، أبيع قطع غيار بيجو.',
      'E.g. car enthusiast, I sell Peugeot parts.',
      '例如：热爱机械，出售标致零件。'),
  'Accessoires auto': Tr('إكسسوارات السيارات', 'Car accessories', '汽车配件'),
  'Acheteur et vendeur': Tr('مشترٍ وبائع', 'Buyer and seller', '买家和卖家'),
  'Activité professionnelle': Tr('النشاط المهني', 'Business activity', '经营活动'),
  'Anglais': Tr('الإنجليزية', 'English', '英语'),
  'Arabe': Tr('العربية', 'Arabic', '阿拉伯语'),
  'Auto-école': Tr('مدرسة تعليم السياقة', 'Driving school', '驾校'),
  'Autre marque': Tr('علامة أخرى', 'Other brand', '其他品牌'),
  'Carrosserie / peinture':
      Tr('هيكل السيارة / طلاء', 'Bodywork / paint', '钣金 / 喷漆'),
  'Concessionnaire / showroom':
      Tr('وكيل / معرض سيارات', 'Dealer / showroom', '经销商 / 展厅'),
  'Darija': Tr('الدارجة', 'Darija (Algerian Arabic)', '阿尔及利亚方言'),
  'Dépannage / remorquage':
      Tr('إصلاح طارئ / قطر', 'Breakdown / towing', '道路救援 / 拖车'),
  'Ex. : El Khroub': Tr('مثال: الخروب', 'E.g. El Khroub', '例如：El Khroub'),
  'Ex. : mécanicien, enseignant, commerçant': Tr('مثال: ميكانيكي، أستاذ، تاجر',
      'E.g. mechanic, teacher, shopkeeper', '例如：机修工、教师、商人'),
  'Français': Tr('الفرنسية', 'French', '法语'),
  'Garage / mécanique': Tr('ورشة / ميكانيك', 'Garage / mechanics', '修车厂 / 机修'),
  'Je vends en tant que': Tr('أبيع بصفتي', 'I sell as', '我的卖家身份'),
  'Langues parlées': Tr('اللغات المتحدث بها', 'Languages spoken', '使用语言'),
  'Lavage / esthétique auto':
      Tr('غسيل وتجميل السيارات', 'Car wash / detailing', '洗车 / 美容'),
  'Location de véhicules': Tr('كراء السيارات', 'Car rental', '汽车租赁'),
  'Métier': Tr('المهنة', 'Occupation', '职业'),
  'Obtenir le badge Professionnel vérifié': Tr('الحصول على شارة محترف موثّق',
      'Get the Verified professional badge', '获取认证专业商家徽章'),
  'Où j\'habite': Tr('أين أسكن', 'Where I live', '我的居住地'),
  'Pièces détachées': Tr('قطع الغيار', 'Spare parts', '汽车零件'),
  'Pneus et jantes': Tr('العجلات والجنوط', 'Tyres and rims', '轮胎和轮毂'),
  'Profil complété à {n} %':
      Tr('الملف مكتمل بنسبة {n}٪', 'Profile {n}% complete', '资料完成度 {n}%'),
  'Ses véhicules en vente':
      Tr('سياراته المعروضة للبيع', 'Vehicles for sale', '在售车辆'),
  'Seuls mes amis peuvent m\'écrire': Tr('أصدقائي فقط يمكنهم مراسلتي',
      'Only my friends can message me', '仅好友可以给我发消息'),
  'Sur la Marketplace, je suis':
      Tr('في السوق، أنا', 'On the Marketplace, I am', '在市场上，我是'),
  'Tamazight': Tr('الأمازيغية', 'Tamazight', '柏柏尔语'),
  'Vente de véhicules d\'occasion':
      Tr('بيع السيارات المستعملة', 'Used car sales', '二手车销售'),
  'Ville ou commune': Tr('المدينة أو البلدية', 'Town or municipality', '城市或市镇'),
  'Électricité automobile': Tr('كهرباء السيارات', 'Auto electrics', '汽车电工'),
  'Huiles et lubrifiants':
      Tr('الزيوت ومواد التشحيم', 'Oils and lubricants', '机油和润滑剂'),
  'Réside à': Tr('يقيم في', 'Lives in', '居住于'),
  'Parle': Tr('يتحدث', 'Speaks', '语言'),
  'Membre depuis': Tr('عضو منذ', 'Member since', '加入时间'),
  'Messages': Tr('الرسائل', 'Messages', '消息'),
  'Chiffrés · amis uniquement':
      Tr('مشفّرة · للأصدقاء فقط', 'Encrypted · friends only', '加密 · 仅限好友'),
  'Chiffrés de bout en bout':
      Tr('مشفّرة من طرف إلى طرف', 'End-to-end encrypted', '端到端加密'),
  'Marques de spécialité':
      Tr('العلامات المتخصص فيها', 'Specialist brands', '专营品牌'),
  'Marques préférées': Tr('العلامات المفضلة', 'Favourite brands', '喜爱的品牌'),
  'Professionnel · vérification en cours': Tr('محترف · التحقق جارٍ',
      'Professional · verification in progress', '专业商家 · 审核中'),
  'Un profil complet inspire confiance : les acheteurs et les vendeurs répondent plus vite.':
      Tr(
          'الملف الكامل يبعث على الثقة: المشترون والبائعون يردون بسرعة أكبر.',
          'A complete profile builds trust: buyers and sellers reply faster.',
          '完整的资料更值得信赖：买家和卖家回复更快。'),
  'Le badge « Professionnel vérifié » s\'affiche une fois ton registre du commerce, ton NIF et ton NIS contrôlés.': Tr(
      'تظهر شارة «محترف موثّق» بعد التحقق من سجلك التجاري ورقم التعريف الجبائي والإحصائي.',
      'The “Verified professional” badge appears once your trade register, NIF and NIS are checked.',
      '商业登记、NIF 和 NIS 审核通过后，将显示“认证专业商家”徽章。'),
  'Cette personne n\'accepte que les messages de ses amis : envoie d\'abord une invitation d\'amitié.': Tr(
      'هذا الشخص يقبل الرسائل من أصدقائه فقط: أرسل أولاً دعوة صداقة.',
      'This person only accepts messages from friends: send a friend invitation first.',
      '此用户仅接受好友消息：请先发送好友邀请。'),
  'Les autres devront d\'abord t\'envoyer une invitation d\'amitié.': Tr(
      'على الآخرين إرسال دعوة صداقة أولاً.',
      'Others will have to send you a friend invitation first.',
      '其他人需先向你发送好友邀请。'),
  '24 heures': Tr('24 ساعة', '24 hours', '24 小时'),
  'Ajouter un commentaire…': Tr('أضف تعليقًا…', 'Add a comment…', '添加评论…'),
  'Aucun Reel pour le moment. Sois le premier !': Tr(
      'لا توجد مقاطع ريلز حاليًا. كن الأول!',
      'No Reels yet. Be the first!',
      '暂无短视频。来发第一个吧！'),
  'Aucun commentaire pour l\'instant.':
      Tr('لا توجد تعليقات بعد.', 'No comments yet.', '暂无评论。'),
  'Badge « Sponsorisé », plus de vues, plus de contacts.': Tr(
      'شارة «مُموَّل»، مشاهدات أكثر، اتصالات أكثر.',
      '“Sponsored” badge, more views, more contacts.',
      '“推广”徽章，更多浏览，更多联系。'),
  'Boost': Tr('تعزيز', 'Boost', '推广'),
  'Booste-le pour qu\'il apparaisse en premier dans le fil (à partir de 200 DA).':
      Tr(
          'عزّزه ليظهر أولاً في القائمة (ابتداءً من 200 دج).',
          'Boost it to appear first in the feed (from 200 DA).',
          '推广后将在信息流中优先显示（200 第纳尔起）。'),
  'Booster': Tr('تعزيز', 'Boost', '推广'),
  'Booster ma publication': Tr('تعزيز منشوري', 'Boost my post', '推广我的发布'),
  'Booster pour plus de visibilité':
      Tr('عزّز لظهور أكبر', 'Boost for more visibility', '推广以获得更多曝光'),
  'Boosté jusqu\'au {date}':
      Tr('مُعزَّز حتى {date}', 'Boosted until {date}', '推广至 {date}'),
  'Choisir une vidéo de la galerie': Tr(
      'اختيار فيديو من المعرض', 'Choose a video from the gallery', '从相册选择视频'),
  'Commentaires': Tr('التعليقات', 'Comments', '评论'),
  'Conseils': Tr('نصائح', 'Tips', '建议'),
  'Déjà boostée : la durée choisie s\'ajoute à la fin du boost en cours.': Tr(
      'معزّز حاليًا: تُضاف المدة المختارة إلى نهاية التعزيز الجاري.',
      'Already boosted: the chosen duration is added after the current boost.',
      '已在推广：所选时长将追加到当前推广结束后。'),
  'Envoi en cours…': Tr('جارٍ الإرسال…', 'Uploading…', '正在上传…'),
  'Ex. : vidange de ma Clio 4 en 10 minutes, astuces inside.': Tr(
      'مثال: تغيير زيت كليو 4 في 10 دقائق مع نصائح.',
      'E.g. Clio 4 oil change in 10 minutes, tips inside.',
      '例如：10 分钟给 Clio 4 换机油，附技巧。'),
  'Filmer maintenant ({n} s max.)': Tr('التصوير الآن ({n} ث كحد أقصى)',
      'Record now ({n} s max.)', '立即拍摄（最长 {n} 秒）'),
  'Format vertical conseillé. {n} secondes et 50 Mo au maximum.': Tr(
      'يُنصح بالتنسيق العمودي. {n} ثانية و50 ميغابايت كحد أقصى.',
      'Vertical format recommended. {n} seconds and 50 MB max.',
      '建议竖屏。最长 {n} 秒，最大 50 MB。'),
  'Les vidéos de la communauté':
      Tr('فيديوهات المجتمع', 'Community videos', '社区视频'),
  'Légende': Tr('الوصف', 'Caption', '说明'),
  'Marque du véhicule (facultatif)':
      Tr('علامة السيارة (اختياري)', 'Vehicle brand (optional)', '车辆品牌（可选）'),
  'Masquer (modération)': Tr('إخفاء (إشراف)', 'Hide (moderation)', '隐藏（审核）'),
  'Masqué par la modération':
      Tr('مخفي من طرف الإشراف', 'Hidden by moderation', '已被审核隐藏'),
  'Mes Reels': Tr('مقاطعي', 'My Reels', '我的短视频'),
  'Nouveau Reel': Tr('ريل جديد', 'New Reel', '新短视频'),
  'Paiement sécurisé Edahabia ou CIB. Le boost démarre dès la confirmation du paiement.': Tr(
      'دفع آمن بالذهبية أو CIB. يبدأ التعزيز فور تأكيد الدفع.',
      'Secure Edahabia or CIB payment. The boost starts as soon as payment is confirmed.',
      'Edahabia 或 CIB 安全支付。付款确认后立即开始推广。'),
  'Partage tes vidéos : ta voiture, une réparation, une astuce, un road trip…':
      Tr(
          'شارك فيديوهاتك: سيارتك، إصلاح، نصيحة، رحلة…',
          'Share your videos: your car, a repair, a tip, a road trip…',
          '分享你的视频：你的车、维修、技巧、自驾游…'),
  'Pas de plaque d\'immatriculation lisible, pas de visage sans accord, pas de numéro de téléphone. Les Reels signalés sont vérifiés par l\'équipe CarAudit365.': Tr(
      'لا لوحات ترقيم مقروءة، لا وجوه دون موافقة، لا أرقام هاتف. يراجع فريق CarAudit365 المقاطع المُبلَّغ عنها.',
      'No readable number plates, no faces without consent, no phone numbers. Reported Reels are reviewed by the CarAudit365 team.',
      '不得出现可辨认的车牌、未经同意的人脸或电话号码。被举报的短视频将由 CarAudit365 团队审核。'),
  'Payer': Tr('ادفع', 'Pay', '支付'),
  'Populaire': Tr('الأكثر طلبًا', 'Popular', '热门'),
  'Professionnel abonné ? -{n} % sur tous les boosts.': Tr(
      'محترف مشترك؟ تخفيض {n}٪ على كل التعزيزات.',
      'Subscribed professional? -{n}% on all boosts.',
      '订阅专业商家？所有推广减 {n}%。'),
  'Prolonger': Tr('تمديد', 'Extend', '延长'),
  'Publier': Tr('نشر', 'Publish', '发布'),
  'Publier un Reel': Tr('نشر ريل', 'Post a Reel', '发布短视频'),
  'Reel publié !': Tr('تم نشر الريل!', 'Reel posted!', '短视频已发布！'),
  'Reels': Tr('ريلز', 'Reels', '短视频'),
  'Reels et vidéos': Tr('ريلز وفيديوهات', 'Reels and videos', '短视频'),
  'Regarde ce Reel de {n} sur CarAudit365 :': Tr(
      'شاهد هذا الريل لـ {n} على CarAudit365:',
      'Watch this Reel by {n} on CarAudit365:',
      '在 CarAudit365 观看 {n} 的短视频：'),
  'Remise professionnelle de {n} % appliquée.': Tr(
      'تم تطبيق خصم مهني بنسبة {n}٪.',
      '{n}% professional discount applied.',
      '已享受 {n}% 专业商家折扣。'),
  'Road trip': Tr('رحلة', 'Road trip', '自驾游'),
  'Règles des Reels': Tr('قواعد الريلز', 'Reels rules', '短视频规则'),
  'Ses Reels': Tr('مقاطعه', 'Reels', 'TA 的短视频'),
  'Signaler ce Reel': Tr('الإبلاغ عن هذا الريل', 'Report this Reel', '举报此短视频'),
  'Supprimer ce Reel': Tr('حذف هذا الريل', 'Delete this Reel', '删除此短视频'),
  'Ta publication est boostée jusqu\'au {date}.': Tr(
      'منشورك مُعزَّز حتى {date}.',
      'Your post is boosted until {date}.',
      '你的发布已推广至 {date}。'),
  'Thème': Tr('الموضوع', 'Topic', '主题'),
  'Tout': Tr('الكل', 'All', '全部'),
  'Tout voir': Tr('عرض الكل', 'See all', '查看全部'),
  'Voiture': Tr('سيارة', 'Car', '汽车'),
  '{n} jours': Tr('{n} أيام', '{n} days', '{n} 天'),
  '{p} / jour': Tr('{p} / يوم', '{p} / day', '{p} / 天'),
  'Ton Reel passe en premier dans le fil des Reels.': Tr(
      'يظهر الريل الخاص بك أولاً في قائمة الريلز.',
      'Your Reel shows first in the Reels feed.',
      '你的短视频将在信息流中优先显示。'),
  'Ton annonce passe en tête des résultats et de l\'accueil Marketplace.': Tr(
      'يظهر إعلانك في أعلى النتائج والصفحة الرئيسية للسوق.',
      'Your listing goes to the top of results and the Marketplace home.',
      '你的广告将置顶于搜索结果和市场首页。'),
  'Ta pièce passe en tête de la liste des pièces et accessoires.': Tr(
      'تظهر قطعتك في أعلى قائمة القطع والإكسسوارات.',
      'Your part goes to the top of the parts and accessories list.',
      '你的配件将置顶于零件与配件列表。'),
  'Vidéo trop longue ({n} secondes au maximum).': Tr(
      'الفيديو طويل جدًا ({n} ثانية كحد أقصى).',
      'Video too long ({n} seconds max).',
      '视频过长（最长 {n} 秒）。'),
  'Retirer la photo': Tr('إزالة الصورة', 'Remove photo', '移除照片'),
  'Image illisible. Choisis une photo JPEG ou PNG.': Tr(
      'صورة غير مقروءة. اختر صورة JPEG أو PNG.',
      'Unreadable image. Choose a JPEG or PNG photo.',
      '无法读取图片。请选择 JPEG 或 PNG 照片。'),
  'à l\'instant': Tr('الآن', 'just now', '刚刚'),
  'il y a {n} min': Tr('منذ {n} د', '{n} min ago', '{n} 分钟前'),
  'il y a {n} h': Tr('منذ {n} س', '{n} h ago', '{n} 小时前'),
  'Ma story': Tr('قصتي', 'My story', '我的快拍'),
  '{n} vue(s)': Tr('{n} مشاهدة', '{n} view(s)', '{n} 次查看'),
  'Supprimer cette story ?':
      Tr('حذف هذه القصة؟', 'Delete this story?', '删除此快拍？'),
  'Répondre en privé': Tr('الرد في رسالة خاصة', 'Reply privately', '私信回复'),
  'Vue par {n} personne(s)':
      Tr('شاهدها {n} شخص', 'Seen by {n} people', '{n} 人看过'),
  'Personne n\'a encore vu cette story.': Tr('لم يشاهد أحد هذه القصة بعد.',
      'Nobody has seen this story yet.', '还没有人看过此快拍。'),
  'Vidéo ({n} s max.)':
      Tr('فيديو ({n} ث كحد أقصى)', 'Video ({n} s max.)', '视频（最长 {n} 秒）'),
  'Texte': Tr('نص', 'Text', '文字'),
  'Story publiée : visible pendant 24 heures.': Tr(
      'تم نشر القصة: تظهر لمدة 24 ساعة.',
      'Story posted: visible for 24 hours.',
      '快拍已发布：24 小时内可见。'),
  'Écris quelque chose…': Tr('اكتب شيئًا…', 'Write something…', '写点什么…'),
  'Ajouter un texte (facultatif)':
      Tr('إضافة نص (اختياري)', 'Add text (optional)', '添加文字（可选）'),
  'Nouvelle story': Tr('قصة جديدة', 'New story', '新快拍'),
  'Tout le monde': Tr('الجميع', 'Everyone', '所有人'),
  'Visible par tous les utilisateurs pendant 24 h': Tr(
      'مرئية لجميع المستخدمين لمدة 24 ساعة',
      'Visible to all users for 24 hours',
      '所有用户 24 小时内可见'),
  'Appels entrants': Tr('المكالمات الواردة', 'Incoming calls', '来电'),
  'Pour que l\'écran s\'allume quand quelqu\'un t\'appelle, autorise CarAudit365 à afficher les appels en plein écran.': Tr(
      'لكي تضيء الشاشة عندما يتصل بك أحد، اسمح لـ CarAudit365 بعرض المكالمات بملء الشاشة.',
      'To wake the screen when someone calls you, allow CarAudit365 to show calls in full screen.',
      '为了在有人来电时点亮屏幕，请允许 CarAudit365 全屏显示来电。'),
  'Autoriser': Tr('السماح', 'Allow', '允许'),
  'Pays-Bas': Tr('هولندا', 'Netherlands', '荷兰'),
  'Suisse': Tr('سويسرا', 'Switzerland', '瑞士'),
  'Suède': Tr('السويد', 'Sweden', '瑞典'),
  'Norvège': Tr('النرويج', 'Norway', '挪威'),
  'Danemark': Tr('الدنمارك', 'Denmark', '丹麦'),
  'Finlande': Tr('فنلندا', 'Finland', '芬兰'),
  'Pologne': Tr('بولندا', 'Poland', '波兰'),
  'Grèce': Tr('اليونان', 'Greece', '希腊'),
  'Afrique du Sud': Tr('جنوب أفريقيا', 'South Africa', '南非'),
  'États-Unis': Tr('الولايات المتحدة', 'United States', '美国'),
  'Canada': Tr('كندا', 'Canada', '加拿大'),
  'Mexique': Tr('المكسيك', 'Mexico', '墨西哥'),
  'Brésil': Tr('البرازيل', 'Brazil', '巴西'),
  'Inde': Tr('الهند', 'India', '印度'),
  'Malaisie': Tr('ماليزيا', 'Malaysia', '马来西亚'),
  'Singapour': Tr('سنغافورة', 'Singapore', '新加坡'),
  'Australie': Tr('أستراليا', 'Australia', '澳大利亚'),
  'Nouvelle-Zélande': Tr('نيوزيلندا', 'New Zealand', '新西兰'),
  'Indique l\'État (ex. CA, TX, NSW).': Tr(
      'أدخل الولاية (مثل CA أو TX أو NSW).',
      'Enter the state (e.g. CA, TX, NSW).',
      '请填写州（如 CA、TX、NSW）。'),
  'Indique la province (ex. ON, QC).': Tr('أدخل المقاطعة (مثل ON أو QC).',
      'Enter the province (e.g. ON, QC).', '请填写省份（如 ON、QC）。'),
  'État (ex. CA, TX, NSW)': Tr('الولاية (مثل CA، TX، NSW)',
      'State (e.g. CA, TX, NSW)', '州（如 CA、TX、NSW）'),
  'Province (ex. ON, QC)':
      Tr('المقاطعة (مثل ON، QC)', 'Province (e.g. ON, QC)', '省份（如 ON、QC）'),
  'Limite de 20 recherches par plaque atteinte aujourd\'hui. Réessaie demain ou utilise le VIN.': Tr(
      'تم بلوغ حد 20 بحثًا بالترقيم اليوم. حاول غدًا أو استعمل رقم VIN.',
      'Daily limit of 20 plate searches reached. Try again tomorrow or use the VIN.',
      '今天已达到 20 次车牌查询上限。请明天再试或使用 VIN。'),
  'Connecte-toi à ton compte pour chercher par immatriculation.': Tr(
      'سجّل الدخول إلى حسابك للبحث بالترقيم.',
      'Sign in to your account to search by plate.',
      '请登录账户以按车牌查询。'),
  'Comment saisir l\'immatriculation ?':
      Tr('كيف أُدخل رقم الترقيم؟', 'How do I enter the plate?', '如何输入车牌？'),
  'Choisis le pays où la voiture est immatriculée, puis tape la plaque telle qu\'elle est écrite (ex. France HG-647-QY, Royaume-Uni HN16 OPY). Les espaces et tirets sont ignorés. Pour les États-Unis et l\'Australie, indique aussi l\'État, pour le Canada la province. Si le pays fournit le VIN, le rapport s\'ouvre directement.': Tr(
      'اختر البلد الذي سُجّلت فيه السيارة، ثم اكتب اللوحة كما هي مكتوبة (مثال: فرنسا HG-647-QY، المملكة المتحدة HN16 OPY). يتم تجاهل المسافات والشرطات. للولايات المتحدة وأستراليا أدخل الولاية أيضًا، ولكندا المقاطعة. إذا كان البلد يوفّر رقم VIN يُفتح التقرير مباشرة.',
      'Pick the country where the car is registered, then type the plate as written (e.g. France HG-647-QY, United Kingdom HN16 OPY). Spaces and dashes are ignored. For the United States and Australia also enter the state, for Canada the province. If the country provides the VIN, the report opens directly.',
      '选择车辆注册的国家，然后按原样输入车牌（例如法国 HG-647-QY，英国 HN16 OPY）。空格和横线会被忽略。美国和澳大利亚还需填写州，加拿大需填写省份。如果该国提供 VIN，报告会直接打开。'),
  'Scanne ou saisis le numéro VIN (carte grise, case E) pour obtenir le rapport. La recherche par plaque fonctionne pour les véhicules immatriculés en Europe, aux États-Unis, au Canada, en Asie et en Océanie : choisis le pays dans la liste.': Tr(
      'امسح أو أدخل رقم VIN (البطاقة الرمادية، الخانة E) للحصول على التقرير. البحث بالترقيم يعمل للسيارات المسجلة في أوروبا والولايات المتحدة وكندا وآسيا وأوقيانوسيا: اختر البلد من القائمة.',
      'Scan or enter the VIN (registration card, box E) to get the report. Plate search works for cars registered in Europe, the United States, Canada, Asia and Oceania: pick the country in the list.',
      '扫描或输入 VIN（行驶证 E 栏）以获取报告。车牌查询适用于在欧洲、美国、加拿大、亚洲和大洋洲注册的车辆：请在列表中选择国家。'),
  'Exemple': Tr('مثال', 'Example', '示例'),
  'Revenir au format du pays':
      Tr('العودة إلى صيغة البلد', 'Back to the country format', '恢复该国格式'),
  'Plaque personnalisée ou autre format ?': Tr('لوحة مخصصة أو صيغة أخرى؟',
      'Personalised plate or other format?', '个性化车牌或其他格式？'),
  'Immatriculation algérienne':
      Tr('الترقيم الجزائري', 'Algerian plate', '阿尔及利亚车牌'),
  'Aucune base publique ne relie une plaque algérienne à son VIN. Scanne le VIN de la carte grise (case E) ou du pare-brise pour obtenir le rapport complet.': Tr(
      'لا توجد قاعدة عامة تربط اللوحة الجزائرية برقم VIN. امسح رقم VIN من البطاقة الرمادية (الخانة E) أو من الزجاج الأمامي للحصول على التقرير الكامل.',
      'No public database links an Algerian plate to its VIN. Scan the VIN on the registration card (box E) or the windscreen to get the full report.',
      '没有公开数据库能将阿尔及利亚车牌与 VIN 关联。请扫描行驶证（E 栏）或挡风玻璃上的 VIN 以获取完整报告。'),
  'Rendre ma voiture trouvable par sa plaque': Tr(
      'اجعل سيارتي قابلة للبحث برقم لوحتها',
      'Make my car findable by its plate',
      '允许通过车牌找到我的车'),
  'Un acheteur qui tape ta plaque retrouve le VIN et l\'historique de la voiture. Ni ton nom ni ta plaque ne sont affichés. Tu peux décocher à tout moment.': Tr(
      'المشتري الذي يكتب رقم لوحتك يجد رقم VIN وتاريخ السيارة. لا يظهر اسمك ولا لوحتك. يمكنك إلغاء ذلك في أي وقت.',
      'A buyer who types your plate finds the car\'s VIN and history. Neither your name nor your plate is shown. You can untick it at any time.',
      '买家输入你的车牌即可找到车辆的 VIN 和历史记录。不会显示你的姓名和车牌。你可以随时取消勾选。'),
  'Jamais affichée : sert seulement à retrouver le VIN.': Tr(
      'لا تُعرض أبدًا: تُستخدم فقط لإيجاد رقم VIN.',
      'Never shown: only used to find the VIN.',
      '从不显示：仅用于查找 VIN。'),
  'Plaque pas encore dans la base CarAudit365': Tr(
      'اللوحة ليست بعد في قاعدة CarAudit365',
      'Plate not yet in the CarAudit365 database',
      '该车牌尚未收录于 CarAudit365 数据库'),
  'Le propriétaire de cette voiture ne l\'a pas encore rendue trouvable par sa plaque. Scanne le VIN de la carte grise (case E) ou du pare-brise pour obtenir le rapport complet.': Tr(
      'لم يجعل مالك هذه السيارة سيارته قابلة للبحث برقم لوحتها بعد. امسح رقم VIN من البطاقة الرمادية (الخانة E) أو من الزجاج الأمامي للحصول على التقرير الكامل.',
      'The owner of this car hasn\'t made it findable by its plate yet. Scan the VIN on the registration card (box E) or the windscreen to get the full report.',
      '该车车主尚未开启车牌查询。请扫描行驶证（E 栏）或挡风玻璃上的 VIN 以获取完整报告。'),
  'La recherche par immatriculation n\'est pas encore activée sur le serveur.':
      Tr('البحث بالترقيم غير مفعّل بعد على الخادم.',
          'Plate search is not enabled on the server yet.', '服务器尚未启用车牌查询。'),
  // Base de véhicules CarAudit365 (dossiers vérifiés)
  'Photos du sinistre ({n})':
      Tr('صور الحادث ({n})', 'Accident photos ({n})', '事故照片（{n}）'),
  'Expiration': Tr('تاريخ الانتهاء', 'Expiry', '到期'),
  '{n} entretiens enregistrés':
      Tr('{n} عمليات صيانة مسجلة', '{n} services recorded', '已记录 {n} 次保养'),
  'Prochaine vidange : {km}':
      Tr('تغيير الزيت القادم: {km}', 'Next oil change: {km}', '下次换油：{km}'),
  'Voir moins': Tr('عرض أقل', 'Show less', '收起'),
  'Voir les {n} entretiens':
      Tr('عرض {n} عمليات صيانة', 'Show all {n} services', '查看全部 {n} 次保养'),
  'Informations complémentaires':
      Tr('معلومات إضافية', 'Additional information', '补充信息'),
  'Résultat': Tr('النتيجة', 'Result', '结果'),
  'Défauts': Tr('العيوب', 'Defects', '缺陷'),
  "Historique d'entretien": Tr('سجل الصيانة', 'Service history', '保养记录'),
  'Vitesse maximale': Tr('السرعة القصوى', 'Top speed', '最高时速'),
  '0 à 100 km/h': Tr('من 0 إلى 100 كم/س', '0 to 100 km/h', '0–100 公里/小时'),
  'Couple': Tr('عزم الدوران', 'Torque', '扭矩'),
};
