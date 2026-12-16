import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Photo choisie par l'utilisateur (appareil photo ou galerie).
/// Téléphone : fichier local. Site web : adresse « blob: » du navigateur.
class PathImage extends StatelessWidget {
  final String path;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final ImageErrorWidgetBuilder? errorBuilder;

  const PathImage(this.path,
      {super.key, this.fit, this.width, this.height, this.errorBuilder});

  @override
  Widget build(BuildContext context) => kIsWeb
      ? Image.network(path,
          fit: fit, width: width, height: height, errorBuilder: errorBuilder)
      : Image.file(File(path),
          fit: fit, width: width, height: height, errorBuilder: errorBuilder);
}
