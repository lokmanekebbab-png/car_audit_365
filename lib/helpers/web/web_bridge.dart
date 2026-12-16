/// Équivalents navigateur des fonctions natives Android (site web
/// www.caraudit365.com). Sur Android/iPhone, ces fonctions ne sont jamais
/// appelées (voir kIsWeb) et la version vide ci-dessous est compilée.
export 'web_bridge_stub.dart'
    if (dart.library.js_interop) 'web_bridge_web.dart';
