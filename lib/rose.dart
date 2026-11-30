import 'package:flutter/material.dart';

const roseBg = Color(0xfffff9f6);
const roseInk = Color(0xff542e3c);
const rosePrimary = Color(0xff924d65);
const roseMuted = Color(0xff756068);
const roseLine = Color(0xffeadadd);
const rosePale = Color(0xfff8e9ec);
const roseSage = Color(0xff47634c);
const roseSageBg = Color(0xffedf3ea);
const roseError = Color(0xffa33f3f);
const roseErrorBg = Color(0xfffbedec);
const roseWarn = Color(0xff815719);
const roseWarnBg = Color(0xfffff3db);

const roseHeading = TextStyle(
  fontSize: 28,
  height: 36 / 28,
  fontWeight: FontWeight.w700,
  color: roseInk,
);
const roseSubheading = TextStyle(
  fontSize: 20,
  height: 29 / 20,
  fontWeight: FontWeight.w700,
  color: roseInk,
);
const roseBody = TextStyle(fontSize: 14, height: 20 / 14, color: roseMuted);
const roseLabel = TextStyle(
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w700,
  color: roseInk,
);
const roseCaption = TextStyle(fontSize: 12, height: 17 / 12, color: roseMuted);

ThemeData roseTheme() {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
    borderSide: BorderSide(color: roseLine),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: roseBg,
    colorScheme: ColorScheme.fromSeed(seedColor: rosePrimary).copyWith(
      primary: rosePrimary,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: roseInk,
      error: roseError,
    ),
    textTheme: const TextTheme(
      titleLarge: roseSubheading,
      headlineSmall: roseHeading,
      bodyMedium: roseBody,
      labelLarge: roseLabel,
      bodySmall: roseCaption,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: rosePrimary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: roseLabel,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: rosePale,
        foregroundColor: rosePrimary,
        minimumSize: const Size(0, 48),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: roseLabel,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: rosePrimary,
        textStyle: roseLabel,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: rosePrimary),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  );
}

class RoseHeader extends StatelessWidget {
  const RoseHeader({
    super.key,
    required this.subtitle,
    this.onBack,
    this.onRefresh,
    this.onLogout,
  });
  final String subtitle;
  final VoidCallback? onBack, onRefresh, onLogout;
  @override
  Widget build(BuildContext context) => Container(
    height: 86,
    padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
    ),
    child: Row(
      children: [
        if (onBack != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: onBack,
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back, size: 20, color: rosePrimary),
            ),
          ),
        Expanded(
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WOrganice',
                  style: TextStyle(
                    fontSize: 24,
                    height: 31 / 24,
                    fontWeight: FontWeight.w700,
                    color: rosePrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 14 / 10,
                    fontWeight: FontWeight.w700,
                    color: roseMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onRefresh != null)
          IconButton(
            onPressed: onRefresh,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh, size: 20, color: roseMuted),
          ),
        if (onLogout != null)
          IconButton(
            onPressed: onLogout,
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, size: 20, color: roseMuted),
          ),
      ],
    ),
  );
}

class RoseNav extends StatelessWidget {
  const RoseNav({
    super.key,
    required this.labels,
    required this.active,
    required this.onSelect,
  });
  final List<String> labels;
  final int active;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Container(
    height: 80,
    padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == active,
              button: true,
              child: Material(
                color: i == active ? rosePale : Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(i),
                  child: Center(
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        color: i == active ? rosePrimary : roseMuted,
                        fontWeight: i == active
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class RoseTitle extends StatelessWidget {
  const RoseTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: roseHeading),
        if (subtitle != null) ...[
          const SizedBox(height: 16),
          Text(subtitle!, style: roseBody),
        ],
      ],
    ),
  );
}

class RoseCard extends StatelessWidget {
  const RoseCard({
    super.key,
    required this.child,
    this.tint = false,
    this.onTap,
  });
  final Widget child;
  final bool tint;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: tint ? rosePale : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: tint ? BorderSide.none : const BorderSide(color: roseLine),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

class RoseInfo extends StatelessWidget {
  const RoseInfo(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => RoseCard(
    tint: true,
    child: Text(text, style: roseBody.copyWith(color: rosePrimary)),
  );
}

class RoseAction extends StatelessWidget {
  const RoseAction(
    this.text, {
    super.key,
    this.onPressed,
    this.primary = false,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: SizedBox(
      width: double.infinity,
      child: primary
          ? FilledButton(
              onPressed: onPressed,
              child: Text(text, textAlign: TextAlign.center),
            )
          : OutlinedButton(
              onPressed: onPressed,
              child: Text(text, textAlign: TextAlign.center),
            ),
    ),
  );
}

class RoseFlower extends StatelessWidget {
  const RoseFlower({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 20),
    child: Center(
      child: Image.asset(
        'assets/botanical-rose.png',
        width: 80,
        height: 80,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ),
  );
}
