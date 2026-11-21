import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stay_nest/components/brand_logo.dart';

void main() {
  testWidgets('brand logo displays StayNest branding', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BrandLogo()),
      ),
    );

    expect(find.byIcon(Icons.house_siding), findsOneWidget);
    expect(find.text('StayNest'), findsOneWidget);
  });
}
