import 'package:flutter_test/flutter_test.dart';

import 'package:aichatbot/main.dart';

void main() {
  testWidgets('LlamaChatApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LlamaChatApp());

    // Verify app title or initial state
    expect(find.text('Local Llama Chat'), findsNothing);
  });
}
