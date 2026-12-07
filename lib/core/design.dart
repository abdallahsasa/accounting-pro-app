import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

abstract final class AppColors {
  static const obsidian = Color(0xFF0B1120);
  static const obsidianSoft = Color(0xFF111C33);
  static const portalSelection = Color(0xFF102044);
  static const portalSelectionBorder = Color(0xFF204282);
  static const portalIcon = Color(0xFF60A5FA);
  static const portalHeader = Color(0xFFFEFFFF);
  static const portalSidebarPanel = Color(0xFF0E1528);
  static const sidebarCapacityTint = Color(0xFF352B1C);
  static const sidebarCapacityText = Color(0xFFFCD34D);
  static const sidebarStockTint = Color(0xFF341A26);
  static const sidebarStockText = Color(0xFFFCA5A5);
  static const canvas = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const subtle = Color(0xFFF1F5F9);
  static const borderHairline = Color(0xFFE2E8F0);
  static const borderStrong = Color(0xFFCBD5E1);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textMuted = Color(0xFF64748B);
  static const textInverse = Color(0xFFF8FAFC);
  static const blue = Color(0xFF2563EB);
  static const blueSoft = Color(0xFFEFF6FF);
  static const emerald = Color(0xFF059669);
  static const emeraldSoft = Color(0xFFECFDF5);
  static const amber = Color(0xFFD97706);
  static const amberSoft = Color(0xFFFFFBEB);
  static const rose = Color(0xFFDC2626);
  static const roseSoft = Color(0xFFFEF2F2);
}

String tr(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

String amount(Object? value, [String unit = '']) {
  if (value is! num || !value.isFinite) return '—';
  final formatted = _formatNumber(value, minimumDecimals: 2);
  return switch (unit) {
    'USD' =>
      formatted.startsWith('-')
          ? '-\$${formatted.substring(1)}'
          : '\$$formatted',
    '' => formatted,
    _ => '$formatted $unit',
  };
}

String quantity(Object? value) =>
    value is num && value.isFinite ? _formatNumber(value) : '—';

String _formatNumber(num value, {int minimumDecimals = 0}) {
  final parts = value.toString().split('e');
  final decimalPart = parts.first.split('.');
  final exponent = parts.length == 2 ? int.parse(parts.last) : 0;
  final precision =
      (decimalPart.length == 2 ? decimalPart.last.length : 0) - exponent;
  return (NumberFormat.decimalPattern('en')
        ..minimumFractionDigits = minimumDecimals
        ..maximumFractionDigits = precision < minimumDecimals
            ? minimumDecimals
            : precision)
      .format(value);
}

String dayKey(DateTime date) => DateFormat('yyyy-MM-dd', 'en').format(date);

class Figure extends StatelessWidget {
  const Figure(this.value, {super.key, this.color, this.size});
  final String value;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) => Text(
    value,
    textDirection: TextDirection.ltr,
    style: TextStyle(
      fontFamily: 'JetBrainsMono',
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w600,
      fontSize: size,
      color: color,
    ),
  );
}

ThemeData ownerTheme(bool arabic) {
  return ThemeData(
    fontFamily: arabic ? 'Cairo' : 'PlusJakartaSans',
    colorScheme: const ColorScheme.light(
      primary: AppColors.blue,
      onPrimary: AppColors.surface,
      primaryContainer: AppColors.blueSoft,
      onPrimaryContainer: AppColors.blue,
      surface: AppColors.surface,
      surfaceTint: Colors.transparent,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.borderHairline,
      error: AppColors.rose,
    ),
    scaffoldBackgroundColor: AppColors.canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.obsidian,
      foregroundColor: AppColors.textInverse,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.blue, width: 2),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.borderHairline),
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: StadiumBorder(),
      backgroundColor: AppColors.subtle,
      selectedColor: AppColors.blueSoft,
      side: BorderSide(color: AppColors.borderHairline),
      checkmarkColor: AppColors.blue,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.blueSoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.radius = 12,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.borderHairline),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D0F172A),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}
