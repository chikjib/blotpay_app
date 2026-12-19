import 'package:flutter/material.dart';
import 'package:blotpay/styles/colors.dart';

Widget customDropDownField({
  String? title,
  String? initialValue,
  List<String>? items,
  required Function(String?)? onChanged,
  BuildContext? context,
}) {
  return Column(
    children: [
      Container(
        alignment: Alignment.centerLeft,

        child: Text(
          title!,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: black,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: DropdownButtonFormField<String>(
          initialValue: initialValue,
          isExpanded: true,
          isDense: true,
          iconSize: 20,
          style: TextStyle(
            fontFamily: 'Rubik',
            fontSize: 14,
            height: 1.2,
            color: black,
          ),
          decoration: InputDecoration(
            isDense: true,
            constraints: const BoxConstraints(minHeight: 56),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
          ),
          icon: const Icon(Icons.keyboard_arrow_down),
          dropdownColor: white,
          items: items
              ?.map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    ],
  );
}
