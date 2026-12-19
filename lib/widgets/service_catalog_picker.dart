import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'service_catalog_image.dart';

class ServiceCatalogPicker extends StatelessWidget {
  final String label;
  final List<dynamic> items;
  final String? value;
  final String Function(dynamic) idOf;
  final String Function(dynamic) nameOf;
  final ValueChanged<String?> onChanged;
  final bool country;
  final bool packages;
  final bool loading;

  const ServiceCatalogPicker({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.idOf,
    required this.nameOf,
    required this.onChanged,
    this.country = false,
    this.packages = false,
    this.loading = false,
  });

  String description(dynamic item) => [
    if (country)
      item['is_regional'] == true ? 'Regional coverage' : 'Country coverage',
    if (!country) item['provider_name'] ?? item['operator_name'],
    if (!country) item['data_volume_display'] ?? item['data_display'],
    if (item['validity_days'] != null)
      '${item['validity_days']} days'
    else if (item['validity'] != null)
      '${item['validity']}',
    if (packages && item['price_naira'] != null)
      '₦${NumberFormat('#,##0.##').format(num.tryParse('${item['price_naira']}') ?? 0)}',
  ].where((v) => v != null && '$v'.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    final selected = items.where((i) => idOf(i) == value).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: FormField<String>(
        key: ValueKey('$label:$value'),
        initialValue: selected == null ? null : value,
        validator: (v) => v == null ? 'Choose ${label.toLowerCase()}' : null,
        builder: (field) => InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading || items.isEmpty
              ? null
              : () async {
                  final choice = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (sheetContext) {
                      var query = '';
                      return StatefulBuilder(
                        builder: (context, update) {
                          final filtered = items
                              .where(
                                (i) => '${nameOf(i)} ${i['country_code'] ?? ''}'
                                    .toLowerCase()
                                    .contains(query),
                              )
                              .toList();
                          return Padding(
                            padding: EdgeInsets.only(
                              left: 20,
                              right: 20,
                              bottom: MediaQuery.viewInsetsOf(context).bottom,
                            ),
                            child: SizedBox(
                              height: MediaQuery.sizeOf(context).height * .65,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    label,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    decoration: InputDecoration(
                                      hintText: 'Search ${label.toLowerCase()}',
                                      prefixIcon: const Icon(Icons.search),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onChanged: (text) => update(
                                      () => query = text.trim().toLowerCase(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Expanded(
                                    child: filtered.isEmpty
                                        ? const Center(
                                            child: Text(
                                              'No matches. Try another search.',
                                            ),
                                          )
                                        : ListView.separated(
                                            itemCount: filtered.length,
                                            separatorBuilder: (_, _) =>
                                                const SizedBox(height: 8),
                                            itemBuilder: (context, index) {
                                              final item = filtered[index];
                                              final active =
                                                  idOf(item) == value;
                                              return ListTile(
                                                selected: active,
                                                selectedTileColor: const Color(
                                                  0xffeff5ff,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  side: BorderSide(
                                                    color: active
                                                        ? const Color(
                                                            0xff0a3a8b,
                                                          )
                                                        : const Color(
                                                            0xffe4e7ec,
                                                          ),
                                                  ),
                                                ),
                                                leading: ServiceCatalogImage(
                                                  item: item as Map,
                                                  name: nameOf(item),
                                                  country: country,
                                                  size: 20,
                                                ),
                                                title: Text(
                                                  nameOf(item),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                subtitle:
                                                    description(item).isEmpty
                                                    ? null
                                                    : Text(description(item)),
                                                trailing: Icon(
                                                  active
                                                      ? Icons.check_circle
                                                      : Icons.circle_outlined,
                                                  color: active
                                                      ? const Color(0xff0a3a8b)
                                                      : Colors.grey,
                                                ),
                                                onTap: () => Navigator.pop(
                                                  sheetContext,
                                                  idOf(item),
                                                ),
                                              );
                                            },
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                  if (choice != null && field.mounted) {
                    field.didChange(choice);
                    onChanged(choice);
                  }
                },
          child: InputDecorator(
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 18,
              ),
              labelText: label,
              errorText: field.errorText,
              filled: true,
              fillColor: const Color(0xfff8fafc),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              children: [
                if (selected != null) ...[
                  ServiceCatalogImage(
                    item: selected as Map,
                    name: nameOf(selected),
                    country: country,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loading
                            ? 'Loading options…'
                            : selected != null
                            ? nameOf(selected)
                            : items.isEmpty
                            ? 'No options available'
                            : 'Choose ${label.toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, height: 1.2),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.expand_more, color: Colors.black54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
