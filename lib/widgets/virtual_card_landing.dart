import 'package:flutter/material.dart';
import '../styles/colors.dart';
import 'virtual_card_panel.dart';

class VirtualCardLanding extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onRefresh;
  const VirtualCardLanding({
    super.key,
    required this.onCreate,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 360,
          child: MediaQuery.withNoTextScaling(
            child: const IssuedCardFace(
              name: 'YOUR NAME',
              number: '•••• •••• •••• ••••',
              brand: 'MASTERCARD',
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: primaryColor,
            shape: BoxShape.circle,
          ),
        ),
      ),
      const SizedBox(height: 18),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final item in [
            (Icons.shopping_bag_outlined, 'Shopping'),
            (Icons.play_circle_outline, 'Entertainment'),
            (Icons.autorenew, 'Subscriptions'),
          ])
            Expanded(
              child: Column(
                children: [
                  Icon(item.$1, color: primaryColor, size: 22),
                  const SizedBox(height: 5),
                  Text(
                    item.$2,
                    style: const TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 30),
      Row(
        children: [
          const Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Get your\nBlotpay Card',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Create a USD virtual card to shop, subscribe, and pay online from your Blotpay wallet.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.7,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [lightPrimaryColor, const Color(0xffb9d9fa)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.public,
                    size: 100,
                    color: primaryColor.withValues(alpha: .2),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      Row(
        children: [
          for (final item in [
            (Icons.public, 'Global'),
            (Icons.shield_outlined, 'Secure'),
            (Icons.bolt, 'Instant'),
          ])
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: lightPrimaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$1, size: 15, color: primaryColor),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        item.$2,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Material(
        color: lightPrimaryColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: primaryColor.withValues(alpha: .15)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onRefresh,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.credit_card, color: primaryColor),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Already have a virtual card?',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Refresh to view and manage your cards.',
                        style: TextStyle(color: Colors.black54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: primaryColor),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 22),
      FilledButton(
        onPressed: onCreate,
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Text('Create Card', textAlign: TextAlign.center, style: TextStyle(fontSize: 14))),
            SizedBox(width: 12),
            Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    ],
  );
}
