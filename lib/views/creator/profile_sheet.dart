import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/catalog.dart';
import '../../models/creator_profile.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/status_widgets.dart';

/// Edits the profile brands see: bio, niches, city, state and languages.
/// Returns true once saved.
Future<bool> showProfileSheet(
  BuildContext context, {
  required Catalog catalog,
  required CreatorProfile? profile,
  required Future<String?> Function(ProfileUpdate update) onSave,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ProfileSheet(catalog: catalog, profile: profile, onSave: onSave),
    ) ??
    false;

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet({required this.catalog, required this.profile, required this.onSave});

  final Catalog catalog;
  final CreatorProfile? profile;
  final Future<String?> Function(ProfileUpdate update) onSave;

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _bio = TextEditingController(text: widget.profile?.bio);
  late final _city = TextEditingController(text: widget.profile?.city);
  late String? _state = _validState(widget.profile?.state);
  late final Set<Niche> _niches = {...?widget.profile?.niches};
  late final Set<String> _languages = {...?widget.profile?.languages};
  bool _saving = false;
  bool _attempted = false;
  String? _error;

  String? _validState(String? state) =>
      state != null && widget.catalog.states.contains(state) ? state : null;

  @override
  void dispose() {
    _bio.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _attempted = true);
    final valid = _formKey.currentState!.validate();
    if (!valid || _niches.isEmpty || _languages.isEmpty || _state == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(
      ProfileUpdate(
        bio: _bio.text.trim(),
        nicheIds: [for (final n in _niches) n.id],
        city: _city.text.trim(),
        state: _state,
        languages: _languages.toList(),
      ),
    );
    if (!mounted) return;
    if (error == null) return Navigator.pop(context, true);
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your profile', style: context.text.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Brands see this before they book. Your name and handle stay '
              'hidden until they pay.',
              style: context.text.bodyMedium.muted,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _bio,
              validator: Validators.bio,
              autovalidateMode: AutovalidateMode.onUnfocus,
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 6,
              maxLength: 600,
              decoration: const InputDecoration(
                labelText: 'Bio',
                hintText: 'What you make, for whom, and in which languages.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            _label(context, 'Niches', _attempted && _niches.isEmpty ? 'Pick at least one.' : null),
            Wrap(
              spacing: 6,
              children: [
                for (final niche in catalog.niches)
                  FilterChip(
                    avatar: Icon(nicheVisual(niche).$1, size: 17),
                    label: Text(niche.name),
                    selected: _niches.contains(niche),
                    onSelected: (_) => setState(() {
                      if (!_niches.remove(niche)) _niches.add(niche);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _city,
              validator: Validators.required,
              autovalidateMode: AutovalidateMode.onUnfocus,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'City', hintText: 'Mumbai'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _state,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'State',
                errorText: _attempted && _state == null ? 'Pick your state.' : null,
              ),
              items: [
                for (final state in catalog.states)
                  DropdownMenuItem(value: state, child: Text(state)),
              ],
              onChanged: (value) => setState(() => _state = value),
            ),
            const SizedBox(height: 14),
            _label(
              context,
              'Languages you create in',
              _attempted && _languages.isEmpty ? 'Pick at least one.' : null,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final language in catalog.languages)
                  FilterChip(
                    label: Text(language),
                    selected: _languages.contains(language),
                    onSelected: (_) => setState(() {
                      if (!_languages.remove(language)) _languages.add(language);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_error case final error?) ...[
              NoticeBanner(error, icon: Icons.error_outline_rounded, tone: PillTone.red),
              const SizedBox(height: 14),
            ],
            GradientButton(label: 'Save profile', isLoading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text, String? error) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Text(text, style: context.text.titleMedium),
        if (error != null) ...[
          const SizedBox(width: 8),
          Text(error, style: context.text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error)),
        ],
      ],
    ),
  );
}
