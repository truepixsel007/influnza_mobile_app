import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/campaign.dart';
import '../../models/catalog.dart';
import '../../models/service_offering.dart';
import '../../viewmodels/requirement_form_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/bottom_action_bar.dart';
import '../../widgets/category_visuals.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';

/// Form for a new campaign, or for editing one that is waiting for review or
/// was not approved. Pops with the saved [Campaign].
class PostRequirementScreen extends StatefulWidget {
  const PostRequirementScreen({
    super.key,
    required this.catalog,
    required this.onPublish,
    this.cities = const [],
    this.category,
    this.editing,
  });

  final Catalog catalog;
  final Future<Campaign> Function(CampaignBrief brief) onPublish;

  /// Suggestions for the city field, from the discovery filters.
  final List<String> cities;

  /// Picked from the start, when a shortcut opened the form.
  final ServiceCategory? category;
  final Campaign? editing;

  @override
  State<PostRequirementScreen> createState() => _PostRequirementScreenState();
}

class _PostRequirementScreenState extends State<PostRequirementScreen> {
  late final _form = RequirementFormViewModel(
    widget.onPublish,
    catalog: widget.catalog,
    editing: widget.editing,
    category: widget.category,
  );
  final _fieldKeys = {
    for (final field in RequirementField.values) field: GlobalKey(),
  };
  final _failureKey = GlobalKey();

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final campaign = await _form.submit();
    if (!mounted) return;
    if (campaign != null) return Navigator.pop(context, campaign);
    final invalid = _form.firstInvalid;
    // The API's refusal shows at the end of the form, once it is built.
    if (invalid == null) await WidgetsBinding.instance.endOfFrame;
    final key = invalid == null ? _failureKey : _fieldKeys[invalid];
    final target = key?.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: 0.15,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _pickApplyBy() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _form.applyBy ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: DateTime(now.year, now.month + 6, now.day),
      helpText: 'Last day to apply',
    );
    if (picked != null) _form.applyBy = picked;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => Scaffold(
      // Not while typing: the page would reach behind the keyboard, and so
      // could the field being filled in.
      extendBody: MediaQuery.viewInsetsOf(context).bottom == 0,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(_form.isEditing ? 'Edit campaign' : 'Post a requirement'),
      ),
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ResponsiveBody(
            // Slimmer chips than elsewhere, so more choices fit on a row.
            child: ChipTheme(
              data: ChipTheme.of(context).copyWith(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _section('About the campaign', [
                      _anchor(
                        RequirementField.title,
                        TextFormField(
                          initialValue: _form.title,
                          onChanged: (value) => _form.title = value,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          maxLength: 120,
                          decoration: InputDecoration(
                            labelText: 'Campaign title',
                            hintText: 'Winter menu launch Reels',
                            counterText: '',
                            errorText: _form.errorOf(RequirementField.title),
                          ),
                        ),
                      ),
                      _gap,
                      _anchor(
                        RequirementField.description,
                        TextFormField(
                          initialValue: _form.description,
                          onChanged: (value) => _form.description = value,
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 3,
                          maxLines: 8,
                          maxLength: _descriptionLimit,
                          buildCounter: _nearLimitCounter,
                          decoration: InputDecoration(
                            labelText: 'Description',
                            hintText:
                                'What should creators make, and who is it for?',
                            alignLabelWithHint: true,
                            errorText: _form.errorOf(
                              RequirementField.description,
                            ),
                          ),
                        ),
                      ),
                      _gap,
                      _anchor(
                        RequirementField.links,
                        TextFormField(
                          initialValue: _form.links,
                          onChanged: (value) => _form.links = value,
                          keyboardType: TextInputType.url,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: 'Reference links (optional)',
                            hintText: 'https://… one per line',
                            errorText: _form.errorOf(RequirementField.links),
                          ),
                        ),
                      ),
                      _subLabel('What creators should make', top: 14),
                      _anchor(
                        RequirementField.category,
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final category in widget.catalog.categories)
                              _chip(
                                category.name,
                                Icon(
                                  serviceVisual(
                                    ServiceType.fromSlug(category.slug),
                                  ).$1,
                                  size: 17,
                                  color: _form.category == category
                                      ? Colors.white
                                      : context.colors.accent,
                                ),
                                selected: _form.category == category,
                                onTap: () => _form.category = category,
                              ),
                          ],
                        ),
                      ),
                      _error(RequirementField.category),
                    ]),
                    _section('Who you’re looking for', [
                      _subLabel('Niches'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final niche in widget.catalog.niches)
                            FilterChip(
                              label: Text(niche.label),
                              selected: _form.niches.contains(niche),
                              onSelected: (_) => _form.toggleNiche(niche),
                            ),
                        ],
                      ),
                      if (widget.catalog.languages.isNotEmpty) ...[
                        _subLabel('Languages', top: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final language in widget.catalog.languages)
                              FilterChip(
                                label: Text(language),
                                selected: _form.languages.contains(language),
                                onSelected: (_) =>
                                    _form.toggleLanguage(language),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      _CityField(
                        initial: _form.city,
                        cities: widget.cities,
                        onChanged: (value) => _form.city = value,
                      ),
                    ]),
                    _section('Budget and timing', [
                      _anchor(
                        RequirementField.creators,
                        _CreatorsRow(
                          count: _form.creatorsNeeded,
                          onChanged: (count) => _form.creatorsNeeded = count,
                        ),
                      ),
                      _subLabel('Budget per creator', top: 4),
                      _anchor(
                        RequirementField.budget,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _money(
                                label: 'From (₹)',
                                hint: '3000',
                                initial: _form.budgetMin,
                                onChanged: (value) => _form.budgetMin = value,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _money(
                                label: 'Up to (₹)',
                                hint: '8000',
                                initial: _form.budgetMax,
                                onChanged: (value) => _form.budgetMax = value,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _error(RequirementField.budget),
                      _gap,
                      _anchor(
                        RequirementField.applyBy,
                        _DateField(
                          date: _form.applyBy,
                          error: _form.errorOf(RequirementField.applyBy),
                          onTap: _pickApplyBy,
                        ),
                      ),
                    ]),
                    if (_form.failure case final failure?)
                      NoticeBanner(
                        failure,
                        key: _failureKey,
                        icon: Icons.error_outline_rounded,
                        tone: PillTone.red,
                      )
                    else if (!_form.isEditing)
                      const NoticeBanner(
                        'Our team checks each campaign before creators see it.',
                        icon: Icons.shield_rounded,
                      ),
                    const BottomBarSpace(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: GradientButton(
          label: _form.isEditing ? 'Save changes' : 'Post requirement',
          trailingIcon: Icons.send_rounded,
          isLoading: _form.isSubmitting,
          onPressed: _submit,
        ),
      ),
    ),
  );

  Widget _money({
    required String label,
    required String hint,
    required String initial,
    required ValueChanged<String> onChanged,
  }) => TextFormField(
    initialValue: initial,
    onChanged: onChanged,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: 7,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
    ),
  );

  Widget _anchor(RequirementField field, Widget child) =>
      KeyedSubtree(key: _fieldKeys[field], child: child);

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_label(title), ...children],
      ),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(text, style: context.text.titleMedium),
    ),
  );

  /// A smaller heading for a group of choices inside a section.
  Widget _subLabel(String text, {double top = 0}) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 6),
    child: Semantics(
      header: true,
      child: Text(text, style: context.text.labelLarge.muted(context)),
    ),
  );

  /// Space between stacked fields, the same everywhere in the form.
  static const _gap = SizedBox(height: 10);

  static const _descriptionLimit = 2000;

  /// Shows "1850/2000" only once the description gets close to the limit,
  /// so the empty form has no counter line under the box.
  static Widget? _nearLimitCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) => maxLength != null && currentLength > maxLength - 200
      ? Text('$currentLength/$maxLength', style: context.text.bodySmall.muted(context))
      : null;

  Widget _chip(
    String label,
    Widget avatar, {
    required bool selected,
    required VoidCallback onTap,
  }) => ChoiceChip(
    avatar: ExcludeSemantics(child: avatar),
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );

  Widget _error(RequirementField field) {
    final message = _form.errorOf(field);
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        message,
        style: context.text.bodySmall?.copyWith(color: context.colors.error),
      ),
    );
  }
}

