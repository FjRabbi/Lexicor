import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Table test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Table(
            columnWidths: {
              0: IntrinsicColumnWidth(),
            },
            children: [
              TableRow(
                children: [
                  SizedBox.shrink(),
                ]
              )
            ]
          )
        )
      )
    );
    expect(find.byType(Table), findsOneWidget);
  });
}
