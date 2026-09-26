import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicor/screens/dashboard/web_dashboard.dart';

void main() {
  testWidgets('WebDashboard renders without exceptions', (WidgetTester tester) async {
    // set screen size to desktop
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;

    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WebDashboard(currentLanguage: 'de'),
        ),
      ),
    );

    // we might hit supabase not initialized, but let's see
  });
}
