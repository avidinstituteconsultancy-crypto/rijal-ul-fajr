
import 'package:flutter_test/flutter_test.dart';
import 'package:rijal_al_fajr/main.dart';

void main() {
  testWidgets('Rijal al-Fajr welcome screen loads',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RijalAlFajrApp());

    expect(find.text('Your Daily Salah Companion'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
