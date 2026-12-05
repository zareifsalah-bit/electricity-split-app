import 'package:flutter/material.dart';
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

  testWidgets('customer registration requires name and phone and makes email optional', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 1920));
    await tester.view.setDevicePixelRatio(1);
    await tester.pumpWidget(const ToktokApp());
    await tester.tap(find.text('أنا عميل'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل العميل'), findsOneWidget);
    expect(find.text('الاسم بالكامل'), findsOneWidget);
    expect(find.text('رقم الموبايل المصري'), findsOneWidget);
    expect(find.text('البريد الإلكتروني (اختياري)'), findsOneWidget);
    expect(find.text('إرسال رمز التحقق'), findsOneWidget);
    await tester.view.resetPhysicalSize();
    await tester.view.resetDevicePixelRatio();
  });

  testWidgets('driver registration displays all mandatory verification documents', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 2400));
    await tester.view.setDevicePixelRatio(1);
    await tester.pumpWidget(const ToktokApp());
    await tester.tap(find.text('أنا سائق'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل السائق'), findsOneWidget);
    expect(find.text('الاسم بالكامل'), findsOneWidget);
    expect(find.text('رقم الموبايل المصري'), findsOneWidget);
    expect(find.text('مستندات السائق (كلها إلزامية)'), findsOneWidget);
    expect(find.text('بطاقة الرقم القومي — الوجه الأمامي'), findsOneWidget);
    expect(find.text('بطاقة الرقم القومي — الوجه الخلفي'), findsOneWidget);
    expect(find.text('فيش وتشبيه جنائي'), findsOneWidget);
    expect(find.text('إثبات رسمي أن خط الموبايل مسجل باسمك'), findsOneWidget);
    await tester.view.resetPhysicalSize();
    await tester.view.resetDevicePixelRatio();
  });
}
