import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import '../styles/colors.dart';

class AuthFormSurface extends StatelessWidget {
  final Widget child;
  const AuthFormSurface({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 16, 12, 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: primaryColor.withValues(alpha: .08)),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(alpha: .05),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: child,
      ),
    ),
  );
}

class AuthHeader extends StatelessWidget {
  final String title, subtitle;
  const AuthHeader({super.key, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        label: 'Blotpay logo',
        image: true,
        child: SvgPicture.asset(
          'assets/images/logo.svg',
          width: 156,
          height: 50,
          fit: BoxFit.contain,
        ),
      ),
      const SizedBox(height: 28),
      Text(
        title,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: black,
          letterSpacing: -.5,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        subtitle,
        style: const TextStyle(
          fontSize: 14,
          height: 1.6,
          color: Color(0xff64748b),
        ),
      ),
      const SizedBox(height: 28),
    ],
  );
}

/// Centers short auth forms while permitting scrolling on small/keyboard viewports.
class AuthScrollBody extends StatelessWidget {
  final Widget child;
  const AuthScrollBody({super.key, required this.child});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(child: child),
      ),
    ),
  );
}
