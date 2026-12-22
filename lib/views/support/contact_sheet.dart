import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/utils/validators.dart';
import '../../models/support.dart';
import '../../viewmodels/base_view_model.dart';
import '../../widgets/form_sheet.dart';

/// Topics `/contact` accepts, for when its list cannot be loaded.
const _fallbackTopics = [
  ContactTopic('general', 'General question'),
  ContactTopic('payments', 'Payments and refunds'),
  ContactTopic('other', 'Something else'),
];

/// Loads the business contact details and topics from `/contact`, then
/// sends a message to support.
Future<void> showContactSheet(BuildContext context) async {
  final deps = AppScope.of(context);
  ContactInfo info;
  try {
    info = await deps.catalog.contact();
  } on Object catch (e) {
    // The form still works without the topic list.
    info = const ContactInfo();
    debugPrint('Contact details unavailable: ${messageOf(e)}');
  }
  if (!context.mounted) return;
  final topics = info.topics.isEmpty ? _fallbackTopics : info.topics;
  var topic = topics.first;
  final user = deps.session.user;
  final sent = await showFormSheet(
    context,
    title: 'Contact support',
    message: [
      'We usually reply within one working day.',
      if (info.email != null) 'You can also write to ${info.email}.',
    ].join(' '),
    submitLabel: 'Send message',
    header: StatefulBuilder(
      builder: (context, setState) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in topics)
            ChoiceChip(
              label: Text(option.label),
              selected: option.value == topic.value,
              onSelected: (_) => setState(() => topic = option),
            ),
        ],
      ),
    ),
    fields: [
      FormFieldSpec(
        key: 'name',
        label: 'Your name',
        validator: Validators.name,
        capitalization: TextCapitalization.words,
        initial: user?.name,
      ),
      FormFieldSpec(
        key: 'email',
        label: 'Email for our reply',
        hint: 'you@example.com',
        validator: Validators.email,
        keyboardType: TextInputType.emailAddress,
        initial: user?.email,
      ),
      const FormFieldSpec(
        key: 'message',
        label: 'Message',
        hint: 'How can we help?',
        validator: _message,
        keyboardType: TextInputType.multiline,
        capitalization: TextCapitalization.sentences,
        maxLines: 4,
        maxLength: 2000,
      ),
    ],
    onSubmit: (values) => attempt(
      () => deps.catalog.sendContactMessage(
        name: values['name']!.trim(),
        email: values['email']!.trim(),
        topic: topic.value,
        message: values['message']!.trim(),
      ),
    ),
  );
  if (sent && context.mounted) {
    context.showMessage('Message sent. We’ll reply by email.');
  }
}

String? _message(String? value) =>
    (value ?? '').trim().length < 10 ? 'Write 10 characters or more.' : null;
