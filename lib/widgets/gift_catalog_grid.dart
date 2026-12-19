import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../styles/colors.dart';
import 'service_catalog_image.dart';

class GiftCatalogGrid extends StatefulWidget {
  final List<dynamic> items;
  final String Function(dynamic) nameOf;
  final ValueChanged<dynamic>? onSelect;
  const GiftCatalogGrid({
    super.key,
    required this.items,
    required this.nameOf,
    this.onSelect,
  });
  @override
  State<GiftCatalogGrid> createState() => _GiftCatalogGridState();
}

class _GiftCatalogGridState extends State<GiftCatalogGrid> {
  String query = '', category = 'All';
  String categoryOf(dynamic item) =>
      '${item['category_name'] ?? item['category'] ?? 'Gift cards & games'}';
  @override
  Widget build(BuildContext context) {
    final categories = {'All', ...widget.items.map(categoryOf)};
    final selected = categories.contains(category) ? category : 'All';
    final filtered = widget.items
        .where(
          (item) =>
              (selected == 'All' || categoryOf(item) == selected) &&
              widget.nameOf(item).toLowerCase().contains(query),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Search gift cards and games…',
            prefixIcon: const Icon(Icons.search),
            fillColor: lightPrimaryColor,
          ),
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
        ),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(entry),
                    selected: selected == entry,
                    selectedColor: primaryColor,
                    backgroundColor: lightPrimaryColor,
                    labelStyle: TextStyle(
                      color: selected == entry ? Colors.white : primaryColor,
                    ),
                    onSelected: (_) => setState(() => category = entry),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No matching gift cards or games.'),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3
                ? 2
                : 3;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 12,
                mainAxisExtent: 210 * MediaQuery.textScalerOf(context).scale(1),
              ),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final price = num.tryParse(
                  '${item['from_price'] ?? item['price_naira'] ?? ''}',
                );
                return Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: primaryColor.withValues(alpha: .15),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onSelect == null
                        ? null
                        : () => widget.onSelect!(item),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: lightPrimaryColor,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: ServiceCatalogImage(
                                item: item as Map,
                                name: widget.nameOf(item),
                                size: 44,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.nameOf(item),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: lightPrimaryColor,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              categoryOf(item),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            price == null
                                ? 'View options'
                                : 'From ₦${NumberFormat('#,##0.##').format(price)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xff64748b),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
