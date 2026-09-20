import 'package:flutter/material.dart';
import 'mobile_review.dart';
import 'web_review.dart';

class ReviewScreen extends StatelessWidget {
  final String currentLanguage;

  const ReviewScreen({super.key, required this.currentLanguage});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      return WebReview(currentLanguage: currentLanguage);
    } else {
      return MobileReview(currentLanguage: currentLanguage);
    }
  }
}
