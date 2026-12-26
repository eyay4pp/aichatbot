import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aichatbot/providers/app_state.dart';
import 'package:aichatbot/screens/main_navigation_screen.dart';

void main() {
  testWidgets('MainNavigationScreen smoke test', (WidgetTester tester) async {
    final appState = AppState();
    await tester.pumpWidget(MaterialApp(home: MainNavigationScreen(appState: appState)));
    expect(find.text('Message'), findsOneWidget);
  });
}
