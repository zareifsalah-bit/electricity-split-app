import 'package:flutter_test/flutter_test.dart';
import 'package:toktok/backend/toktok_backend.dart';

void main() {
  test('backend remains safely disabled without project configuration', () {
    expect(ToktokBackend.isConfigured, isFalse);
    expect(() => ToktokBackend.client, throwsStateError);
  });
}
