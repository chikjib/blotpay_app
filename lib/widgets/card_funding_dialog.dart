import 'package:flutter/material.dart';
import '../screens/services/payvessel_api.dart';
import '../screens/ServicesPage/authorize_transaction.dart';

class CardFundingDialog extends StatefulWidget {
  final String reference;
  final Future<void> Function() onFunded;
  final PayvesselApi api;
  final Map<String, dynamic> session;
  const CardFundingDialog({
    super.key,
    required this.reference,
    required this.onFunded,
    required this.api,
    required this.session,
  });
  @override
  State<CardFundingDialog> createState() => _CardFundingDialogState();
}

class _CardFundingDialogState extends State<CardFundingDialog> {
  final _amount = TextEditingController(text: '2.00');
  Map<String, dynamic>? _quote;
  Map<String, dynamic>? _result;
  String? _error;
  bool _loading = false;
  bool _submitting = false;
  bool _authorizationOpen = false;
  bool _attempted = false;
  String get path =>
      '/services/cards/${Uri.encodeComponent(widget.reference)}/fund/';
  @override
  void initState() {
    super.initState();
    if (widget.session['attempted'] == true &&
        widget.session['result'] == null) {
      _quote = widget.session['quote'];
      _amount.text = widget.session['amount'] ?? '2.00';
      _attempted = true;
    } else {
      widget.session.clear();
      _loadQuote();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _loadQuote() async {
    if (_loading || _submitting || _attempted) return;
    final amount = double.tryParse(_amount.text);
    if (amount == null || !amount.isFinite || amount < 2) {
      setState(() {
        _error = 'The minimum funding amount is \$2.00.';
        _quote = null;
      });
      return;
    }
    final requested = _amount.text;
    setState(() {
      _loading = true;
      _quote = null;
      _error = null;
    });
    try {
      final response = await widget.api.getObject(
        '$path?amount=${Uri.encodeQueryComponent(requested)}',
        context: context,
      );
      if (!mounted || requested != _amount.text) return;
      final data = Map<String, dynamic>.from(response['data']);
      setState(() {
        if (data['pricing_token'] != null) {
          _quote = data;
        } else {
          _result = data;
        }
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (_quote == null ||
        _submitting ||
        _result != null ||
        _authorizationOpen) {
      return;
    }
    _authorizationOpen = true;
    try {
      await showTransactionAuthorization(
        context,
        onAuthorize: _submitAuthorized,
      );
    } finally {
      _authorizationOpen = false;
    }
  }

  Future<bool> _submitAuthorized(String pin) async {
    if (!mounted || _quote == null || _submitting || _result != null) {
      return false;
    }
    setState(() {
      _submitting = true;
      _attempted = true;
      widget.session.addAll({
        'attempted': true,
        'quote': _quote,
        'amount': _amount.text,
      });
      _error = null;
    });
    try {
      final response = await widget.api.post(path, {
        'pricing_token': _quote!['pricing_token'],
        'transaction_pin': pin,
        'channel': 'App',
      }, context);
      if (!mounted) return false;
      setState(() {
        _result = Map<String, dynamic>.from(response['data']);
        widget.session['result'] = _result;
      });
      await widget.onFunded();
      return true;
    } catch (error) {
      if (mounted) {
        setState(() {
          _error =
              '${error.toString().replaceFirst('Exception: ', '')}\nRetry this same request to check its result without paying twice.';
          if (error is PayvesselApiException && error.statusCode < 500) {
            _attempted = false;
            widget.session['attempted'] = false;
            final data = error.body['data'];
            if (data is Map && data['reference'] != null) {
              _result = Map<String, dynamic>.from(data);
              widget.session['result'] = _result;
            }
          }
        });
      }
      if (_result != null) return true;
      throw Exception(_error ?? error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    final enough =
        quote != null &&
        (double.tryParse('${quote['wallet_balance_ngn']}') ?? 0) >=
            (double.tryParse('${quote['total_ngn']}') ?? double.infinity);
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        title: const Text('Fund card'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add funds to your card from your NGN wallet.'),
                const SizedBox(height: 20),
                if (_result == null) ...[
                  if (quote != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xfff8f9fa),
                        border: Border.all(color: const Color(0xffe4e7ec)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('NGN wallet balance'),
                                Text(
                                  '₦${quote['wallet_balance_ngn']}',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const Text(
                                  'Available for card funding',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  TextField(
                    controller: _amount,
                    enabled: !_submitting && !_attempted,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount (USD)',
                      helperText: 'Minimum \$2.00',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() => _quote = null),
                  ),
                  TextButton(
                    onPressed: _loading || _attempted ? null : _loadQuote,
                    child: Text(_loading ? 'Loading price…' : 'Review price'),
                  ),
                  if (quote != null) ...[
                    row('Fund amount', '\$${quote['amount_usd']}'),
                    row('Exchange rate / \$1', '₦${quote['exchange_rate']}'),
                    row('Funding fee', '₦${quote['fee_ngn']}'),
                    const Divider(),
                    row('Total from wallet', '₦${quote['total_ngn']}'),
                    const SizedBox(height: 16),
                    if (!enough)
                      const Text(
                        'Your wallet balance is too low for this payment.',
                        style: TextStyle(color: Colors.red),
                      ),
                    FilledButton(
                      onPressed: _submitting || !enough ? null : _submit,
                      child: Text(
                        _submitting
                            ? 'Processing…'
                            : 'Pay ₦${quote['total_ngn']} & fund card',
                      ),
                    ),
                  ],
                ] else ...[
                  Text(
                    '${_result!['message'] ?? 'Funding is awaiting confirmation. Do not submit it again.'}',
                  ),
                  const SizedBox(height: 12),
                  SelectableText('Reference: ${_result!['reference']}'),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.pop(context),
            child: Text(_result == null ? 'Cancel' : 'Done'),
          ),
        ],
      ),
    );
  }
}
