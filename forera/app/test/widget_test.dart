import 'package:flutter_test/flutter_test.dart';
import 'package:forera/main.dart';

void main() {
  testWidgets('customer registration is separate from courier registration', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    expect(find.text('الدخول كعميل'), findsOneWidget);
    expect(find.text('التسجيل / الدخول كمندوب'), findsOneWidget);
    await tester.tap(find.text('الدخول كعميل'));
    await tester.pumpAndSettle();
    expect(find.text('إنشاء حساب عميل'), findsOneWidget);
    expect(find.text('البريد الإلكتروني (اختياري)'), findsOneWidget);
  });

  testWidgets('courier has a dedicated registration form', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    await tester.tap(find.text('التسجيل / الدخول كمندوب'));
    await tester.pumpAndSettle();
    expect(find.text('إنشاء حساب مندوب'), findsOneWidget);
    expect(find.text('رقم بطاقة الرقم القومي (14 رقمًا)'), findsOneWidget);
    expect(find.text('سيظل حساب المندوب قيد المراجعة ولن يستقبل طلبات قبل اعتماد الإدارة واستكمال مستندات التحقق.'), findsOneWidget);
  });
}
