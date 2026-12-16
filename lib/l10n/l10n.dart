import 'package:flutter/material.dart';

import 'care_translations.dart';
import 'diag_translations.dart';
import 'guide_translations.dart';
import 'market_translations.dart';
import 'nav_translations.dart';
import 'network_translations.dart';
import 'pro_translations.dart';
import 'translations.dart';
import 'web_translations.dart';

/// Langues de l'application. Le français est la langue de référence : chaque
/// texte est écrit en français dans le code et traduit via [kTranslations].
enum AppLang {
  fr('Français', Locale('fr')),
  ar('العربية', Locale('ar')),
  en('English', Locale('en')),
  zh('中文', Locale('zh'));

  final String nativeName;
  final Locale locale;
  const AppLang(this.nativeName, this.locale);

  static AppLang of(Locale? l) =>
      AppLang.values.firstWhere((a) => a.locale.languageCode == l?.languageCode,
          orElse: () => AppLang.fr);
}

const List<Locale> kSupportedLocales = [
  Locale('fr'),
  Locale('ar'),
  Locale('en'),
  Locale('zh'),
];

/// Traduit un texte français. Les {clés} sont remplacées par [args].
String trIn(AppLang lang, String fr, [Map<String, Object>? args]) {
  var s = fr;
  if (lang != AppLang.fr) {
    final t = kTranslations[fr] ??
        kMarketTranslations[fr] ??
        kProTranslations[fr] ??
        kGuideTranslations[fr] ??
        kNetworkTranslations[fr] ??
        kNavTranslations[fr] ??
        kCareTranslations[fr] ??
        kDiagTranslations[fr] ??
        kWebTranslations[fr];
    if (t != null) {
      final v = switch (lang) {
        AppLang.ar => t.ar,
        AppLang.en => t.en,
        AppLang.zh => t.zh,
        AppLang.fr => fr,
      };
      if (v.isNotEmpty) s = v;
    }
  }
  args?.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

extension TrX on BuildContext {
  AppLang get lang => AppLang.of(Localizations.maybeLocaleOf(this));
  String tr(String fr, [Map<String, Object>? args]) => trIn(lang, fr, args);
}

/// Une traduction : arabe, anglais, chinois.
class Tr {
  final String ar;
  final String en;
  final String zh;
  const Tr(this.ar, this.en, this.zh);
}
