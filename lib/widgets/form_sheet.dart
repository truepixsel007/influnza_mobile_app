import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import 'gradient_button.dart';
import 'status_widgets.dart';

class FormFieldSpec {
  const FormFieldSpec({
    required this.key,
    required this.label,
    required this.validator,
    this.hint,
    this.keyboardType,
    this.formatters,
    this.capitalization = TextCapitalization.none,
    this.maxLength,
    this.maxLines = 1,
    this.suffix,
    this.helper,
    this.initial,
  });

  final String key;
  final String label;
  final String? hint;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  final int? maxLength;
  final int maxLines;
  final String? suffix;

  /// Help under the field, rebuilt from the current text.
  final String? Function(String value)? helper;

  /// Text the field starts with, when editing.
  final String? initial;
}

/// Bottom sheet with a short form. [onSubmit] returns null once saved, which
/// closes the sheet, or the message to show while it stays open.
Future<bool> showFormSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String submitLabel,
  required List<FormFieldSpec> fields,
  required Future<String?> Function(Map<String, String> values) onSubmit,
  Widget? header,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FormSheet(
      title: title,
      message: message,
      submitLabel: submitLabel,
      fields: fields,
      onSubmit: onSubmit,
      header: header,
    ),
  );
  return saved ?? false;
}

class _FormSheet extends StatefulWidget {
  const _FormSheet({
    required this.title,
    required this.message,
    required this.submitLabel,
    required this.fields,
    required this.onSubmit,
    this.header,
  });

  final String title;
  final String message;
  final String submitLabel;
  final List<FormFieldSpec> fields;
  final Future<String?> Function(Map<String, String> values) onSubmit;
  final Widget? header;

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _controllers = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initial),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSubmit({
      for (final MapEntry(:key, :value) in _controllers.entries)
        key: value.text,
    });
    if (!mounted) return;
    if (error == null) return Navigator.pop(context, true);
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: context.text.headlineSmall),
          const SizedBox(height: 6),
          Text(widget.message, style: context.text.bodyMedium.muted),
          const SizedBox(height: 18),
          if (widget.header != null) ...[
            widget.header!,
            const SizedBox(height: 16),
          ],
          for (final field in widget.fields) ...[
            ListenableBuilder(
              listenable: _controllers[field.key]!,
              builder: (context, _) => TextFormField(
                controller: _controllers[field.key],
                validator: field.validator,
                autovalidateMode: AutovalidateMode.onUnfocus,
                keyboardType: field.keyboardType,
                inputFormatters: field.formatters,
                textCapitalization: field.capitalization,
                maxLength: field.maxLength,
                minLines: field.maxLines > 1 ? field.maxLines : null,
                maxLines: field.maxLines > 1 ? field.maxLines + 3 : 1,
                autocorrect: field.maxLines > 1,
                decoration: InputDecoration(
                  labelText: field.label,
                  hintText: field.hint,
                  counterText: '',
                  suffixText: field.suffix,
                  alignLabelWithHint: true,
                  helperText: field.helper?.call(_controllers[field.key]!.text),
                  helperMaxLines: 2,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_error case final error?) ...[
            NoticeBanner(
              error,
              icon: Icons.error_outline_rounded,
              tone: PillTone.red,
            ),
            const SizedBox(height: 14),
          ],
          GradientButton(
            label: widget.submitLabel,
            isLoading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    ),
  );
}
