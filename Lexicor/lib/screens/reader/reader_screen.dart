import 'package:flutter/material.dart';
import 'mobile_reader.dart';
import 'web_reader.dart';

class ReaderScreen extends StatelessWidget {
  final String currentLanguage;

  const ReaderScreen({super.key, required this.currentLanguage});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      return WebReader(currentLanguage: currentLanguage);
    }
    return MobileReader(currentLanguage: currentLanguage);
  }
}