class _CityField extends StatelessWidget {
  const _CityField({
    required this.initial,
    required this.cities,
    required this.onChanged,
  });

  final String initial;
  final List<String> cities;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Theme(
    // The list of cities is solid: it lies over the rest of the form.
    data: Theme.of(context).copyWith(canvasColor: context.colors.surface),
    child: Autocomplete<String>(
    initialValue: TextEditingValue(text: initial),
    optionsBuilder: (value) {
      final query = value.text.trim().toLowerCase();
      if (query.isEmpty) return const Iterable.empty();
      return cities.where((c) => c.toLowerCase().contains(query)).take(6);
    },
    onSelected: onChanged,
    fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(
        labelText: 'City (optional)',
        hintText: 'Anywhere',
      ),
    ),
    ),
  );
}

class _CreatorsRow extends StatelessWidget {
  const _CreatorsRow({required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text('Creators needed', style: context.text.bodyLarge)),
      IconButton(
        tooltip: 'Fewer creators',
        onPressed: count <= 1 ? null : () => onChanged(count - 1),
        color: context.colors.accent,
        icon: const Icon(Icons.remove_circle_outline_rounded),
      ),
      SizedBox(
        width: 32,
        child: Text(
          '$count',
          textAlign: TextAlign.center,
          style: context.text.titleMedium,
        ),
      ),
      IconButton(
        tooltip: 'More creators',
        onPressed: count >= RequirementFormViewModel.maxCreators
            ? null
            : () => onChanged(count + 1),
        color: context.colors.accent,
        icon: const Icon(Icons.add_circle_rounded),
      ),
    ],
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.date,
    required this.error,
    required this.onTap,
  });

  final DateTime? date;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final value = date;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.field),
        onTap: onTap,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: 'Last day to apply',
            errorText: error,
            suffixIcon: Icon(
              Icons.calendar_month_rounded,
              color: context.colors.accent,
            ),
          ),
          child: value == null
              ? null
              : Text(shortDate(value), style: context.text.bodyLarge),
        ),
      ),
    );
  }
}
