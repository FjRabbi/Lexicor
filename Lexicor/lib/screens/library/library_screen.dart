import 'package:flutter/material.dart';
import 'mobile_library.dart';
import 'web_library.dart';

class LibraryScreen extends StatelessWidget {
  final String currentLanguage;

  const LibraryScreen({
    Key? key,
    required this.currentLanguage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= 1024) {
      return WebLibrary(currentLanguage: currentLanguage);
    } else {
      return MobileLibrary(currentLanguage: currentLanguage);
    }
  }
}
