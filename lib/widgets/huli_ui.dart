import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_theme.dart';

/// Green header with a soft wavy bottom edge.
class WaveHeader extends StatelessWidget {
  final double height;
  final double waveHeight;
  final double waves;
  final Widget? child;
  final Color color;

  const WaveHeader({
    super.key,
    this.height = 76,
    this.waveHeight = 14,
    this.waves = 3,
    this.child,
    this.color = AppTheme.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ClipPath(
      clipper: _WaveBottomClipper(waveHeight: waveHeight, waves: waves),
      child: Container(
        height: top + height + waveHeight,
        width: double.infinity,
        color: color,
        padding: EdgeInsets.only(top: top),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Green area at the bottom of a screen with a wavy top edge.
class WaveBottomArea extends StatelessWidget {
  final double height;
  final double waveHeight;
  final double waves;
  final Color color;

  const WaveBottomArea({
    super.key,
    required this.height,
    this.waveHeight = 26,
    this.waves = 1.6,
    this.color = AppTheme.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _WaveTopClipper(waveHeight: waveHeight, waves: waves),
      child: Container(height: height, width: double.infinity, color: color),
    );
  }
}

class _WaveBottomClipper extends CustomClipper<Path> {
  final double waveHeight;
  final double waves;
  _WaveBottomClipper({required this.waveHeight, required this.waves});

  @override
  Path getClip(Size size) {
    final path = Path()..moveTo(0, 0);
    final base = size.height - waveHeight;
    final amp = waveHeight * 0.55;
    const steps = 100;
    for (int i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = base + amp * math.sin((x / size.width) * waves * 2 * math.pi);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _WaveBottomClipper oldClipper) => false;
}

class _WaveTopClipper extends CustomClipper<Path> {
  final double waveHeight;
  final double waves;
  _WaveTopClipper({required this.waveHeight, required this.waves});

  @override
  Path getClip(Size size) {
    final amp = waveHeight * 0.55;
    final base = waveHeight;
    final path = Path()..moveTo(0, base + amp * math.sin(0));
    const steps = 100;
    for (int i = 1; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = base +
          amp * math.sin((x / size.width) * waves * 2 * math.pi + math.pi);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _WaveTopClipper oldClipper) => false;
}

/// HuliPresyo script wordmark.
class HuliWordmark extends StatelessWidget {
  final double fontSize;
  final Color color;
  const HuliWordmark({
    super.key,
    this.fontSize = 28,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      'HuliPresyo',
      style: TextStyle(
        fontFamily: 'Pacifico',
        fontSize: fontSize,
        color: color,
        height: 1.25,
      ),
    );
  }
}

/// Logo from assets/images/logo.png. Falls back to the widget logo if the
/// image file is missing.
class HuliLogo extends StatelessWidget {
  final double size;
  const HuliLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/images/huli_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _FallbackLogo(size: size),
      ),
    );
  }
}

/// AppBar title with the small HuliPresyo logo before the text.
class HuliAppBarTitle extends StatelessWidget {
  final String title;
  const HuliAppBarTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HuliLogo(size: 30),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// Cream logo card with the fish mark and script labels.
class _FallbackLogo extends StatelessWidget {
  final double size;
  const _FallbackLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontFamily: 'Pacifico',
      fontSize: size * 0.105,
      color: AppTheme.textPrimary,
      height: 1.0,
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.creamColor,
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.set_meal, size: size * 0.5, color: AppTheme.primaryColor),
            Positioned(
              left: size * 0.03,
              child: Transform.rotate(
                angle: -1.25,
                child: Text('Huli', style: labelStyle),
              ),
            ),
            Positioned(
              right: size * 0.03,
              child: Transform.rotate(
                angle: 1.25,
                child: Text('Presyo', style: labelStyle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label + rounded input field used by the auth screens.
class LabeledField extends StatelessWidget {
  final String label;
  final String hint;
  final bool obscure;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;

  const LabeledField({
    super.key,
    required this.label,
    required this.hint,
    this.obscure = false,
    this.controller,
    this.keyboardType,
    this.suffixIcon,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13.5),
          decoration: InputDecoration(hintText: hint, suffixIcon: suffixIcon),
        ),
      ],
    );
  }
}

/// Muted footer shown at the bottom of the auth screens.
class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'HuliPresyo · Daily catch, fair prices',
        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
      ),
    );
  }
}

enum AppSnackKind { success, error, info }

/// Shows one clear message at the bottom of the screen.
/// A new message replaces the old one so messages never stack.
void showAppSnack(
  BuildContext context,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  final color = switch (kind) {
    AppSnackKind.success => AppTheme.primaryColor,
    AppSnackKind.error => AppTheme.errorColor,
    AppSnackKind.info => AppTheme.darkTeal,
  };
  final icon = switch (kind) {
    AppSnackKind.success => Icons.check_circle_outline_rounded,
    AppSnackKind.error => Icons.error_outline_rounded,
    AppSnackKind.info => Icons.info_outline_rounded,
  };
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      backgroundColor: color,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tap wrapper with a rounded ripple so the user sees that the tap worked.
class AppTap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final Color? borderColor;

  const AppTap({
    super.key,
    required this.child,
    this.onTap,
    this.color = AppTheme.cardColor,
    this.radius = 16,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: child),
    );
  }
}

class AppNavItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const AppNavItem({required this.icon, required this.label, required this.onTap});
}

/// White bottom navigation bar. The selected item sits in a green pill.
class AppBottomNav extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;

  const AppBottomNav({super.key, required this.items, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE8ECEB))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = i == selectedIndex;
              return Expanded(
                child: InkWell(
                  onTap: item.onTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 44,
                        height: 32,
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: selected ? Colors.white : const Color(0xFF43504F),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
