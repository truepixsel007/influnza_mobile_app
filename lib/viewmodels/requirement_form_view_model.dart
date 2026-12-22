import '../models/campaign.dart';
import '../models/catalog.dart';
import '../services/service_exception.dart';
import 'base_view_model.dart';

/// Fields in the order they appear on the form.
enum RequirementField {
  title,
  description,
  category,
  creators,
  budget,
  applyBy,
  links,
}

/// State and rules of the "Post a requirement" form. Also edits a post that
/// is waiting for review or was not approved.
///
/// The category and niches of an edited post are taken from [catalog]: the
/// post names them without the ids that saving needs. One that the catalog no
/// longer has is left unselected.
class RequirementFormViewModel extends BaseViewModel {
  RequirementFormViewModel(
    this._publish, {
    required this.catalog,
    Campaign? editing,
    ServiceCategory? category,
  }) : _title = editing?.title ?? '',
       _description = editing?.description ?? '',
       _category = editing == null
           ? category
           : catalog.categories.where((c) => c == editing.category).firstOrNull,
       _niches = {
         for (final niche in catalog.niches)
           if (editing?.niches.contains(niche) ?? false) niche,
       },
       _city = editing?.city ?? '',
       _languages = {...?editing?.languages},
       _links = editing?.links.join('\n') ?? '',
       _budgetMin = _rupees(editing?.budgetMinPaise),
       _budgetMax = _rupees(editing?.budgetMaxPaise),
       _applyBy = editing?.applyBy,
       _creatorsNeeded = editing?.creatorsNeeded ?? 1,
       isEditing = editing != null;

  /// Saves the brief and returns the saved post.
  final Future<Campaign> Function(CampaignBrief brief) _publish;
  final Catalog catalog;
  final bool isEditing;

  static const maxCreators = 50;

  String _title;
  String _description;
  ServiceCategory? _category;
  final Set<Niche> _niches;
  String _city;
  final Set<String> _languages;
  String _links;
  String _budgetMin;
  String _budgetMax;
  DateTime? _applyBy;
  int _creatorsNeeded;
  bool _attempted = false;
  bool _submitting = false;
  String? _failure;

  String get title => _title;
  String get description => _description;
  ServiceCategory? get category => _category;
  Set<Niche> get niches => _niches;
  String get city => _city;
  Set<String> get languages => _languages;
  String get links => _links;
  String get budgetMin => _budgetMin;
  String get budgetMax => _budgetMax;
  DateTime? get applyBy => _applyBy;
  int get creatorsNeeded => _creatorsNeeded;
  bool get isSubmitting => _submitting;

  /// Why the last submit failed, from the API.
  String? get failure => _failure;

  set title(String value) => _edit(() => _title = value);
  set description(String value) => _edit(() => _description = value);
  set category(ServiceCategory? value) => _edit(() => _category = value);
  set city(String value) => _edit(() => _city = value);
  set links(String value) => _edit(() => _links = value);
  set budgetMin(String value) => _edit(() => _budgetMin = value);
  set budgetMax(String value) => _edit(() => _budgetMax = value);
  set applyBy(DateTime? value) => _edit(() => _applyBy = value);
  set creatorsNeeded(int value) =>
      _edit(() => _creatorsNeeded = value.clamp(1, maxCreators));

  void toggleNiche(Niche niche) => _edit(() {
    if (!_niches.remove(niche)) _niches.add(niche);
  });

  void toggleLanguage(String language) => _edit(() {
    if (!_languages.remove(language)) _languages.add(language);
  });

  void _edit(void Function() change) {
    change();
    _failure = null;
    notifyListeners();
  }

  /// The problem with [field], shown only after the first attempt to post.
  String? errorOf(RequirementField field) => _attempted ? _check(field) : null;

  RequirementField? get firstInvalid => RequirementField.values
      .where((field) => _check(field) != null)
      .firstOrNull;

  List<String> get _linkList => [
    for (final line in _links.split(RegExp(r'[\s,]+')))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  String? _check(RequirementField field) => switch (field) {
    RequirementField.title =>
      _title.trim().length < 5 ? 'Add a title of 5 characters or more.' : null,
    RequirementField.description =>
      _description.trim().length < 20
          ? 'Describe what you need in 20 characters or more.'
          : null,
    RequirementField.category =>
      _category == null ? 'Pick what creators should make.' : null,
    RequirementField.creators => null,
    RequirementField.budget => _checkBudget(),
    RequirementField.applyBy =>
      _applyBy == null ? 'Pick the last day to apply.' : null,
    RequirementField.links =>
      _linkList.any((l) => !l.startsWith('https://') && !l.startsWith('http://'))
          ? 'Links start with https://'
          : null,
  };

  String? _checkBudget() {
    final min = int.tryParse(_budgetMin.trim());
    final max = int.tryParse(_budgetMax.trim());
    if (min == null || max == null || min < 1) {
      return 'Enter a budget range in rupees.';
    }
    if (max < min) return 'The highest budget is below the lowest.';
    return null;
  }

  /// Returns the saved post, or null when a field is invalid or saving
  /// failed.
  Future<Campaign?> submit() async {
    if (_submitting) return null;
    _attempted = true;
    if (firstInvalid != null) {
      notifyListeners();
      return null;
    }
    _submitting = true;
    _failure = null;
    notifyListeners();
    try {
      return await _publish(
        CampaignBrief(
          title: _title.trim(),
          description: _description.trim(),
          categoryId: _category!.id,
          nicheIds: [for (final n in _niches) n.id],
          city: _city.trim().isEmpty ? null : _city.trim(),
          languages: _languages.toList(),
          links: _linkList,
          budgetMinPaise: int.parse(_budgetMin.trim()) * 100,
          budgetMaxPaise: int.parse(_budgetMax.trim()) * 100,
          applyBy: _applyBy!,
          creatorsNeeded: _creatorsNeeded,
        ),
      );
    } on ServiceException catch (e) {
      _failure = e.message;
      return null;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  static String _rupees(int? paise) => paise == null ? '' : '${paise ~/ 100}';
}
