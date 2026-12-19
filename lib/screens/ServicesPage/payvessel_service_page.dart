import '../../widgets/funding_amount_page.dart';
import '../DashboardPage/instant_funding_payment.dart';
import '../../widgets/saved_card_carousel.dart';
import '../../widgets/virtual_card_landing.dart';
import '../../widgets/gift_catalog_grid.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../../widgets/virtual_card_panel.dart';
import '../../widgets/card_funding_dialog.dart';
import '../../widgets/service_catalog_image.dart';
import '../../widgets/service_catalog_picker.dart';
import '../../widgets/card_network.dart';
import '../../styles/colors.dart';
import '../../utils/snack_message.dart';
import '../services/payvessel_api.dart';
import 'authorize_transaction.dart';

enum PayvesselService { betting, giftCard, esim, transfer, card, palmpay }

class PayvesselServicePage extends StatefulWidget {
  final PayvesselService service;
  const PayvesselServicePage({super.key, required this.service});

  @override
  State<PayvesselServicePage> createState() => _PayvesselServicePageState();
}

class _PayvesselServicePageState extends State<PayvesselServicePage> {
  final _formKey = GlobalKey<FormState>();
  final _api = PayvesselApi();
  final Map<String, TextEditingController> _controllers = {};
  int _palmpayExpiresIn = 1800;
  List<dynamic> primary = [], secondary = [], tertiary = [];
  String? primaryId, secondaryId, tertiaryId;
  final Map<String, Map<String, dynamic>> _fundingSessions = {};
  bool _showCreateCard = false;
  List<dynamic> _cards = [];
  Map<String, dynamic>? _selectedCard;
  int _cardDetailGeneration = 0;
  bool _cardsLoading = false;
  bool _cardDetailsLoading = false;
  String? _cardsError;
  String? _cardImage;
  String? _cardImageName;
  String _cardBrand = 'VISA';
  List<dynamic> _giftOrders = [];
  bool _giftLoading = false;
  String? _giftRequestRef;
  String? _giftLine;
  bool _giftOrdersVisible = false;
  String _giftKind = 'amount';
  Timer? _giftTimer;
  List<dynamic> get _giftLineProducts =>
      tertiary.where((p) => p['line_id'] == _giftLine).toList();
  List<dynamic> get _giftRequirements => _giftLineProducts.isEmpty
      ? []
      : (_giftLineProducts.first['requirements'] ?? []);
  Map<String, String> get _giftPlayer => {
    for (final r in _giftRequirements)
      '${r['field']}': c('game_${r['field']}').text.trim(),
  };
  Map<String, dynamic>? _cardPricing;
  bool _pricingLoading = false;
  bool _readingCardImage = false;
  bool loading = false;
  bool _authorizationOpen = false;
  bool polling = false;
  int _pollGeneration = 0;
  int _catalogGeneration = 0;
  Map<String, dynamic>? result;

  TextEditingController c(String key) =>
      _controllers.putIfAbsent(key, TextEditingController.new);

  String get title => switch (widget.service) {
    PayvesselService.betting => 'Betting',
    PayvesselService.giftCard => 'Games & Gift Cards',
    PayvesselService.esim => 'Travel eSIM',
    PayvesselService.transfer => 'Bank Transfer',
    PayvesselService.card => 'Virtual USD Card',
    PayvesselService.palmpay => 'Instant Funding',
  };
  String get subtitle => switch (widget.service) {
    PayvesselService.betting => 'Fund supported betting wallets instantly',
    PayvesselService.giftCard => 'Game wallet top-ups and digital gift cards',
    PayvesselService.esim => 'Global data packages for your next trip',
    PayvesselService.transfer => 'Send money to any Nigerian bank',
    PayvesselService.card => 'Issue a secure card for online payments',
    PayvesselService.palmpay => 'Generate a one-time wallet funding account',
  };

