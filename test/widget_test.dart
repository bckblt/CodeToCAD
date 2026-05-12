import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:work/main.dart';

void main() {
  testWidgets('shows project registration state', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Şantiye Dökümantasyonu'), findsOneWidget);
    expect(find.text('Yeni Proje Kaydı'), findsOneWidget);
    expect(find.text('Projeyi Oluştur'), findsOneWidget);
  });
}
