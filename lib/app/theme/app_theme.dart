import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colours from the Obsidian Ledger design system.
abstract final class AppColors {
  static const background = Color(0xFF10131C);
  static const surfaceLowest = Color(0xFF0B0E17);
  static const surfaceLow = Color(0xFF181B25);
  static const surface = Color(0xFF1C1F29);
  static const surfaceHigh = Color(0xFF272A34);
  static const surfaceHighest = Color(0xFF32343F);

  static const onSurface = Color(0xFFE0E2EF);
  static const onSurfaceVariant = Color(0xFFC7C4D7);
  static const outline = Color(0xFF908FA0);
  static const outlineVariant = Color(0xFF464554);
  static const hairline = Color(0x14FFFFFF);

  static const primary = Color(0xFFC0C1FF);
  static const onPrimary = Color(0xFF1000A9);
  static const primaryContainer = Color(0xFF8083FF);

  /// The ambient glow behind primary buttons.
  static const indigoGlow = Color(0xFF6366F1);

  /// Money coming in: income and loan repayments.
  static const income = Color(0xFF4EDEA3);

  /// Money going out: expenses.
  static const expense = Color(0xFFFFB2B7);
  static const expenseStrong = Color(0xFFFF516A);

  /// Investments share the primary colour, as in the design.
  static const invest = primary;

  /// Money lent out.
  static const loan = Color(0xFFFFB95F);

  static const error = Color(0xFFFFB4AB);
}

/// The design's type scale, all in Inter.
///
/// Every style is built through [GoogleFonts.inter] because each weight is
/// its own font there: changing the weight of an existing style with
/// `copyWith` would fake it instead of using the real weight.
abstract final class AppText {
  static TextStyle _inter(
    double size,
    FontWeight weight,
    double tracking,
    Color color, {
    bool tabular = false,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: tracking,
      color: color,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  /// Large balances.
  static TextStyle display({Color color = AppColors.onSurface}) =>
      _inter(32, FontWeight.w700, -0.8, color, tabular: true);

  static TextStyle headlineLg({Color color = AppColors.onSurface}) =>
      _inter(26, FontWeight.w600, -0.5, color);

  static TextStyle headlineMd({
    Color color = AppColors.onSurface,
    bool tabular = false,
  }) => _inter(20, FontWeight.w600, -0.3, color, tabular: tabular);

  static TextStyle headlineSm({
    Color color = AppColors.onSurface,
    FontWeight weight = FontWeight.w600,
    bool tabular = false,
  }) => _inter(17, weight, -0.17, color, tabular: tabular);

  static TextStyle bodyLg({Color color = AppColors.onSurface}) =>
      _inter(16, FontWeight.w400, -0.08, color);

  static TextStyle bodyMd({Color color = AppColors.onSurface}) =>
      _inter(14, FontWeight.w400, 0, color);

  static TextStyle bodySm({Color color = AppColors.onSurfaceVariant}) =>
      _inter(12, FontWeight.w400, 0.06, color);

  static TextStyle labelLg({
    Color color = AppColors.onSurface,
    FontWeight weight = FontWeight.w600,
    bool tabular = false,
  }) => _inter(14, weight, 0.14, color, tabular: tabular);

  static TextStyle labelMd({
    Color color = AppColors.onSurface,
    FontWeight weight = FontWeight.w600,
    bool tabular = false,
  }) => _inter(12, weight, 0.24, color, tabular: tabular);

  static TextStyle labelXs({
    Color color = AppColors.onSurfaceVariant,
    FontWeight weight = FontWeight.w700,
  }) => _inter(10, weight, 0.5, color);
}

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: Color(0xFF0D0096),
      secondary: AppColors.income,
      onSecondary: Color(0xFF003824),
      tertiary: AppColors.expense,
      onTertiary: Color(0xFF67001B),
      error: AppColors.error,
      onError: Color(0xFF690005),
      surface: AppColors.background,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.onSurfaceVariant,
      surfaceContainerLowest: AppColors.surfaceLowest,
      surfaceContainerLow: AppColors.surfaceLow,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      surfaceContainerHighest: AppColors.surfaceHighest,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    );

    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final rounded12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    OutlineInputBorder inputBorder([Color? color]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: color == null ? BorderSide.none : BorderSide(color: color),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: AppColors.onSurface,
        displayColor: AppColors.onSurface,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surfaceHigh,
        hintStyle: AppText.bodyMd(color: AppColors.outline),
        labelStyle: AppText.bodyMd(color: AppColors.onSurfaceVariant),
        errorStyle: AppText.bodySm(color: AppColors.error),
        prefixIconColor: AppColors.outline,
        suffixIconColor: AppColors.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: inputBorder(),
        enabledBorder: inputBorder(),
        focusedBorder: inputBorder(AppColors.primary),
        errorBorder: inputBorder(AppColors.error),
        focusedErrorBorder: inputBorder(AppColors.error),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.surfaceHighest,
          minimumSize: const Size(64, 44),
          elevation: 0,
          shape: rounded12,
          textStyle: AppText.labelLg(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: rounded12,
          textStyle: AppText.labelLg(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.onSurfaceVariant,
        ),
      ),
      // Dialogs sit a step below the input fill, so their fields stand out.
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.hairline),
        ),
        titleTextStyle: AppText.headlineMd(),
        contentTextStyle: AppText.bodyMd(color: AppColors.onSurfaceVariant),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: rounded12,
        textStyle: AppText.bodyMd(),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.outlineVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.hairline, space: 1),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.onSurfaceVariant,
        shape: Border(),
        collapsedShape: Border(),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionColor: AppColors.primary.withValues(alpha: 0.3),
        selectionHandleColor: AppColors.primary,
      ),
    );
  }
}

/// Shows a message at the bottom of the screen in the app's colours. GetX's
/// default snackbar has black text, which can't be read on the dark theme.
void showMessage(String title, String message) {
  Get.snackbar(
    title,
    message,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.surfaceHighest,
    colorText: AppColors.onSurface,
    margin: const EdgeInsets.all(16),
    borderRadius: 12,
  );
}
