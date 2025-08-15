import 'package:lottie/lottie.dart';

import 'package:flutter/material.dart';
import '../onboarding_page_model.dart';


class OnboardingPage extends StatelessWidget {
  final OnboardingPageModel page;

  const OnboardingPage({Key? key, required this.page}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 6,
          child: Lottie.asset(page.lottieAsset),
        ),
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Text(
                page.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Text(
                page.description,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
