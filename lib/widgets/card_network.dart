import 'package:flutter/material.dart';

class CardNetwork extends StatelessWidget {
  final String brand;
  final Color color;
  const CardNetwork({
    super.key,
    required this.brand,
    this.color = Colors.white,
  });
  @override
  Widget build(BuildContext context) {
    final network = brand.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    return Semantics(
      label: network == 'mastercard'
          ? 'Mastercard'
          : network == 'visa'
          ? 'Visa'
          : 'USD virtual card',
      image: true,
      child: network == 'mastercard'
          ? SizedBox(
              width: 52,
              height: 34,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xffeb001b),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xfff79e1b).withValues(alpha: .92),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Text(
              network == 'visa' ? 'VISA' : 'USD',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
    );
  }
}
