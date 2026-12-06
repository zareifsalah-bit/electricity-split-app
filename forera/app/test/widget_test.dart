import 'package:flutter_test/flutter_test.dart';
import 'package:forera/main.dart';

void main() {
  testWidgets('shows separate customer and courier entry choices', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    expect(find.text('FORERA | فوريرا'), findsOneWidget);
    expect(find.text('الدخول كعميل'), findsOneWidget);
    expect(find.text('التسجيل / الدخول كمندوب'), findsOneWidget);
    await tester.tap(find.text('الدخول كعميل'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب طلبك بالتفصيل'), findsOneWidget);
  });

  testWidgets('courier option opens courier work area', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    await tester.tap(find.text('التسجيل / الدخول كمندوب'));
    await tester.pumpAndSettle();
    expect(find.text('الطلبات المتاحة'), findsOneWidget);
    expect(find.text('قبول الطلب'), findsOneWidget);
  });
}
