import 'package:flutter/material.dart';

class AppColors {
  static const primary = kYellowColor;
  static const accent = kDarkYellowColor;
  static const header = Colors.black;
  static const bodyGrey = Colors.grey;
  static final secondaryBlue = kBlueColor;
  static const secondaryRed = kRedColor;
  static const secondaryGreen = kGreenColor;
  static const canvas = Colors.white;
  static const scaffoldBackground = kScaffoldColor;
  static const buttonText = Colors.white;
  static const greyText = kSecondaryGrey;
  static const darkBackground = kDarkBackground;
}

const Color kScaffoldColor = Color(0xFFF3F4F6);
const Color kGreenColor = Color(0xFF22C55E);
const Color kOrangeColor = Color(0xFFF69120);
final Color kBlueColor = AppColors.primary.withOpacity(.04);
const Color kDarkYellowColor = Color(0xFFE0B508);
const Color kIndigoColor = Color(0xFF022964);
const Color kDarkIndigoColor = Color(0xFF222B45);
const Color kYellowColor = Color(0xFFFFD428);
// Rouge foncé franc (l'ancien #E63535 paraissait rose sur fond clair).
const Color kRedColor = Color(0xFFC62828);
const Color kBlurColor = Color(0xFF272A3F);
const Color kBorderColor = Color(0xFFD5D6E3);
const Color kSecondaryGrey = Color(0xFF828EA7);
const Color kDividerGrey = Color(0xFFF4F4F6);
const Color kDisabledIndexColor = Color(0xFFD8D8D8);
const Color kWhiteSectionColor = Color(0xFFF7F8FA);
const Color kGoogleColor = Color(0xfff2f5fa);
const Color kDarkBackground = Color(0xff191B23);
const Color kDisabledField = Color(0xFFF1F2F4);
const Color kDetailedCardGrey = Color(0xFFF7F7F7);

Color stringToColor(String? colorString) {
  if (colorString == null) return Colors.transparent;
  // Use a hash function to generate a unique integer value for the string
  int hash = 0;
  for (int i = 0; i < colorString.length; i++) {
    hash = colorString.codeUnitAt(i) + ((hash << 5) - hash);
  }

  // Generate a color using the hash value
  return Color(hash & 0x00FFFFFF).withOpacity(1.0);
}
