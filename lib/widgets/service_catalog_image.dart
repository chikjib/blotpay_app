import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Catalogue artwork shared by the betting and travel eSIM selectors.
class ServiceCatalogImage extends StatelessWidget {
  final Map<dynamic, dynamic> item;
  final String name;
  final bool country;
  final double size;

  const ServiceCatalogImage({
    super.key,
    required this.item,
    required this.name,
    this.country = false,
    this.size = 32,
  });

  String? get _imageUrl {
    final keys = country
        ? [
            'flag_url',
            'country_flag',
            'flag',
            'image',
            'image_url',
            'logo_url',
            'logo',
          ]
        : [
            'logo_url',
            'logo',
            'image',
            'image_url',
            'biller_logo',
            'provider_logo',
            'icon',
          ];
    for (final key in keys) {
      dynamic raw = item[key];
      if (raw is Map) raw = raw['url'] ?? raw['src'];
      if (raw is! String || raw.trim().isEmpty) continue;
      final value = raw.trim();
      final url = value.startsWith('//') ? 'https:$value' : value;
      final uri = Uri.tryParse(url);
      if (uri != null &&
          ['https', 'http'].contains(uri.scheme) &&
          uri.host.isNotEmpty) {
        return url;
      }
    }
    return null;
  }

  String? get _flag {
    final kind = '${item['type'] ?? item['location_type'] ?? ''}'.toLowerCase();
    if (item['is_regional'] == true ||
        ['region', 'regional', 'global'].contains(kind) ||
        [
          'africa',
          'asia',
          'europe',
          'north america',
          'south america',
          'oceania',
          'global',
          'worldwide',
        ].contains(name.trim().toLowerCase())) {
      return null;
    }
    for (final key in ['flag_emoji', 'country_flag', 'flag']) {
      final value = item[key];
      if (value is String &&
          value.runes.length == 2 &&
          value.runes.every((r) => r >= 0x1f1e6 && r <= 0x1f1ff)) {
        return value;
      }
    }
    for (final key in [
      'country_code',
      'iso2',
      'iso_code',
      'location_code',
      'code',
    ]) {
      final code = '${item[key] ?? ''}'.trim().toUpperCase();
      // Regional and global plans should not be labelled as a single country.
      if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) {
        continue;
      }
      if (['EU', 'UN', 'WW'].contains(code)) return null;
      return String.fromCharCodes(code.codeUnits.map((c) => c + 0x1f1a5));
    }
    return null;
  }

  Widget _fallback(BuildContext context) {
    final flag = country ? _flag : null;
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words
        .take(2)
        .map((w) => String.fromCharCode(w.runes.first))
        .join();
    return ColoredBox(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
      child: Center(
        child: flag != null
            ? Text(flag, style: TextStyle(fontSize: size * 0.7))
            : country || initials.isEmpty
            ? Icon(
                country ? Icons.public : Icons.sports_soccer,
                size: size * 0.65,
              )
            : Text(
                initials.toUpperCase(),
                style: TextStyle(
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = _imageUrl;
    final fallback = _fallback(context);
    return Semantics(
      label: country ? '$name flag' : '$name logo',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox.square(
          dimension: size,
          child: url == null
              ? fallback
              : Uri.parse(url).path.toLowerCase().endsWith('.svg')
              ? SvgPicture.network(
                  url,
                  fit: BoxFit.contain,
                  placeholderBuilder: (_) => fallback,
                  errorBuilder: (_, _, _) => fallback,
                )
              : CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => fallback,
                  errorWidget: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}
