import 'package:flutter/material.dart';
import '../styles/colors.dart';
import 'virtual_card_panel.dart';

class SavedCardCarousel extends StatelessWidget {
  final List<dynamic> cards;
  final Map<String, dynamic>? selected;
  final ValueChanged<String> onChanged;
  const SavedCardCarousel({
    super.key,
    required this.cards,
    this.selected,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 310,
        child: PageView.builder(
          itemCount: cards.length,
          onPageChanged: (index) => onChanged('${cards[index]['reference']}'),
          itemBuilder: (context, index) {
            final summary = cards[index] as Map;
            final card = selected?['reference'] == summary['reference']
                ? selected!
                : summary;
            final number = '${card['card_number'] ?? ''}'.replaceAll(
              RegExp(r'\s'),
              '',
            );
            final masked = number.length >= 4
                ? '•••• •••• •••• ${number.substring(number.length - 4)}'
                : '${card['masked_pan'] ?? 'Not issued yet'}';
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 350,
                      child: MediaQuery.withNoTextScaling(
                        child: IssuedCardFace(
                          name:
                              '${card['card_name'] ?? card['customer_name'] ?? 'Cardholder'}',
                          number: masked,
                          brand: '${card['brand'] ?? ''}',
                          expiry: '${card['expiry'] ?? ''}',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${index + 1} / ${cards.length}  ·  ${card['status'] ?? card['provider_status'] ?? 'pending'}',
                    style: TextStyle(color: primaryColor, fontSize: 12),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      if (cards.length > 1)
        const Text(
          'Swipe to view your cards',
          style: TextStyle(color: Colors.black54, fontSize: 12),
        ),
    ],
  );
}
