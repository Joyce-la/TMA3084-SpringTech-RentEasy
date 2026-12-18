import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:src/theme/rent_easy_theme.dart';

// Pill-shaped labelled inputs for the rental form, supporting text
// controllers, numeric/currency inputs, or a dropdown option
// (Select Vehicle *).

const Color _pillFill = RentEasyTheme.fieldFill;
const Color _focusColor = RentEasyTheme.primary;
const Color _errorColor = RentEasyTheme.error;

OutlineInputBorder _pillBorder([BorderSide side = BorderSide.none]) =>
    OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(999)),
      borderSide: side,
    );

InputDecoration _pillDecoration({String? hintText, Widget? suffixIcon}) {
  return InputDecoration(
    hintText: hintText,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: _pillFill,
    isDense: true,
    errorMaxLines: 2,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    border: _pillBorder(),
    enabledBorder: _pillBorder(),
    focusedBorder: _pillBorder(
      const BorderSide(color: _focusColor, width: 1.5),
    ),
    errorBorder: _pillBorder(const BorderSide(color: _errorColor)),
    focusedErrorBorder: _pillBorder(
      const BorderSide(color: _errorColor, width: 1.5),
    ),
  );
}

class _PillLabel extends StatelessWidget {
  const _PillLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: RentEasyTheme.ink),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// A labelled, pill-shaped text input. Supports plain text, numeric/currency
/// input, and read-only tap targets (e.g. date/time pickers).
class RentalPillInputField extends StatelessWidget {
  const RentalPillInputField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.suffixIcon,
  });

  /// Currency input: digits with up to two decimal places. Negative values
  /// cannot be typed (FR-09 exception 1).
  const RentalPillInputField.amount({
    super.key,
    required this.label,
    required this.controller,
    this.hintText = '0',
    this.validator,
    this.onChanged,
  }) : keyboardType = const TextInputType.numberWithOptions(decimal: true),
       inputFormatters = const [_AmountFormatter()],
       readOnly = false,
       onTap = null,
       suffixIcon = null;

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return _PillLabel(
      label: label,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: RentEasyTheme.ink),
        decoration: _pillDecoration(hintText: hintText, suffixIcon: suffixIcon),
      ),
    );
  }
}

/// A labelled, pill-shaped dropdown, e.g. "Select Vehicle *".
class RentalPillDropdownField<T> extends StatelessWidget {
  const RentalPillDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
    this.hintText,
    this.validator,
  });

  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final T? value;
  final String? hintText;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    return _PillLabel(
      label: label,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        items: items,
        onChanged: onChanged,
        validator: validator,
        isExpanded: true,
        borderRadius: BorderRadius.circular(14),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: RentEasyTheme.ink),
        icon: const Icon(Icons.keyboard_arrow_down, size: 20),
        decoration: _pillDecoration(hintText: hintText),
      ),
    );
  }
}

class _AmountFormatter extends TextInputFormatter {
  const _AmountFormatter();

  static final _pattern = RegExp(r'^\d*\.?\d{0,2}$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}
