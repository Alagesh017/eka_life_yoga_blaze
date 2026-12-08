import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eka_life_yoga/features/boarding/bindings/boarding_bindings.dart';
import 'package:eka_life_yoga/features/boarding/view/boarding_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await dotenv.load(fileName: '.env');
  });

  setUp(() {
    Get.testMode = true;
    BoardingBindings.registerControllers();
  });

  tearDown(Get.reset);

  testWidgets('Boarding page shows first slide copy', (WidgetTester tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: BoardingPage()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Find Your Center'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });
}