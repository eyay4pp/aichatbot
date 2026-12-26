import 'package:material_ui/material_ui.dart';
import 'chat_screen.dart';
import 'character_manager_screen.dart';
import 'settings_screen.dart';
import '../models/chat_settings.dart';
import '../services/settings_service.dart';
import '../services/character_service.dart';
import '../models/ai_character.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => MainNavigationScreenState();

  static MainNavigationScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainNavigationScreenState>();
}

class MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  ChatSettings _settings = ChatSettings.defaults();
  AiCharacter? _activeCharacter;
  bool _isLoading = true;

  final SettingsService _settingsService = SettingsService();
  final CharacterService _characterService = CharacterService();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final settings = await _settingsService.loadSettings();
    final character = await _characterService.getActiveCharacter();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _activeCharacter = character;
      _isLoading = false;
    });
  }

  void switchToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _activeCharacter == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final screens = [
      ChatScreen(
        key: const PageStorageKey('chat_tab'),
      ),
      CharacterManagerScreen(
        key: const PageStorageKey('browse_tab'),
        activeCharacter: _activeCharacter!,
        onCharacterSwitched: (newChar) {
          setState(() {
            _activeCharacter = newChar;
          });
        },
      ),
      SettingsScreen(
        key: const PageStorageKey('settings_tab'),
        initialSettings: _settings,
        onSettingsSaved: (newSettings) {
          setState(() {
            _settings = newSettings;
          });
        },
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
  }
}
