import 'package:flutter_test/flutter_test.dart';

import 'package:ai_questionpaper_app/main.dart';

void main() {
  testWidgets('App launches and shows the onboarding hero text', (WidgetTester tester) async {
    await tester.pumpWidget(const GuruSaathiApp());

    expect(find.textContaining('AI teaching'), findsOneWidget);
  });
}