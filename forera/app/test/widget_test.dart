import 'package:flutter_test/flutter_test.dart';
import 'package:forera/main.dart';

void main() {
  testWidgets('home renders FORERA brand and categories', (tester) async {
    await tester.pumpWidget(const ForeraApp());
    expect(find.text('FORERA'), findsOneWidget);
    expect(find.text('أهلاً بيك في فوريرا 👋'), findsOneWidget);
    expect(find.text('اطلب حسب النوع'), findsOneWidget);
    expect(find.text('مطاعم'), findsOneWidget);
  });
}
