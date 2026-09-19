// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lexicor/main.dart';

void main() {
  testWidgets('Smoke test app instantiates', (WidgetTester tester) async {
    // Verify that the LexicorApp widget can be constructed without syntax errors
    expect(const LexicorApp(), isNotNull);
  });
}
