import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'tokens.dart';

/// Builds the single (dark) theme of the app from [AppColors] and [AppType].
ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    surface: AppColors.black,
    onSurface: AppColors.paper,
    onSurfaceVariant: AppColors.smoke,
    surfaceContainerLowest: AppColors.black,
    surfaceContainerLow: AppColors.coal,
    surfaceContainer: AppColors.coal,
    surfaceContainerHigh: AppColors.graphite,
    surfaceContainerHighest: AppColors.graphite,
    primary: AppColors.white,
    onPrimary: AppColors.black,
    secondary: AppColors.smoke,
    onSecondary: AppColors.black,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    error: AppColors.danger,
    onError: AppColors.black,
  );

  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: AppType.family,
    scaffoldBackgroundColor: AppColors.black,
    canvasColor: AppColors.black,
    splashFactory: NoSplash.splashFactory,
    highlightColor: AppColors.graphite,
    dividerColor: AppColors.line,
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 0.5,
      space: 0.5,
    ),
    textTheme: TextTheme(
      displaySmall: AppType.day,
      headlineMedium: AppType.screen,
      headlineSmall: AppType.headline,
      titleMedium: AppType.title,
      bodyLarge: AppType.body,
      bodyMedium: AppType.preview,
      labelLarge: AppType.label,
      bodySmall: AppType.meta,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.black,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppType.title,
      systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.coal,
      ),
    ),
    iconTheme: const IconThemeData(color: AppColors.paper, size: 22),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(AppIcons.arrowLeft),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.graphite,
      hintStyle: AppType.preview.copyWith(color: AppColors.ash),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.l,
        vertical: AppSpace.m,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.ash),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.white,
      selectionColor: AppColors.highlight,
      selectionHandleColor: AppColors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        disabledBackgroundColor: AppColors.graphite,
        disabledForegroundColor: AppColors.ash,
        textStyle: AppType.label.copyWith(fontWeight: FontWeight.w600),
        minimumSize: const Size(64, 52),
        shape: controlShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.paper,
        textStyle: AppType.label,
        minimumSize: const Size(64, 44),
        side: const BorderSide(color: AppColors.line),
        shape: controlShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.paper,
        textStyle: AppType.label,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.coal,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.line,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.coal,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppType.headline,
      contentTextStyle: AppType.preview,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sheet),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.paper,
      contentTextStyle: AppType.label.copyWith(color: AppColors.black),
      actionTextColor: AppColors.black,
      behavior: SnackBarBehavior.floating,
      // Swipe left or right to dismiss.
      dismissDirection: DismissDirection.horizontal,
      shape: controlShape,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.black,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.graphite,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppType.meta.copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.paper
              : AppColors.ash,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.white
              : AppColors.ash,
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.paper,
      linearTrackColor: AppColors.graphite,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(
          backgroundColor: AppColors.black,
        ),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(
          backgroundColor: AppColors.black,
        ),
      },
    ),
  );
}
