import 'package:flutter/material.dart';
import 'package:blotpay/styles/colors.dart';
import 'package:flutter/services.dart';

Widget customTextField({
  String? title,
  String? hint,
  TextEditingController? controller,
  FormFieldValidator<String>? validator,
  bool enabled = true,
  bool readOnly = false,
  int? maxLines = 1,
  TextInputType? type = TextInputType.text,
  AutovalidateMode? autoValidate,
  Icon? myIcon,
  IconButton? suffixIcon,
  bool walletShow = false,
  String walletBalance = "",
  Function(String?)? onChanged,
  bool obscure = false,
  List<TextInputFormatter>? inputFormatters,
}) {
  return Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title!,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: black,
              ),
            ),
          ),
          walletShow
              ? Text(
                  walletBalance != "*****"
                      ? "Balance: $walletBalance"
                      : "*****",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    fontFamily: 'Roboto',
                    color: black,
                  ),
                )
              : const SizedBox(),
        ],
      ),
      Container(
        alignment: Alignment.centerLeft,
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.transparent,
        ),
        child: TextFormField(
          style: TextStyle(fontSize: 14, height: 1.2, color: black),
          controller: controller,
          maxLines: maxLines,
          autovalidateMode: autoValidate,
          keyboardType: type,
          obscureText: obscure,
          enabled: enabled,
          readOnly: readOnly,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            isDense: true,
            constraints: const BoxConstraints(minHeight: 56),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 24,
            ),
            filled: true,
            fillColor: enabled ? Colors.white : const Color(0xfff1f5f9),
            hintStyle: const TextStyle(color: Color(0xff8290a3), fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 18.0,
              horizontal: 16.0,
            ),
            hintText: hint,
            border: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 2),
              borderRadius: BorderRadius.circular(12.0),
            ),
            errorBorder: OutlineInputBorder(
              borderSide: BorderSide(color: red, width: 2.0),
              borderRadius: BorderRadius.circular(12.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 2.0),
              borderRadius: BorderRadius.circular(12.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: primaryColor, width: 2),
              borderRadius: BorderRadius.circular(12.0),
            ),
            prefixIcon: myIcon,
            suffixIcon: suffixIcon,
          ),
          validator: validator,

          // onChanged: ,
        ),
      ),
    ],
  );
}
