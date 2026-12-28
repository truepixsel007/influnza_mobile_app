import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/catalog.dart';
import '../../models/service_offering.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/form_sheet.dart';

/// Adds a service, or edits [editing]. Prices are typed in rupees and sent
/// in paise. Returns true once saved.
Future<bool> showServiceSheet(
  BuildContext context, {
  required List<ServiceCategory> categories,
  required Future<String?> Function(ServiceDraft draft) onSave,
  ServiceOffering? editing,
}) {
  if (categories.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Service types are still loading. Try again.')),
    );
    return Future.value(false);
  }
  var category = editing == null
      ? categories.first
      : categories.firstWhere(
          (c) => c == editing.category,
          orElse: () => editing.category,
        );
  String limits() {
    final min = category.minPricePaise;
    final max = category.maxPricePaise;
    if (min == null && max == null) return 'Your price, before the platform fee.';
    return '${category.name}: ${moneyRange(min, max)}';
  }

  return showFormSheet(
    context,
    title: editing == null ? 'Add a service' : 'Edit service',
    message: 'Set what you offer, your price and how long it takes.',
    submitLabel: 'Save service',
    header: editing != null
        ? null
        : StatefulBuilder(
            builder: (context, setState) => Wrap(
              spacing: 8,
              children: [
                for (final option in categories)
                  ChoiceChip(
                    avatar: Icon(
                      serviceVisual(ServiceType.fromSlug(option.slug)).$1,
                      size: 17,
                      color: option == category ? Colors.white : null,
                    ),
                    label: Text(option.name),
                    selected: option == category,
                    onSelected: (_) => setState(() => category = option),
                  ),
              ],
            ),
          ),
    fields: [
      FormFieldSpec(
        key: 'title',
        label: 'Title',
        hint: '30-second product Reel',
        initial: editing?.title,
        validator: Validators.required,
        capitalization: TextCapitalization.sentences,
        maxLength: 80,
      ),
      FormFieldSpec(
        key: 'description',
        label: 'What’s included',
        hint: 'One Reel with voiceover, posted on my profile.',
        initial: editing?.description,
        validator: Validators.required,
        keyboardType: TextInputType.multiline,
        capitalization: TextCapitalization.sentences,
        maxLength: 600,
        maxLines: 3,
      ),
      FormFieldSpec(
        key: 'price',
        label: 'Your price (₹)',
        hint: '2500',
        initial: editing == null ? null : '${editing.pricePaise ~/ 100}',
        validator: (value) {
          final error = Validators.servicePrice(value);
          if (error != null) return error;
          final paise = int.parse(value!.trim()) * 100;
          final min = category.minPricePaise;
          final max = category.maxPricePaise;
          if (min != null && paise < min) return 'The lowest for ${category.name} is ${money(min)}.';
          if (max != null && paise > max) return 'The highest for ${category.name} is ${money(max)}.';
          return null;
        },
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 7,
        helper: (_) => limits(),
      ),
      FormFieldSpec(
        key: 'days',
        label: 'Delivery time',
        hint: '5',
        suffix: 'days',
        initial: editing?.deliveryDays?.toString(),
        validator: Validators.count,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 3,
      ),
      FormFieldSpec(
        key: 'revisions',
        label: 'Revisions included',
        hint: '1',
        initial: editing?.revisionsIncluded?.toString() ?? '1',
        validator: (value) =>
            int.tryParse((value ?? '').trim()) == null ? 'Enter a number, 0 or more.' : null,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 2,
      ),
    ],
    onSubmit: (values) => onSave(
      ServiceDraft(
        categoryId: category.id,
        title: values['title']!.trim(),
        description: values['description']!.trim(),
        pricePaise: int.parse(values['price']!.trim()) * 100,
        deliveryDays: int.parse(values['days']!.trim()),
        revisionsIncluded: int.parse(values['revisions']!.trim()),
      ),
    ),
  );
}
