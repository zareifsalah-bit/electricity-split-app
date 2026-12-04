import 'package:flutter_test/flutter_test.dart';
import 'package:toktok/main.dart';

void main() {
  testWidgets('welcome screen presents customer and driver entry points',
      (tester) async {
    await tester.pumpWidget(const ToktokApp());

    expect(find.text('توكتوك'), findsOneWidget);
    expect(find.text('أنا عميل'), findsOneWidget);
    expect(find.text('أنا سائق'), findsOneWidget);
    expect(find.text('تلا والقرى المجاورة'), findsOneWidget);
  });

  testWidgets('customer entry opens the customer ride request screen',
      (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();

    expect(find.text('رايح فين؟'), findsOneWidget);
    expect(find.text('اكتب وجهتك'), findsOneWidget);
    expect(find.text('اعرض الأجرة'), findsOneWidget);
  });

  testWidgets('driver entry opens the driver dashboard', (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا سائق'));
    await tester.pumpAndSettle();

    expect(find.text('حساب السائق'), findsOneWidget);
    expect(find.text('بدء استقبال الطلبات'), findsOneWidget);
    expect(find.text('الطلبات الجديدة'), findsOneWidget);
  });
}
