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
  static const canvas = Color(0xFFF4F6FA);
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
  static const blueBorder = Color(0xFFBFDBFE);
  static const emerald = Color(0xFF059669);
  static const emeraldSoft = Color(0xFFECFDF5);
  static const emeraldBorder = Color(0xFFA7F3D0);
  static const amber = Color(0xFFD97706);
  static const amberSoft = Color(0xFFFFFBEB);
  static const amberBorder = Color(0xFFFDE68A);
  static const rose = Color(0xFFDC2626);
  static const roseSoft = Color(0xFFFEF2F2);
  static const roseBorder = Color(0xFFFECACA);
  static const violet = Color(0xFF7C3AED);
  static const violetSoft = Color(0xFFF5F3FF);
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
  const Figure(
    this.value, {
    super.key,
    this.color,
    this.size,
    this.weight = FontWeight.w700,
    this.maxLines,
    this.overflow,
  });
  final String value;
  final Color? color;
  final double? size;
  final FontWeight weight;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
    value,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    overflow: overflow,
    style: TextStyle(
      fontFamily: 'JetBrainsMono',
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: weight,
      fontSize: size,
      color: color ?? AppColors.textPrimary,
    ),
  );
}

ThemeData ownerTheme(bool arabic) {
  final font = arabic ? 'Cairo' : 'PlusJakartaSans';
  return ThemeData(
    fontFamily: font,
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
    dividerTheme: const DividerThemeData(
      color: AppColors.borderHairline,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.portalHeader,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.borderHairline, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.blue, width: 1.8),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.borderHairline),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.blue,
      side: const BorderSide(color: AppColors.borderHairline),
      checkmarkColor: AppColors.surface,
      labelStyle: TextStyle(
        fontFamily: font,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.blueSoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font,
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.textMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.textMuted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.surface,
        minimumSize: const Size(0, 46),
        elevation: 0,
        textStyle: TextStyle(
          fontFamily: font,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderHairline, width: 1.2),
        minimumSize: const Size(0, 42),
        textStyle: TextStyle(
          fontFamily: font,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.radius = 14,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surface,
    this.borderColor = AppColors.borderHairline,
    this.elevated = true,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: borderColor),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: elevated
          ? const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ]
          : null,
    ),
    child: child,
  );
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    this.size = 18,
    this.padding = 8,
    this.radius = 10,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Icon(icon, size: size, color: color),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.child,
    required this.background,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    this.radius = 8,
  });

  final Widget child;
  final Color background;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: background,
      border: borderColor == null ? null : Border.all(color: borderColor!),
      borderRadius: BorderRadius.circular(radius),
    ),
    child: child,
  );
}
