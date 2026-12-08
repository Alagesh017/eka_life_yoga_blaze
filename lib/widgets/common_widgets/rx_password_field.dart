
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Password field bound to [password] Rx without rebuilding the whole field on
/// every character (that used to subscribe [Obx] to [password] and broke IME).
class RxPasswordField extends StatefulWidget {
  final String keyBase;
  final RxString password;
  final RxBool hasFocus;
  final RxBool visible;
  final int resetTick;
  final String? hintText;
  final String? labelText;
  final TextInputAction textInputAction;
  final void Function(String)? onFieldSubmitted;
  final TextStyle? textStyle;
  final InputDecoration Function(Widget? suffix)? decorationBuilder;
  final FormFieldValidator<String>? validator;
  final void Function(String)? onChanged;
  final Iterable<String>? autofillHints;

  const RxPasswordField({
    super.key,
    required this.keyBase,
    required this.password,
    required this.hasFocus,
    required this.visible,
    required this.resetTick,
    this.hintText,
    this.labelText,
    this.textInputAction = TextInputAction.done,
    this.onFieldSubmitted,
    this.textStyle,
    this.decorationBuilder,
    this.validator,
    this.onChanged,
    this.autofillHints,
  });

  @override
  State<RxPasswordField> createState() => _RxPasswordFieldState();
}

class _RxPasswordFieldState extends State<RxPasswordField> {
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.password.value);
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final t = _textController.text;
    if (widget.password.value != t) {
      widget.password.value = t;
      widget.onChanged?.call(t);
    }
  }

  @override
  void didUpdateWidget(covariant RxPasswordField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetTick != widget.resetTick) {
      _textController.removeListener(_onTextChanged);
      _textController.dispose();
      _textController = TextEditingController(text: widget.password.value);
      _textController.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fieldKey = ValueKey('${widget.keyBase}_${widget.resetTick}');
    final iconColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final suffix = Obx(
      () => IconButton(
        icon: Icon(
          widget.visible.value
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 20,
          color: iconColor,
        ),
        onPressed: () => widget.visible.value = !widget.visible.value,
      ),
    );

    const base = InputDecoration();
    final built = (widget.decorationBuilder?.call(suffix)) ?? base;
    final deco = built.copyWith(
      hintText: widget.hintText,
      labelText: widget.labelText,
      suffixIcon: suffix,
    );

    return Focus(
      onFocusChange: (has) => widget.hasFocus.value = has,
      child: Obx(
        () => TextFormField(
          key: fieldKey,
          controller: _textController,
          obscureText: !widget.visible.value,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          style: widget.textStyle,
          decoration: deco,
          validator: widget.validator,
          onFieldSubmitted: widget.onFieldSubmitted,
        ),
      ),
    );
  }
}