  bool _verifyingAccount = false;
  String? _verifiedAccount;
  Future<void> _verifyAccount() async {
    final account = c('account').text.trim();
    final bank = primaryId;
    if (bank == null || !RegExp(r'^\d{10}$').hasMatch(account)) return;
    setState(() {
      _verifyingAccount = true;
      _verifiedAccount = null;
      c('account_name').clear();
    });
    try {
      final response = await PayvesselApi().post(
        '/services/transfers/validate/',
        {'bank_code': bank, 'account_number': account},
        context,
      );
      if (!mounted || bank != primaryId || account != c('account').text.trim())
        return;
      final data = response['data'];
      final name = data is Map
          ? (data['account_name'] ?? data['accountName'] ?? data['name'])
          : null;
      if (name == null || '$name'.trim().isEmpty)
        throw Exception('Unable to verify this account. Please try again.');
      setState(() {
        c('account_name').text = '$name';
        _verifiedAccount = '$bank:$account';
      });
    } catch (e) {
      if (mounted) snack_error(message: e.toString(), context: context);
    } finally {
      if (mounted) setState(() => _verifyingAccount = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _giftTimer?.cancel();
    _pollGeneration++;
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitial() async {
    if (widget.service == PayvesselService.card) {
      await Future.wait([_loadCardPricing(), _loadCards()]);
      return;
    }
    final path = switch (widget.service) {
      PayvesselService.betting => '/services/betting/',
      PayvesselService.giftCard => '/services/gift-cards/',
      PayvesselService.esim => '/services/esim/',
      PayvesselService.transfer => '/services/transfers/banks/',
      _ => null,
    };
    if (path == null) {
      return;
    }
    setState(() => loading = true);
    try {
      primary = await _api.getList(path, context: context);
      if (!mounted) return;
      if (widget.service == PayvesselService.giftCard) {
        primaryId = 'ALL';
        secondary = await _api.getList(
          '/services/gift-cards/?country_code=ALL',
          context: context,
        );
      }
      if (widget.service == PayvesselService.giftCard) await _loadGiftOrders();
      if (widget.service == PayvesselService.esim) {
        await _resumeEsim();
      }
    } catch (e) {
      if (mounted) {
        snack_error(
          message: e.toString().replaceFirst('Exception: ', ''),
          context: context,
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadCardPricing() async {
    setState(() {
      _pricingLoading = true;
      _cardPricing = null;
    });
    try {
      final response = await _api.getObject(
        '/services/cards/pricing/',
        context: context,
      );
      if (mounted) {
        setState(() => _cardPricing = response['data'] as Map<String, dynamic>);
      }
    } catch (error) {
      if (mounted) {
        snack_error(
          message: error.toString().replaceFirst('Exception: ', ''),
          context: context,
        );
      }
    } finally {
      if (mounted) setState(() => _pricingLoading = false);
    }
  }

  Future<void> _loadCards() async {
    if (!mounted) return;
    setState(() {
      _cardsLoading = true;
      _cardsError = null;
    });
    try {
      final cards = await _api.getList('/services/cards/', context: context);
      if (mounted) {
        setState(() => _cards = cards);
        if (_selectedCard == null && !_cardDetailsLoading && cards.isNotEmpty) {
          final first = cards.first;
          await _viewCard('${first['reference']}');
        }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _cardsError = 'Unable to load your cards. Please refresh.',
        );
      }
    } finally {
      if (mounted) setState(() => _cardsLoading = false);
    }
  }

  Future<void> _viewCard(String reference) async {
    if (!mounted) return;
    final generation = ++_cardDetailGeneration;
    setState(() {
      _cardDetailsLoading = true;
      _selectedCard = null;
      _cardsError = null;
    });
    try {
      final response = await _api.getObject(
        '/services/cards/${Uri.encodeComponent(reference)}/',
        context: context,
      );
      if (!mounted || generation != _cardDetailGeneration) return;
      setState(
        () => _selectedCard = {
          ...response['data'] as Map<String, dynamic>,
          'reference': reference,
        },
      );
      _loadCards();
    } catch (error) {
      if (mounted && generation == _cardDetailGeneration) {
        setState(
          () => _cardsError = 'Unable to retrieve this card. Please try again.',
        );
      }
    } finally {
      if (mounted && generation == _cardDetailGeneration)
        setState(() => _cardDetailsLoading = false);
    }
  }

  Widget _selectedCardPanel() => VirtualCardPanel(
    card: _selectedCard!,
    onFund: () => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CardFundingDialog(
        reference: '${_selectedCard!['reference']}',
        api: _api,
        session: _fundingSessions.putIfAbsent(
          '${_selectedCard!['reference']}',
          () => {},
        ),
        onFunded: () => _viewCard('${_selectedCard!['reference']}'),
      ),
    ),
    onRefresh: () => _viewCard('${_selectedCard!['reference']}'),
    onClose: () {},
    showCardFace: false,
  );

  Widget _myCardsPanel() {
    final card = _selectedCard;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'My cards',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: _cardsLoading ? null : _loadCards,
              child: Text(_cardsLoading ? 'Loading…' : 'Refresh cards'),
            ),
            if (_cardsError != null)
              Text(_cardsError!, style: const TextStyle(color: Colors.red)),
            if (_cards.isEmpty && !_cardsLoading)
              const Text('Your cards will appear here after you create one.'),
            for (final item in _cards)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: CardNetwork(
                        brand: '${item['brand'] ?? ''}',
                        color: primaryColor,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item['network_label'] ?? item['brand'] ?? 'USD virtual card'}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text('${item['card_name'] ?? ''}'),
                          Text(
                            '${item['provider_status'] ?? item['status'] ?? 'pending'}',
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _cardDetailsLoading
                          ? null
                          : () => _viewCard('${item['reference']}'),
                      child: const Text('View card'),
                    ),
                  ],
                ),
              ),
            if (_cardDetailsLoading) const LinearProgressIndicator(),
            if (card != null)
              VirtualCardPanel(
                card: card,
                onFund: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => CardFundingDialog(
                    reference: '${card['reference']}',
                    api: _api,
                    session: _fundingSessions.putIfAbsent(
                      '${card['reference']}',
                      () => {},
                    ),
                    onFunded: () => _viewCard('${card['reference']}'),
                  ),
                ),
                onRefresh: () => _viewCard('${card['reference']}'),
                onClose: () => setState(() => _selectedCard = null),
              ),
            TextButton(
              onPressed: () {
                setState(() {
                  result = null;
                  _showCreateCard = !_showCreateCard;
                });
                _loadCardPricing();
              },
              child: Text(
                _showCreateCard ? 'Cancel new card' : 'Create a new card',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadGiftOrders() async {
    setState(() => _giftLoading = true);
    try {
      final orders = await _api.getList(
        '/services/gift-cards/orders/',
        context: context,
      );
      if (mounted) setState(() => _giftOrders = orders);
    } catch (e) {
      if (mounted) {
        snack_error(
          message: 'Unable to load gift-card orders. Please refresh.',
          context: context,
        );
      }
    } finally {
      if (mounted) setState(() => _giftLoading = false);
    }
  }

  Future<void> _checkGiftOrder(String reference) async {
    setState(() => _giftLoading = true);
    try {
      final response = await _api.getObject(
        '/services/gift-cards/orders/${Uri.encodeComponent(reference)}/',
        context: context,
      );
      if (mounted) {
        setState(() => result = Map<String, dynamic>.from(response['data']));
        _scheduleGiftCheck();
        _loadGiftOrders();
      }
    } catch (e) {
      if (mounted) {
        snack_error(
          message: 'Unable to check this gift card. Please try again.',
          context: context,
        );
      }
    } finally {
      if (mounted) setState(() => _giftLoading = false);
    }
  }

  void _scheduleGiftCheck() {
    _giftTimer?.cancel();
    if (mounted &&
        result?['status'] == 'pending' &&
        result?['reference'] != null) {
      final reference = '${result!['reference']}';
      _giftTimer = Timer(const Duration(seconds: 30), () {
        if (mounted) _checkGiftOrder(reference);
      });
    }
  }

  String itemId(dynamic item) =>
      '${item['item_id'] ?? item['biller_id'] ?? item['operator_id'] ?? item['code'] ?? item['bank_code'] ?? item['location_code'] ?? item['id']}';
  String itemName(dynamic item) =>
      '${item['name'] ?? item['biller_name'] ?? item['item_name'] ?? item['title'] ?? item['country'] ?? item['bank_name'] ?? item['location_name'] ?? item['package_name'] ?? itemId(item)}';

  Future<void> _onPrimary(String? value) async {
    final generation = ++_catalogGeneration;
    setState(() {
      primaryId = value;
      secondaryId = null;
      tertiaryId = null;
      secondary = [];
      tertiary = [];
    });
    if (value == null) return;
    String? path;
    if (widget.service == PayvesselService.betting) {
      path = '/services/betting/?biller_id=$value';
    }
    if (widget.service == PayvesselService.giftCard) {
      path = '/services/gift-cards/?country_code=$value';
    }
    if (widget.service == PayvesselService.esim) {
      path = '/services/esim/?location_code=$value';
    }
    if (path == null) {
      return;
    }
    setState(() => loading = true);
    try {
      final items = await _api.getList(path, context: context);
      if (!mounted || generation != _catalogGeneration) return;
      secondary = items;
    } catch (e) {
      if (mounted && generation == _catalogGeneration) {
        snack_error(
          message: e.toString().replaceFirst('Exception: ', ''),
          context: context,
        );
      }
    } finally {
      if (mounted && generation == _catalogGeneration) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _onSecondary(String? value) async {
    setState(() {
      secondaryId = value;
      tertiaryId = null;
      tertiary = [];
    });
    if (widget.service != PayvesselService.giftCard || value == null) return;
    setState(() => loading = true);
    try {
      tertiary = await _api.getList(
        '/services/gift-cards/?operator_id=$value',
        context: context,
      );
      if (!mounted) return;
      final defaultProduct =
          tertiary.where((p) => p['kind'] == 'amount').firstOrNull ??
          tertiary.firstOrNull;
      _giftLine = defaultProduct?['line_id'];
      _giftKind = 'amount';
      for (final key in _controllers.keys.where((k) => k.startsWith('game_'))) {
        _controllers[key]!.clear();
      }
    } catch (e) {
      if (mounted) {
        snack_error(
          message: e.toString().replaceFirst('Exception: ', ''),
          context: context,
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget field(
    String label,
    String key, {
    TextInputType? keyboard,
    bool secret = false,
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      style: const TextStyle(fontSize: 14, height: 1.2),
      controller: c(key),
      readOnly: key == 'account_name',
      onChanged:
          widget.service == PayvesselService.card &&
              (key == 'first_name' || key == 'last_name')
          ? (_) => setState(() {})
          : key == 'account'
          ? (_) {
              setState(() {
                c('account_name').clear();
                _verifiedAccount = null;
              });
              if (c('account').text.length == 10) _verifyAccount();
            }
          : null,
      obscureText: secret,
      keyboardType: keyboard,
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xfff8fafc),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
    ),
  );

  Widget _giftImage(dynamic item, double size) {
    final raw = item['image'] ?? item['logo_url'] ?? item['logo'];
    final url = raw is String && raw.startsWith('//') ? 'https:$raw' : raw;
    final uri = url is String ? Uri.tryParse(url) : null;
    Widget fallback() => SizedBox(
      width: size,
      height: size,
      child: Icon(Icons.card_giftcard, color: primaryColor),
    );
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return fallback();
    }
    return CachedNetworkImage(
      imageUrl: url as String,
      width: size,
      height: size,
      fit: BoxFit.contain,
      placeholder: (_, _) => fallback(),
      errorWidget: (_, _, _) => fallback(),
    );
  }

  Widget dropdown(
    String label,
    List<dynamic> items,
    String? value,
    ValueChanged<String?> onChanged, {
    String idKey = '',
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      isDense: true,
      iconSize: 20,
      style: TextStyle(fontSize: 14, height: 1.2, color: black),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelText: label,
        filled: true,
        fillColor: const Color(0xfff8fafc),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      items: items.map((item) {
        final id = idKey.isEmpty ? itemId(item) : '${item[idKey]}';
        final suffix = item['price_naira'] ?? item['ngn'];
        return DropdownMenuItem(
          value: id,
          child: Row(
            children: [
              if ((widget.service == PayvesselService.betting &&
                      label == 'Betting provider') ||
                  widget.service == PayvesselService.esim) ...[
                ServiceCatalogImage(
                  item: item as Map,
                  name: itemName(item),
                  country:
                      widget.service == PayvesselService.esim &&
                      label == 'Destination',
                ),
                const SizedBox(width: 10),
              ],
              if (widget.service == PayvesselService.giftCard &&
                  label != 'Country') ...[
                _giftImage(item, 32),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  '${itemName(item)}${suffix != null ? ' · ₦$suffix' : ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? '$label is required' : null,
    ),
  );

  Widget _catalogPicker(
    String label,
    List<dynamic> items,
    String? value,
    ValueChanged<String?> onChanged, {
    bool country = false,
    bool packages = false,
    String idKey = '',
  }) => ServiceCatalogPicker(
    label: label,
    items: items,
    value: value,
    onChanged: onChanged,
    idOf: (item) => idKey.isEmpty ? itemId(item) : '${item[idKey]}',
    nameOf: itemName,
    country: country,
    packages: packages,
    loading: loading,
  );

  List<Widget> _serviceFields() {
    switch (widget.service) {
      case PayvesselService.betting:
        return [
          const Text(
            'Choose your provider',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Send a top-up directly to your betting account.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 24),
          _catalogPicker('Betting provider', primary, primaryId, _onPrimary),
          dropdown('Product', secondary, secondaryId, _onSecondary),
          field('Betting account ID', 'account'),
          field('Amount', 'amount', keyboard: TextInputType.number),
        ];
      case PayvesselService.giftCard:
        return [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Buy')),
              ButtonSegment(value: true, label: Text('My orders')),
            ],
            selected: {_giftOrdersVisible},
            onSelectionChanged: (s) =>
                setState(() => _giftOrdersVisible = s.first),
          ),
          const SizedBox(height: 16),
          if (_giftOrdersVisible) ...[
            TextButton(
              onPressed: _giftLoading ? null : _loadGiftOrders,
              child: const Text('Refresh orders'),
            ),
            for (final order in _giftOrders)
              ListTile(
                title: Text('${order['name']}'),
                subtitle: Text('${order['status']}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _giftLoading
                    ? null
                    : () => _checkGiftOrder('${order['reference']}'),
              ),
            const SizedBox(height: 16),
          ] else ...[
            if (secondaryId == null) ...[
              GiftCatalogGrid(
                items: secondary,
                nameOf: itemName,
                onSelect: loading ? null : (item) => _onSecondary(itemId(item)),
              ),
            ] else
              TextButton.icon(
                onPressed: () => setState(() {
                  secondaryId = null;
                  tertiaryId = null;
                  tertiary = [];
                }),
                icon: const Icon(Icons.arrow_back),
                label: const Text('All games & brands'),
              ),
            if (secondaryId != null)
              for (final brand in secondary.where(
                (item) => itemId(item) == secondaryId,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: _giftImage(brand, 110),
                ),
            if (tertiary.any((p) => p['line_id'] != null)) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final line in {
                      for (final p in tertiary) p['line_id']: p,
                    }.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${line['line_name']}'),
                          selected: _giftLine == line['line_id'],
                          onSelected: (_) => setState(() {
                            _giftLine = line['line_id'];
                            tertiaryId = null;
                            _giftKind = 'amount';
                            for (final key in _controllers.keys.where(
                              (k) => k.startsWith('game_'),
                            )) {
                              _controllers[key]!.clear();
                            }
                          }),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final r in _giftRequirements)
                if ((r['options'] as List?)?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('$_giftLine-${r['field']}'),
                      isExpanded: true,
                      isDense: true,
                      iconSize: 20,
                      style: TextStyle(fontSize: 14, height: 1.2, color: black),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        labelText: '${r['label'] ?? r['field']}',
                      ),
                      items: [
                        for (final o in r['options'])
                          DropdownMenuItem(
                            value: '${o is Map ? o['value'] : o}',
                            child: Text(
                              '${o is Map ? (o['label'] ?? o['name'] ?? o['value']) : o}',
                            ),
                          ),
                      ],
                      onChanged: (v) => c('game_${r['field']}').text = v ?? '',
                      validator: (v) =>
                          r['required'] != false && (v == null || v.isEmpty)
                          ? 'Please select ${r['label'] ?? r['field']}'
                          : null,
                    ),
                  )
                else
                  field(
                    '${r['label'] ?? r['field']}',
                    'game_${r['field']}',
                    required: r['required'] != false,
                  ),
              Wrap(
                spacing: 8,
                children: [
                  for (final kind in ['amount', 'pack'])
                    ChoiceChip(
                      label: Text(
                        '${kind == 'amount' ? 'Top-up amounts' : 'Packs & bundles'} (${_giftLineProducts.where((p) => p['kind'] == kind).length})',
                      ),
                      selected: _giftKind == kind,
                      onSelected: (_) => setState(() {
                        _giftKind = kind;
                        tertiaryId = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (!loading &&
                  !_giftLineProducts.any((p) => p['kind'] == _giftKind))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No options in this category. Try the other category.',
                  ),
                ),
              for (final p in _giftLineProducts.where(
                (p) => p['kind'] == _giftKind,
              ))
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: tertiaryId == itemId(p)
                          ? primaryColor
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: ListTile(
                    title: Text(itemName(p)),
                    trailing: Text(
                      '₦${p['ngn']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    selected: tertiaryId == itemId(p),
                    onTap: () => setState(() => tertiaryId = itemId(p)),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Check your player ID and region carefully. Top-ups go directly to the account entered. Gift-card codes appear in My orders.',
                ),
              ),
            ] else if (secondaryId != null)
              for (final product in tertiary)
                Card(
                  color: Colors.white,
                  child: ListTile(
                    title: Text(itemName(product)),
                    trailing: Text(
                      '₦${product['ngn'] ?? product['price_naira'] ?? ''}',
                    ),
                    selected: tertiaryId == itemId(product),
                    selectedTileColor: lightPrimaryColor,
                    onTap: loading
                        ? null
                        : () => setState(() => tertiaryId = itemId(product)),
                  ),
                ),
          ],
        ];
      case PayvesselService.esim:
        return [
          const Text(
            'Where are you travelling?',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a destination and a data plan for your trip.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 24),
          _catalogPicker(
            'Destination',
            primary,
            primaryId,
            _onPrimary,
            country: true,
          ),
          if (primaryId != null)
            _catalogPicker(
              'Data package',
              secondary,
              secondaryId,
              (v) => setState(() => secondaryId = v),
              idKey: 'package_code',
              packages: true,
            ),
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Text(
              'Check that your phone supports eSIM and is network unlocked before purchasing.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ),
        ];
      case PayvesselService.transfer:
        return [
          _catalogPicker(
            'Bank',
            primary,
            primaryId,
            (v) => setState(() {
              primaryId = v;
              c('account_name').clear();
              _verifiedAccount = null;
            }),
          ),
          field('Account number', 'account', keyboard: TextInputType.number),
          field('Account name', 'account_name'),
          OutlinedButton(
            onPressed: _verifyingAccount ? null : _verifyAccount,
            child: Text(_verifyingAccount ? 'Verifying…' : 'Verify account'),
          ),
          const SizedBox(height: 16),
          field('Amount', 'amount', keyboard: TextInputType.number),
          field('Narration', 'narration', required: false),
          const Text(
            'If left blank, Blot services will be used.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ];
      case PayvesselService.card:
        return [
          _classicCardPreview(),
          const SizedBox(height: 24),
          const Text(
            'Get your Blotpay Card',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create a USD virtual card for online shopping and subscriptions around the world.',
            style: TextStyle(color: Colors.black54, height: 1.6),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            children: [
              Chip(
                avatar: Icon(Icons.public, size: 18),
                label: Text('Global'),
                backgroundColor: lightPrimaryColor,
              ),
              Chip(
                avatar: Icon(Icons.shield_outlined, size: 18),
                label: Text('Secure'),
                backgroundColor: lightPrimaryColor,
              ),
              Chip(
                avatar: Icon(Icons.bolt, size: 18),
                label: Text('Instant'),
                backgroundColor: lightPrimaryColor,
              ),
            ],
          ),
          const SizedBox(height: 24),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'VISA',
                label: Text('Visa'),
                icon: Icon(Icons.credit_card),
              ),
              ButtonSegment(
                value: 'MASTERCARD',
                label: Text('Mastercard'),
                icon: Icon(Icons.credit_card),
              ),
            ],
            selected: {_cardBrand},
            onSelectionChanged: loading
                ? null
                : (values) => setState(() => _cardBrand = values.first),
          ),
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Personal details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use your legal name and details as shown on your identity document.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: field('First name', 'first_name')),
              const SizedBox(width: 10),
              Expanded(child: field('Last name', 'last_name')),
            ],
          ),
          field('Email', 'email', keyboard: TextInputType.emailAddress),
          field('Phone', 'phone', keyboard: TextInputType.phone),
          Row(
            children: [
              Expanded(
                child: field('BVN', 'bvn', keyboard: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: field('NIN', 'nin', keyboard: TextInputType.number),
              ),
            ],
          ),
          FormField<String>(
            validator: (_) =>
                _cardImage == null ? 'Upload your identity document' : null,
            builder: (field) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Identity document (JPEG or PNG, maximum 5 MB)'),
                  const Text(
                    'Upload a clear photo of your identity document for card verification.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  OutlinedButton.icon(
                    onPressed: loading || _readingCardImage
                        ? null
                        : () => _pickCardDocument(field),
                    icon: const Icon(Icons.upload_file),
                    label: Text(
                      _readingCardImage
                          ? 'Reading document…'
                          : _cardImageName ?? 'Choose identity document',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (field.hasError)
                    Text(
                      field.errorText!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
          field('Date of birth (YYYY-MM-DD)', 'dob'),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Billing address',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: field('State', 'state')),
              const SizedBox(width: 10),
              Expanded(child: field('LGA', 'lga')),
            ],
          ),
          field('Street address', 'street'),
          field('Postal code', 'postal'),
          _cardCostSummary(),
          const SizedBox(height: 20),
        ];
      case PayvesselService.palmpay:
        return [
          field('Enter amount', 'amount', keyboard: TextInputType.number),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final amount in [
                500,
                1000,
                1500,
                2000,
                3000,
                5000,
                10000,
                20000,
              ])
                ActionChip(
                  label: Text('₦$amount'),
                  onPressed: () => setState(() => c('amount').text = '$amount'),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Your payment account is valid for 30 minutes. Transfer the exact amount before it expires.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
        ];
    }
  }

  Future<void> _pickCardDocument(FormFieldState<String> field) async {
    if (_readingCardImage || loading) return;
    setState(() => _readingCardImage = true);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw const FormatException(
          'Choose an identity document no larger than 5 MB.',
        );
      }
      final bytes = await file.readAsBytes();
      final png =
          bytes.length > 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;
      final jpeg =
          bytes.length > 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      if (!png && !jpeg) {
        throw const FormatException('Choose a JPEG or PNG identity document.');
      }
      if (!mounted || !field.mounted) return;
      setState(() {
        _cardImage =
            'data:image/${png ? 'png' : 'jpeg'};base64,${base64Encode(bytes)}';
        _cardImageName = file.name;
      });
      field.didChange(_cardImage);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is FormatException
                  ? error.message
                  : 'Unable to read identity document. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _readingCardImage = false);
    }
  }

  Widget _classicCardPreview() => IssuedCardFace(
    name:
        [
          c('first_name').text,
          c('last_name').text,
        ].where((part) => part.isNotEmpty).join(' ').isEmpty
        ? 'YOUR NAME'
        : [
            c('first_name').text,
            c('last_name').text,
          ].where((part) => part.isNotEmpty).join(' '),
    number: '•••• •••• •••• ••••',
    brand: _cardBrand,
  );

  Widget _cardCostSummary() {
    Widget row(String label, String amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xfff8fafc),
        border: Border.all(color: const Color(0xffe4e7ec)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Card setup cost',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (_cardPricing != null) ...[
            row('Creation fee (USD)', '\$${_cardPricing!['customer_fee_usd']}'),
            row(
              'Opening balance (USD)',
              '\$${_cardPricing!['initial_balance_usd']}',
            ),
            row('Total (USD)', '\$${_cardPricing!['total_usd']}'),
            row('Exchange rate / \$1', '₦${_cardPricing!['exchange_rate']}'),
            const Divider(),
            row('Total to pay', '₦${_cardPricing!['total_ngn']}'),
          ] else
            const Text('Load the current price to continue.'),
          const SizedBox(height: 12),
          const Text(
            'Charged from your NGN wallet when you submit the request. Includes a \$2 opening card balance. If card creation fails, the full payment is refunded.',
            style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.5),
          ),
          TextButton(
            onPressed: loading || _pricingLoading || result != null
                ? null
                : _loadCardPricing,
            child: Text(_pricingLoading ? 'Loading price…' : 'Refresh price'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (loading || _readingCardImage || _authorizationOpen) return;
    if (widget.service == PayvesselService.card &&
        (_cardPricing == null || _pricingLoading || result != null)) {
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (widget.service == PayvesselService.transfer &&
        (_verifyingAccount ||
            _verifiedAccount != '$primaryId:${c('account').text.trim()}')) {
      snack_error(
        message: 'Verify the bank account before continuing.',
        context: context,
      );
      return;
    }
    if (widget.service == PayvesselService.giftCard && tertiaryId == null) {
      snack_error(
        message: 'Please select an amount or pack.',
        context: context,
      );
      return;
    }
    if (widget.service == PayvesselService.palmpay) {
      try {
        await _submitAuthorized('');
      } catch (error) {
        if (mounted) {
          snack_error(
            message: error.toString().replaceFirst('Exception: ', ''),
            context: context,
          );
        }
      }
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
    if (!mounted || loading) return false;
    setState(() => loading = true);
    try {
      String endpoint;
      Map<String, dynamic> payload;
      switch (widget.service) {
        case PayvesselService.betting:
          endpoint = '/services/betting/order/';
          payload = {
            'biller_id': primaryId,
            'item_id': secondaryId,
            'recharge_account': c('account').text,
            'amount': int.parse(c('amount').text),
            'transaction_pin': pin,
            'channel': 'App',
          };
          break;
        case PayvesselService.giftCard:
          endpoint = '/services/gift-cards/order/';
          _giftRequestRef ??= List.generate(
            16,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
          payload = {
            'client_reference': _giftRequestRef,
            'player_fields': _giftPlayer,
            'operator_id': secondaryId,
            'product_id': tertiaryId,
            'expected_total_ngn': tertiary.firstWhere(
              (p) => '${p['id']}' == tertiaryId,
            )['ngn'],
            'transaction_pin': pin,
            'channel': 'App',
          };
          break;
        case PayvesselService.esim:
          endpoint = '/services/esim/order/';
          payload = {
            'package_code': secondaryId,
            'transaction_pin': pin,
            'channel': 'App',
          };
          break;
        case PayvesselService.transfer:
          endpoint = '/services/transfers/order/';
          payload = {
            'bank_code': primaryId,
            'account_number': c('account').text,
            'account_name': c('account_name').text,
            'amount': c('amount').text,
            'narration': c('narration').text.trim().isEmpty
                ? 'Blot services'
                : c('narration').text.trim(),
            'transaction_pin': pin,
            'channel': 'App',
          };
          break;
        case PayvesselService.card:
          endpoint = '/services/cards/';
          payload = {
            'first_name': c('first_name').text,
            'last_name': c('last_name').text,
            'email': c('email').text,
            'phone': c('phone').text,
            'bvn': c('bvn').text.isEmpty ? null : c('bvn').text,
            'nin': c('nin').text.isEmpty ? null : c('nin').text,
            'dob': c('dob').text,
            'image': _cardImage,
            'state': c('state').text,
            'lga': c('lga').text,
            'street': c('street').text,
            'postal_code': c('postal').text,
            'brand': _cardBrand,
            'pricing_token': _cardPricing!['pricing_token'],
            'currency': 'USD',
            'transaction_pin': pin,
            'channel': 'App',
          }..removeWhere((k, v) => v == null);
          break;
        case PayvesselService.palmpay:
          endpoint = '/palmpay/dynamic-account/';
          payload = {
            'amount': c('amount').text,
            'expires_in': _palmpayExpiresIn,
          };
          break;
      }
      if (widget.service == PayvesselService.transfer) {
        final response = await _api.getObject(
          '/services/transfers/pricing/?amount=${Uri.encodeQueryComponent('${payload['amount']}')}',
          context: context,
        );
        if (!mounted) return false;
        final price = response['data'];
        final approved = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Review transfer'),
            content: Text(
              'Transfer ₦${payload['amount']} to ${payload['account_name']}\nService fee: ₦${price['fee_ngn']}\nTotal from wallet: ₦${price['total_ngn']}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Confirm transfer'),
              ),
            ],
          ),
        );
        if (approved != true || !mounted) return false;
        payload['expected_total_ngn'] = price['total_ngn'];
      }
      if (widget.service == PayvesselService.giftCard &&
          _giftRequirements.isNotEmpty &&
          result?['reference'] == null) {
        final verified = await _api.post('/services/gift-cards/validate/', {
          'operator_id': secondaryId,
          'product_id': tertiaryId,
          'player_fields': _giftPlayer,
        }, context);
        if (!mounted) return false;
        final player = verified['data'] as Map;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Confirm game account'),
            content: Text(
              'Fund ${player['player_name'] ?? 'this player'}${player['region'] == null ? '' : ' (${player['region']})'}?\n${_giftPlayer.values.join(' · ')}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return false;
      }
      final response = await _api.post(endpoint, payload, context);
      if (mounted) {
        setState(
          () => result = response['data'] is Map<String, dynamic>
              ? response['data']
              : {'data': response['data']},
        );
        if (widget.service == PayvesselService.palmpay) {
          final payment = Map<String, dynamic>.from(result!);
          payment['amount'] ??= c('amount').text;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => InstantFundingPayment(account: payment),
            ),
          );
          if (!mounted) return true;
          setState(() => result = null);
        }
        if (widget.service == PayvesselService.card) {
          _showCreateCard = false;
          _cardImage = null;
          await _loadCards();
          if (mounted && result?['reference'] != null) {
            await _viewCard('${result!['reference']}');
          }
        }
        if (!mounted) return false;
        if (widget.service == PayvesselService.giftCard) {
          _loadGiftOrders();
          _scheduleGiftCheck();
        }
        if (widget.service == PayvesselService.esim &&
            result?['reference'] != null) {
          _pollEsim('${result!['reference']}');
        }
        snack_success(
          message: response['message'] ?? 'Request submitted',
          context: context,
        );
      }
      return true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resumeEsim() async {
    try {
      final response = await _api.getObject(
        '/services/esim/orders/',
        context: context,
      );
      final data = response['data'];
      if (!mounted || data is! Map) return;
      setState(() => result = Map<String, dynamic>.from(data));
      final status = _esimStatus.toLowerCase();
      if (status != 'completed' &&
          status != 'failed' &&
          result?['reference'] != null) {
        _pollEsim('${result!['reference']}');
      }
    } catch (_) {
      // Keep the eSIM catalogue usable if there is no previous order to restore.
    }
  }

  List<Map<String, dynamic>> get _esimProfiles {
    final direct = result?['profiles'];
    final order = result?['order'];
    final raw = direct is List
        ? direct
        : order is Map<String, dynamic> && order['profiles'] is List
        ? order['profiles'] as List
        : const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String get _esimStatus =>
      '${result?['provider_status'] ?? (result?['order'] is Map ? result!['order']['status'] : null) ?? result?['status'] ?? 'pending'}';

  Future<void> _pollEsim(String reference, {int maxAttempts = 24}) async {
    final generation = ++_pollGeneration;
    if (mounted) setState(() => polling = true);
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 5));
      if (!mounted || generation != _pollGeneration) return;
      try {
        final response = await _api.getObject(
          '/services/esim/orders/$reference/',
          context: context,
        );
        final data = response['data'];
        if (data is Map) {
          setState(() => result = Map<String, dynamic>.from(data));
        }
        final status = _esimStatus.toLowerCase();
        if (status == 'completed' || status == 'failed') break;
      } catch (_) {
        if (attempt == maxAttempts - 1 && mounted) {
          snack_error(
            message: 'Unable to refresh the eSIM status. Please try again.',
            context: context,
          );
        }
      }
    }
    if (mounted && generation == _pollGeneration) {
      setState(() => polling = false);
    }
  }

  Future<void> _openExternalLink(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        snack_error(message: 'Unable to open the link.', context: context);
      }
    }
  }

  Widget _resultPanel() {
    if (widget.service == PayvesselService.palmpay) {
      final accountNumber = '${result?['account_number'] ?? ''}';
      final checkoutUrl = '${result?['checkout_url'] ?? ''}';
      final expiresAt = DateTime.tryParse(
        '${result?['expires_at'] ?? ''}',
      )?.toLocal();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${result?['bank_name'] ?? 'PalmPay'}'),
              if (accountNumber.isNotEmpty) ...[
                SelectableText(
                  accountNumber,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SelectableText('${result?['account_name'] ?? ''}'),
                Text(
                  'Transfer exactly NGN ${result?['amount'] ?? ''} to this temporary account.',
                ),
              ] else
                const Text(
                  'Open secure checkout to get your payment account details.',
                ),
              const SizedBox(height: 8),
              if (expiresAt != null) ...[
                Text(
                  'Expires ${DateFormat('d MMM yyyy, h:mm a').format(expiresAt)} (local time)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
              ],
              const Text(
                'Your wallet will be credited after PalmPay confirms payment.',
              ),
              if (result?['reference'] != null)
                SelectableText('Reference: ${result!['reference']}'),
              if (checkoutUrl.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _openExternalLink(checkoutUrl),
                  icon: const Icon(LucideIcons.externalLink),
                  label: const Text('Open secure checkout'),
                ),
            ],
          ),
        ),
      );
    }
    if (widget.service == PayvesselService.giftCard) {
      final codes = result?['codes'] is List ? result!['codes'] as List : [];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${result?['message'] ?? result?['status'] ?? 'Gift card order submitted'}',
              ),
              if (result?['status'] == 'confirmed' ||
                  result?['status'] == 'reversed')
                TextButton(
                  onPressed: () => setState(() {
                    _giftRequestRef = null;
                    result = null;
                  }),
                  child: const Text('Make another purchase'),
                ),
              if (result?['reference'] != null) ...[
                SelectableText('Reference: ${result!['reference']}'),
                TextButton(
                  onPressed: _giftLoading
                      ? null
                      : () => _checkGiftOrder('${result!['reference']}'),
                  child: const Text('Check status'),
                ),
              ],
              for (final code in codes.whereType<Map>()) ...[
                const Divider(),
                SelectableText('Code: ${code['code'] ?? ''}'),
                if (code['serial'] != null)
                  SelectableText('Serial: ${code['serial']}'),
                if (code['expiry'] != null) Text('Expiry: ${code['expiry']}'),
              ],
            ],
          ),
        ),
      );
    }
    if (widget.service != PayvesselService.esim) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: green.withValues(alpha: .3)),
        ),
        child: Column(
          children: [
            Icon(LucideIcons.circleCheck, color: green, size: 34),
            const SizedBox(height: 8),
            const Text(
              'Request submitted successfully',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (result!['account_number'] != null)
              Text(
                '${result!['account_number']}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primaryColor.withValues(alpha: .22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'eSIM status',
                      style: TextStyle(color: Colors.black54),
                    ),
                    Text(
                      _esimStatus.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: polling || result?['reference'] == null
                    ? null
                    : () =>
                          _pollEsim('${result!['reference']}', maxAttempts: 1),
                icon: polling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 18),
                label: Text(polling ? 'Checking' : 'Refresh'),
              ),
            ],
          ),
          if (_esimProfiles.isEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Your eSIM is being provisioned. The QR code and activation link will appear here automatically.',
            ),
          ],
          ..._esimProfiles.map(
            (profile) => Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(),
                  if (profile['qr_code_url'] != null)
                    Center(
                      child: CachedNetworkImage(
                        imageUrl: '${profile['qr_code_url']}',
                        width: 220,
                        height: 220,
                        fit: BoxFit.contain,
                        errorWidget: (_, __, ___) =>
                            const Icon(LucideIcons.imageOff, size: 44),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (profile['iccid'] != null)
                    Text('ICCID: ${profile['iccid']}'),
                  if (profile['ac'] != null)
                    SelectableText('Activation code: ${profile['ac']}'),
                  if (profile['apn'] != null) Text('APN: ${profile['apn']}'),
                  if (profile['short_url'] != null) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () =>
                          _openExternalLink('${profile['short_url']}'),
                      icon: const Icon(LucideIcons.externalLink),
                      label: const Text('Open activation link'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.service == PayvesselService.palmpay) {
      return FundingAmountPage(
        title: 'Instant Funding',
        minimumAmount: 100,
        amountNote: 'A 1.2% fee is deducted from the amount you send.',
        onSubmit: (amount) async {
          c('amount').text = amount;
          try {
            await _submitAuthorized('');
          } catch (error) {
            if (mounted)
              snack_error(
                message: error.toString().replaceFirst('Exception: ', ''),
                context: context,
              );
          }
        },
      );
    }
    if (widget.service == PayvesselService.card && !_showCreateCard) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('Virtual Card'),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            children: [
              if (_cards.isNotEmpty) ...[
                SavedCardCarousel(
                  cards: _cards,
                  selected: _selectedCard,
                  onChanged: _viewCard,
                ),
                if (_cardDetailsLoading) const LinearProgressIndicator(),
                if (_cardsError != null) Text(_cardsError!),
                if (_selectedCard != null) _selectedCardPanel(),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => setState(() {
                    result = null;
                    _showCreateCard = true;
                  }),
                  child: const Text('Create another card'),
                ),
                TextButton(
                  onPressed: _loadCards,
                  child: const Text('Refresh cards'),
                ),
              ] else if (_cardsLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (_cardsError != null) Text(_cardsError!),
                VirtualCardLanding(
                  onCreate: () => setState(() {
                    result = null;
                    _showCreateCard = true;
                  }),
                  onRefresh: _loadCards,
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: myLightGrey,
      appBar: AppBar(
        backgroundColor: myLightGrey,
        surfaceTintColor: myLightGrey,
        title: Text(title),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
              children: [
                if (widget.service == PayvesselService.palmpay) ...[
                  const Text(
                    "Fund your wallet",
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Enter an amount to generate your payment details.",
                    style: TextStyle(color: Colors.black54),
                  ),
                ] else if (widget.service == PayvesselService.giftCard) ...[
                  const Text(
                    "Gift Cards & Games",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Buy vouchers and top up your favourite games instantly.",
                    style: TextStyle(color: Colors.black54),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryColor, const Color(0xff2371cc)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(LucideIcons.shieldCheck, color: white),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  color: white.withValues(alpha: .8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                if (widget.service != PayvesselService.giftCard)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: lightPrimaryColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: .2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.info, color: primaryColor),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Transactions are protected by your PIN and reconciled through verified provider updates.',
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                if (widget.service == PayvesselService.card) ...[
                  _myCardsPanel(),
                  const SizedBox(height: 18),
                ],
                if (widget.service != PayvesselService.card ||
                    (result == null && (_cards.isEmpty || _showCreateCard)))
                  Form(
                    key: _formKey,
                    child: Container(
                      padding: EdgeInsets.all(
                        widget.service == PayvesselService.giftCard ? 0 : 20,
                      ),
                      decoration: BoxDecoration(
                        color: white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          ..._serviceFields(),
                          if (!(widget.service == PayvesselService.giftCard &&
                              (_giftOrdersVisible || secondaryId == null)))
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                onPressed:
                                    loading ||
                                        (widget.service ==
                                                PayvesselService.card &&
                                            (_cardPricing == null ||
                                                _pricingLoading ||
                                                result != null))
                                    ? null
                                    : _submit,
                                child: loading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        widget.service ==
                                                PayvesselService.palmpay
                                            ? 'Generate Account'
                                            : widget.service ==
                                                      PayvesselService.card &&
                                                  _cardPricing != null
                                            ? 'Pay ₦${_cardPricing!['total_ngn']} & create card'
                                            : 'Continue',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (result != null &&
                    widget.service != PayvesselService.card) ...[
                  const SizedBox(height: 18),
                  _resultPanel(),
                ],
              ],
            ),
          ),
          if (widget.service == PayvesselService.giftCard &&
              (loading || _giftLoading))
            Positioned.fill(
              child: AbsorbPointer(
                child: ColoredBox(
                  color: Colors.white.withValues(alpha: .88),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: primaryColor),
                        const SizedBox(height: 16),
                        Text(
                          _giftOrdersVisible
                              ? 'Loading your orders…'
                              : 'Loading games & gift cards…',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
