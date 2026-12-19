import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../styles/colors.dart';

/// Shared amount-entry keypad for card funding and instant bank funding.
class FundingAmountPage extends StatefulWidget {
  final String title;
  final int minimumAmount;
  final String? amountNote;
  final Future<void> Function(String amount) onSubmit;
  const FundingAmountPage({
    super.key,
    required this.title,
    required this.onSubmit,
    this.minimumAmount = 1,
    this.amountNote,
  });
  @override
  State<FundingAmountPage> createState() => _FundingAmountPageState();
}

class _FundingAmountPageState extends State<FundingAmountPage> {
  String amount = '';
  bool submitting = false;
  bool get valid => (int.tryParse(amount) ?? 0) >= widget.minimumAmount;

  void enter(String value) {
    if (submitting) return;
    setState(() {
      if (value == 'back') {
        if (amount.isNotEmpty) amount = amount.substring(0, amount.length - 1);
      } else if (amount.length < 9) {
        amount = amount == '0' ? value : amount + value;
      }
    });
  }

  Future<void> submit() async {
    if (submitting || !valid) return;
    setState(() => submitting = true);
    try {
      await widget.onSubmit(amount);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !submitting,
    child: Scaffold(
      backgroundColor: myLightGrey,
      appBar: AppBar(
        backgroundColor: myLightGrey,
        surfaceTintColor: myLightGrey,
        elevation: 0,
        centerTitle: false,
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: submitting ? null : () => Navigator.maybePop(context),
          icon: Icon(LucideIcons.chevronLeft, color: black),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final keySize = (constraints.maxWidth * .22).clamp(56.0, 88.0);
            Widget key(String value) {
              final next = value == 'submit';
              final enabled = !submitting && (!next || valid);
              return SizedBox(
                width: keySize,
                height: keySize,
                child: Material(
                  color: next
                      ? (enabled
                            ? primaryColor
                            : primaryColor.withValues(alpha: .25))
                      : value == 'back'
                      ? const Color(0xffe5e7eb)
                      : Colors.white,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Semantics(
                    label: next
                        ? 'Continue'
                        : value == 'back'
                        ? 'Delete digit'
                        : value,
                    button: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: enabled
                          ? () {
                              if (next) {
                                submit();
                              } else {
                                enter(value);
                              }
                            }
                          : null,
                      child: Center(
                        child: next && submitting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : next || value == 'back'
                            ? Icon(
                                next
                                    ? LucideIcons.arrowRight
                                    : LucideIcons.arrowLeft,
                                color: next ? Colors.white : Colors.black87,
                              )
                            : Text(value, style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: (constraints.maxHeight * .08).clamp(20.0, 64.0),
                  ),
                  const Text(
                    'Enter Amount',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '₦${(int.tryParse(amount) ?? 0).toStringAsFixed(2)}',
                    key: const ValueKey('funding-amount'),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.minimumAmount > 1)
                    Text(
                      'Minimum amount ₦${widget.minimumAmount}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  if (widget.amountNote case final note?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                      child: Text(
                        note,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  SizedBox(
                    height: (constraints.maxHeight * .06).clamp(20.0, 48.0),
                  ),
                  for (final row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['back', '0', 'submit'],
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map(key).toList(),
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
