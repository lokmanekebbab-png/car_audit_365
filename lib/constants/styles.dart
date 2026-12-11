import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

class AppTheme {
  get lightPoppinsTheme => ThemeData(
        useMaterial3: true,
        cardTheme: const CardTheme(elevation: 8, shadowColor: Colors.black26),
        datePickerTheme: const DatePickerThemeData(
            surfaceTintColor: Colors.white, backgroundColor: Colors.white),
        bottomSheetTheme: const BottomSheetThemeData(
            modalElevation: 0,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white),
        dialogBackgroundColor: Colors.white,
        scaffoldBackgroundColor: AppColors.canvas,
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          color: AppColors.primary,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          splashColor: AppColors.primary,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          hintStyle: TextStyle(color: AppColors.bodyGrey),
          labelStyle: TextStyle(color: AppColors.header),
        ),
        canvasColor: AppColors.canvas,
        brightness: Brightness.light,
        iconTheme: const IconThemeData(color: Colors.black87),
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.yellow)
            .copyWith(secondary: Colors.yellow),
      );
}

const kLtrDirection = TextDirection.ltr;
const kRtlDirection = TextDirection.rtl;
