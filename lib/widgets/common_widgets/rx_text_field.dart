
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class RxTextField extends StatelessWidget {
  final String keyBase;
  final RxString value;
  final RxBool hasFocus;
  final int resetTick;
  final String? hintText;              
  final String? labelText;             
  final TextInputType keyboardType;
  final TextInputAction textInputAction;         
  final void Function(String)? onFieldSubmitted; 
  final TextStyle? textStyle;
  final InputDecoration Function(Widget? suffix)? decorationBuilder;
  final FormFieldValidator<String>? validator;
  final void Function(String)? onChanged;
  final Iterable<String>? autofillHints;         

  const RxTextField({
    super.key,
    required this.keyBase,
    required this.value,
    required this.hasFocus,
    required this.resetTick,
    this.hintText,
    this.labelText,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    this.textStyle,
    this.decorationBuilder,
    this.validator,
    this.onChanged,
    this.autofillHints,
  });

  @override
  Widget build(BuildContext context) {
    final fieldKey = ValueKey('${keyBase}_$resetTick');
    const base = InputDecoration();
    final built = (decorationBuilder?.call(null)) ?? base;
    final deco = built.copyWith(
      hintText: hintText,
      labelText: labelText,
    );

    return Focus(
      onFocusChange: (has) => hasFocus.value = has,
      child: TextFormField(
        key: fieldKey,
        initialValue: value.value,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        style: textStyle,
        decoration: deco,
        validator: validator,
        onChanged: (v) {
          value.value = v;
          onChanged?.call(v);
        },
        onFieldSubmitted: onFieldSubmitted,
      ),
    );
  }
}
