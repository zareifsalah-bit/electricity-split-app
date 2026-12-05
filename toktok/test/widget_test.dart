import 'package:flutter/material.dart';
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

  testWidgets('customer entry opens customer registration', (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();

    expect(find.text('تسجيل العميل'), findsOneWidget);
    expect(find.text('الاسم بالكامل'), findsOneWidget);
    expect(find.text('رقم الموبايل المصري'), findsOneWidget);
    expect(find.text('إرسال رمز التحقق'), findsOneWidget);
  });

  testWidgets('driver entry opens driver registration', (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا سائق'));
    await tester.pumpAndSettle();

    expect(find.text('تسجيل السائق'), findsOneWidget);
    expect(find.text('انضم إلى توكتوك كسائق'), findsOneWidget);
    expect(find.textContaining('تفعيل حساب السائق يتطلب مراجعة البيانات والمستندات واعتماد الإدارة.'), findsOneWidget);
  });

  testWidgets('registration does not pretend SMS verification is active',
      (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'محمد');
    await tester.enterText(find.byType(TextField).at(1), '01012345678');
    await tester.tap(find.text('متابعة والتحقق من الرقم'));
    await tester.pumpAndSettle();

    expect(find.text('التسجيل الفعلي يحتاج ربط خادم توكتوك أولًا. يمكنك استعراض الواجهة التجريبية.'), findsOneWidget);
    expect(find.text('رمز التحقق SMS'), findsNothing);
  });
  testWidgets('customer preview opens and bottom navigation destinations respond',
      (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('استعراض الواجهة (تجريبي)'));
    await tester.pumpAndSettle();

    expect(find.text('رايح فين؟'), findsOneWidget);
    await tester.tap(find.text('الرحلات'));
    await tester.pumpAndSettle();
    expect(find.text('رحلاتي'), findsNWidgets(2));
    expect(find.textContaining('سجل الرحلات سيظهر هنا'), findsOneWidget);
  });
  testWidgets('driver preview toggles local availability state', (tester) async {
    await tester.pumpWidget(const ToktokApp());

    await tester.tap(find.text('أنا سائق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('استعراض الواجهة (تجريبي)'));
    await tester.pumpAndSettle();

    expect(find.text('أنت غير متصل'), findsOneWidget);
    await tester.tap(find.text('بدء استقبال الطلبات'));
    await tester.pumpAndSettle();
    expect(find.text('أنت متصل الآن (محليًا)'), findsOneWidget);
    expect(find.text('إيقاف استقبال الطلبات'), findsOneWidget);
  });

}
