import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'card_network.dart';

class VirtualCardPanel extends StatefulWidget {
  final Map<String, dynamic> card;
  final VoidCallback onFund;
  final VoidCallback onRefresh;
  final VoidCallback onClose;
  final bool showCardFace;
  const VirtualCardPanel({
    super.key,
    required this.card,
    required this.onFund,
    required this.onRefresh,
    required this.onClose,
    this.showCardFace = true,
  });

  @override
  State<VirtualCardPanel> createState() => _VirtualCardPanelState();
}

class _VirtualCardPanelState extends State<VirtualCardPanel> {
  bool _revealed = false;

  @override
  void didUpdateWidget(covariant VirtualCardPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card != widget.card) _revealed = false;
  }

  Widget detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 6),
              SelectableText(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Copy $label',
          icon: const Icon(Icons.copy_outlined, size: 20),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('$label copied')));
            }
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final number = '${card['card_number'] ?? ''}'.replaceAll(RegExp(r'\s'), '');
    final last4 = number.length > 4
        ? number.substring(number.length - 4)
        : number;
    final displayNumber = number.isEmpty
        ? '${card['masked_pan'] ?? '•••• •••• •••• ••••'}'
        : _revealed
        ? number.replaceAllMapped(RegExp(r'.{1,4}'), (m) => '${m[0]} ').trim()
        : '•••• •••• •••• $last4';
    final status = '${card['status'] ?? card['provider_status'] ?? 'pending'}'
        .toLowerCase();
    final failed = [
      'failed',
      'declined',
      'reversed',
      'cancelled',
      'canceled',
    ].contains(status);
    final positive = ['active', 'confirmed'].contains(status);
    final statusColor = positive
        ? const Color(0xff16834b)
        : failed
        ? const Color(0xffb42318)
        : const Color(0xff946200);
    final canFund = ['active', 'frozen', 'confirmed'].contains(status);
    final name = '${card['card_name'] ?? card['customer_name'] ?? 'YOUR NAME'}';
    final balance = double.tryParse('${card['balance']}');
    final created = DateTime.tryParse('${card['created_at']}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Card details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            Chip(
              avatar: Icon(Icons.circle, size: 8, color: statusColor),
              label: Text(
                status,
                style: TextStyle(color: statusColor, fontSize: 12),
              ),
              backgroundColor: statusColor.withValues(alpha: .08),
              side: BorderSide(color: statusColor.withValues(alpha: .2)),
            ),
          ],
        ),
        if (created != null)
          Text(
            'Created on ${DateFormat('d MMMM, yyyy').format(created.toLocal())}',
            style: const TextStyle(color: Colors.black54),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Card balance',
                    style: TextStyle(color: Colors.black54),
                  ),
                  Text(
                    balance == null || !balance.isFinite
                        ? '—'
                        : '\$${balance.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: canFund ? widget.onFund : null,
              child: const Text('Fund card'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (widget.showCardFace)
          IssuedCardFace(
            name: name,
            number: displayNumber,
            brand: '${card['brand'] ?? ''}',
            expiry: '${card['expiry'] ?? ''}',
          ),
        const SizedBox(height: 24),
        if (number.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xfff8f9fa),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                TextButton(
                  onPressed: () => setState(() => _revealed = !_revealed),
                  child: Row(
                    children: [
                      Icon(
                        _revealed
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _revealed ? 'Hide details' : 'Show details',
                        ),
                      ),
                      Icon(_revealed ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
                if (_revealed) ...[
                  detail(
                    'Card ID',
                    '${card['provider_id'] ?? card['id'] ?? '—'}',
                  ),
                  detail('Name on card', name),
                  detail('Card number', number),
                  detail('Expiry date', '${card['expiry'] ?? '—'}'),
                  detail('CVV', '${card['cvv'] ?? '—'}'),
                  if (card['billing_address'] is Map)
                    detail(
                      'Billing address',
                      (card['billing_address'] as Map).values
                          .where((v) => v != null)
                          .join(', '),
                    ),
                ],
              ],
            ),
          )
        else
          Text(
            failed
                ? 'This card request did not complete. Check your transaction history for its refund status.'
                : 'Card details are not ready yet. Refresh the status to check again.',
          ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            TextButton(
              onPressed: widget.onRefresh,
              child: const Text('Refresh status'),
            ),
            TextButton(
              onPressed: widget.onClose,
              child: const Text('Close details'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Shared by the creation preview and the issued card details.
class IssuedCardFace extends StatelessWidget {
  final String name, number, brand, expiry;
  const IssuedCardFace({
    super.key,
    required this.name,
    required this.number,
    required this.brand,
    this.expiry = '',
  });

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xff091c35), Color(0xff234e83)],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xff102b50).withValues(alpha: .16),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: CustomPaint(
            painter: _CardRings(),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'VIRTUAL',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      const Text(
                        'blotpay',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: const LinearGradient(
                            colors: [Color(0xffe9d7a1), Color(0xffba9f67)],
                          ),
                        ),
                        child: const Icon(
                          Icons.memory,
                          size: 25,
                          color: Color(0xff8e7e55),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.contactless_outlined,
                        color: Colors.white54,
                        size: 22,
                      ),
                      const Spacer(),
                      const Text(
                        'USD · Virtual card',
                        style: TextStyle(color: Colors.white60, fontSize: 10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      number,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CARDHOLDER',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 8,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (expiry.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'VALID THRU',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              expiry,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(width: 12),
                      CardNetwork(brand: brand),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CardRings extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width + 30, size.height + 40);
    for (final radius in [120.0, 155.0, 190.0]) {
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
