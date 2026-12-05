import 'package:flutter/material.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:toktok/main.dart';

void main() {
  testWidgets('welcome screen presents customer and driver entry points', (tester) async {
    await tester.pumpWidget(const ToktokApp());
    expect(find.text('توكتوك'), findsOneWidget);
    expect(find.text('أنا عميل'), findsOneWidget);
    expect(find.text('أنا سائق'), findsOneWidget);
    expect(find.text('تلا والقرى المجاورة'), findsOneWidget);
  });

  testWidgets('customer registration shows required details and optional email', (tester) async {
    await tester.pumpWidget(const ToktokApp());
    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل العميل'), findsOneWidget);
    expect(find.text('الاسم بالكامل'), findsOneWidget);
    expect(find.text('رقم الموبايل المصري'), findsOneWidget);
    expect(find.text('البريد الإلكتروني (اختياري)'), findsOneWidget);
    expect(find.text('إرسال رمز التحقق'), findsOneWidget);
  });

  testWidgets('driver registration displays mandatory verification documents', (tester) async {
    await tester.pumpWidget(const ToktokApp());
    await tester.tap(find.text('أنا سائق'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل السائق'), findsOneWidget);
    expect(find.text('الاسم بالكامل'), findsOneWidget);
    expect(find.text('رقم الموبايل المصري'), findsOneWidget);
    expect(find.text('مستندات السائق (كلها إلزامية)'), findsOneWidget);
    expect(find.text('بطاقة الرقم القومي — الوجه الأمامي'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('بطاقة الرقم القومي — الوجه الخلفي'), 250,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('بطاقة الرقم القومي — الوجه الخلفي'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('فيش وتشبيه جنائي'), 250,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('فيش وتشبيه جنائي'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('إثبات رسمي أن خط الموبايل مسجل باسمك'), 250,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('إثبات رسمي أن خط الموبايل مسجل باسمك'), findsOneWidget);
  });
}
