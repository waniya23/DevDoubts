class OnboardingPageModel {
  final String title;
  final String description;
  final String lottieAsset;

  OnboardingPageModel({
    required this.title,
    required this.description,
    required this.lottieAsset,
  });
}

final onboardingPages = [
  OnboardingPageModel(
    title: "Welcome to DevDoubts",
    description: "Your personal error diary. Save, search, and reflect on your coding mistakes.",
    lottieAsset: "assets/lottie/error.json",
  ),
  OnboardingPageModel(
    title: "Search by Tag",
    description: "Tag your errors and search them anytime by language, keyword, or concept.",
    lottieAsset: "assets/lottie/growth.json",
  ),
  OnboardingPageModel(
    title: "Stay Organized",
    description: "Track patterns in your bugs, and grow as a smarter developer.",
    lottieAsset: "assets/lottie/search.json",
  ),
];
