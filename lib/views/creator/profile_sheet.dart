import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/catalog.dart';
import '../../models/creator_profile.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/glass_sheet.dart';
import '../../core/theme/app_colors.dart';

/// Edits the profile brands see: bio, niches, city, state and languages.
/// Returns true once saved.
Future<bool> showProfileSheet(
  BuildContext context, {
  required Catalog catalog,
  required CreatorProfile? profile,
  required Future<String?> Function(ProfileUpdate update) onSave,
}) async =>
    await showGlassSheet<bool>(
      context,
      builder: (_) => _ProfileSheet(catalog: catalog, profile: profile, onSave: onSave),
    ) ??
    false;

/// The form's fields, from top to bottom.
enum _Field { bio, niches, city, state, languages }

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet({required this.catalog, required this.profile, required this.onSave});

  final Catalog catalog;
  final CreatorProfile? profile;
  final Future<String?> Function(ProfileUpdate update) onSave;

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  /// The API refuses more.
  static const _maxNiches = 3;

  /// Kept clear under the cursor, so the keyboard does not hide the message
  /// below a text field.
  static const _messageRoom = EdgeInsets.fromLTRB(20, 20, 20, 96);

  final _formKey = GlobalKey<FormState>();
  final _fieldKeys = {for (final field in _Field.values) field: GlobalKey()};
  final _errorKey = GlobalKey();
  final _bioFocus = FocusNode();
  final _cityFocus = FocusNode();
  late final _bio = TextEditingController(text: widget.profile?.bio);
  late final _city = TextEditingController(text: widget.profile?.city);
  late String? _state = _validState(widget.profile?.state);

  // Only choices the catalog still has: one that was withdrawn has no chip to
  // unselect, and the API may refuse it.
  late final Set<Niche> _niches = {
    for (final niche in widget.catalog.niches)
      if (widget.profile?.niches.contains(niche) ?? false) niche,
  };
  late final Set<String> _languages = {
    for (final language in widget.catalog.languages)
      if (widget.profile?.languages.contains(language) ?? false) language,
  };
  bool _saving = false;
  bool _attempted = false;
  String? _error;

  String? _validState(String? state) =>
      state != null && widget.catalog.states.contains(state) ? state : null;

  @override
  void dispose() {
    _bio.dispose();
    _city.dispose();
    _bioFocus.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  /// What is wrong with [field], or null when it can be saved.
  String? _problem(_Field field) => switch (field) {
    _Field.bio => Validators.bio(_bio.text),
    _Field.niches when _niches.isEmpty => 'Pick at least one niche.',
    _Field.niches when _niches.length > _maxNiches =>
      'Pick up to $_maxNiches niches. You have ${_niches.length}.',
    _Field.city when _city.text.trim().isEmpty => 'Enter your city.',
    _Field.state when _state == null => 'Pick your state.',
    _Field.languages when _languages.isEmpty => 'Pick at least one language.',
    _ => null,
  };

  /// The problem to show under [field]: none until the first try to save.
  String? _shownProblem(_Field field) => _attempted ? _problem(field) : null;

  /// Checks a text field again as it is corrected, once a save has failed.
  /// Switching its autovalidate mode then would rebuild the field and close
  /// the keyboard that has just opened for it.
  void _recheck(_Field field) {
    if (!_attempted) return;
    (_fieldKeys[field]!.currentState! as FormFieldState<String>).validate();
  }

  /// Scrolls to [field], and opens the keyboard when it takes text.
  void _goTo(_Field field) {
    HapticFeedback.heavyImpact();
    switch (field) {
      case _Field.bio:
        _bioFocus.requestFocus();
      case _Field.city:
        _cityFocus.requestFocus();
      case _Field.niches || _Field.state || _Field.languages:
        // Frees the space the keyboard would take.
        FocusScope.of(context).unfocus();
    }
    // Near the top, so the message under the field stays above the keyboard.
    _reveal(_fieldKeys[field]!, alignment: 0.04);
  }

  Future<void> _reveal(GlobalKey key, {required double alignment}) async {
    // Messages that just appeared move the fields below them.
    await WidgetsBinding.instance.endOfFrame;
    final target = key.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: alignment,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _save() async {
    setState(() {
      _attempted = true;
      _error = null;
    });
    _formKey.currentState!.validate();
    for (final field in _Field.values) {
      if (_problem(field) != null) return _goTo(field);
    }
    FocusScope.of(context).unfocus();
    final update = ProfileUpdate(
      bio: _bio.text.trim(),
      niches: _niches.toList(),
      city: _city.text.trim(),
      state: _state,
      languages: _languages.toList(),
    ).changesFrom(widget.profile);
    if (update.isEmpty) return Navigator.pop(context, true);
    setState(() => _saving = true);
    final error = await widget.onSave(update);
    if (!mounted) return;
    if (error == null) return Navigator.pop(context, true);
    setState(() {
      _saving = false;
      _error = error;
    });
    _reveal(_errorKey, alignment: 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    return Padding(
      // Outside the scroll view, so that it ends where the keyboard starts.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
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
                style: context.text.bodyMedium.muted(context),
              ),
              const SizedBox(height: 18),
              TextFormField(
                key: _fieldKeys[_Field.bio],
                controller: _bio,
                focusNode: _bioFocus,
                scrollPadding: _messageRoom,
                validator: (_) => _problem(_Field.bio),
                autovalidateMode: AutovalidateMode.onUnfocus,
                onChanged: (_) => _recheck(_Field.bio),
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
              _label(context, _Field.niches, 'Niches (up to $_maxNiches)'),
              Wrap(
                spacing: 6,
                children: [
                  for (final niche in catalog.niches)
                    FilterChip(
                      avatar: Icon(
                        nicheVisual(niche).$1,
                        size: 17,
                        color: _niches.contains(niche) ? Colors.white : null,
                      ),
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
                key: _fieldKeys[_Field.city],
                controller: _city,
                focusNode: _cityFocus,
                scrollPadding: _messageRoom,
                validator: (_) => _problem(_Field.city),
                autovalidateMode: AutovalidateMode.onUnfocus,
                onChanged: (_) => _recheck(_Field.city),
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'City', hintText: 'Mumbai'),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: _fieldKeys[_Field.state],
                initialValue: _state,
                isExpanded: true,
                dropdownColor: context.colors.surface,
                decoration: InputDecoration(
                  labelText: 'State',
                  errorText: _shownProblem(_Field.state),
                ),
                items: [
                  for (final state in catalog.states)
                    DropdownMenuItem(value: state, child: Text(state)),
                ],
                onChanged: (value) => setState(() => _state = value),
              ),
              const SizedBox(height: 14),
              _label(context, _Field.languages, 'Languages you create in'),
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
                NoticeBanner(
                  error,
                  key: _errorKey,
                  icon: Icons.error_outline_rounded,
                  tone: PillTone.red,
                ),
                const SizedBox(height: 14),
              ],
              GradientButton(label: 'Save profile', isLoading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  /// The heading over a group of chips, with what is wrong under it.
  Widget _label(BuildContext context, _Field field, String text) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      key: _fieldKeys[field],
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: context.text.titleMedium),
          if (_shownProblem(field) case final problem?)
            Semantics(
              container: true,
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.error_outline_rounded, size: 16, color: color),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        problem,
                        style: context.text.bodySmall?.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
