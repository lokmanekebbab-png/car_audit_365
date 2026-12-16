import 'l10n.dart';

/// Traductions du site web www.caraudit365.com (ar, en, zh).
const Map<String, Tr> kWebTranslations = {
  'Paiement sécurisé': Tr('دفع آمن', 'Secure payment', '安全支付'),
  "La page de paiement Chargily s'est ouverte dans un nouvel onglet. Revenez ici une fois le paiement terminé.":
      Tr(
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
};
