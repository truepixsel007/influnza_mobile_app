import '../core/constants/app_assets.dart';
import 'base_view_model.dart';

class OnboardingPage {
  const OnboardingPage({
    required this.audience,
    required this.title,
    required this.body,
    required this.asset,
  });

  final String audience;
  final String title;
  final String body;
  final String asset;
}

class OnboardingViewModel extends BaseViewModel {
  static const pages = [
    OnboardingPage(
      audience: 'For creators',
      title: 'Turn your influence\ninto income',
      body:
          'Set your own price, apply to brand campaigns, '
          'and let brands come to you.',
      asset: AppAssets.creatorCamera,
    ),
    OnboardingPage(
      audience: 'For businesses',
      title: 'Find the right creators\nin minutes',
      body:
          'Post what you need and choose from applicants, '
          'or search and book creators yourself.',
      asset: AppAssets.creatorLaptop,
    ),
    OnboardingPage(
      audience: 'For everyone',
      title: 'Safe payments\non both sides',
      body:
          'Money is held until the post is delivered, '
          'so brands book and creators work with confidence.',
      asset: AppAssets.creatorCelebration,
    ),
  ];

  int _index = 0;

  int get index => _index;
  bool get isLast => _index == pages.length - 1;

  void showPage(int index) {
    if (_index == index) return;
    _index = index;
    notifyListeners();
  }
}
