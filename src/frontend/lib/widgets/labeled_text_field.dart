import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/rent_easy_theme.dart';

class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.inputKey,
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    this.helperStyle,
    this.errorText,
    this.style,
    this.keyboardType,
    this.inputFormatters,
    this.readOnly = false,
    this.maxLines = 1,
    this.fillColor = RentEasyTheme.surface,
    this.onTap,
    this.onChanged,
  });

  final Key inputKey;
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final TextStyle? helperStyle;
  final String? errorText;
  final TextStyle? style;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool readOnly;
  final int maxLines;
  final Color fillColor;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: RentEasyTheme.muted),
        ),
        const SizedBox(height: 6),
        TextField(
          key: inputKey,
          controller: controller,
          style: style,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          readOnly: readOnly,
          maxLines: maxLines,
          onTap: onTap,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            fillColor: fillColor,
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: 4),
          Text(
            helperText!,
            style:
                helperStyle ??
                textTheme.labelSmall?.copyWith(color: RentEasyTheme.muted),
          ),
        ],
      ],
    );
  }
}
