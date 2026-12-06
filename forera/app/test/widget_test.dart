import 'package:flutter_test/flutter_test.dart';
import 'package:forera/main.dart';

void main() {
  testWidgets('renders free-form errand request form', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    expect(find.text('فوريرا'), findsOneWidget);
    expect(find.text('اطلب أي حاجة..'), findsOneWidget);
    expect(find.text('اكتب طلبك بالتفصيل'), findsOneWidget);
    expect(find.text('اطلب مندوب'), findsOneWidget);
    expect(find.text('رحلة الطلب'), findsOneWidget);
  });
}
