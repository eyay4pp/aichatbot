import 'package:material_ui/material_ui.dart';
import 'chat_screen.dart';
import 'character_manager_screen.dart';
import 'settings_screen.dart';
import '../providers/app_state.dart';

class MainNavigationScreen extends StatefulWidget {
  final AppState appState;
  const MainNavigationScreen({super.key, required this.appState});

  @override
  State<MainNavigationScreen> createState() => MainNavigationScreenState();

  static MainNavigationScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainNavigationScreenState>();
}

class MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void switchToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        if (widget.appState.isLoading || widget.appState.activeCharacter == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final screens = [
          ChatScreen(
            key: const PageStorageKey('chat_tab'),
            appState: widget.appState,
          ),
          CharacterManagerScreen(
            key: const PageStorageKey('browse_tab'),
            appState: widget.appState,
          ),
          SettingsScreen(
            key: const PageStorageKey('settings_tab'),
            appState: widget.appState,
          ),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble),
                label: 'Message',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Browse Hub',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
