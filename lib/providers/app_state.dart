import 'package:material_ui/material_ui.dart';
import '../models/ai_character.dart';
import '../models/chat_settings.dart';
import '../models/chat_message.dart';
import '../services/settings_service.dart';
import '../services/character_service.dart';
import '../services/chat_history_service.dart';

class AppState extends ChangeNotifier {
  final SettingsService _settingsService = SettingsService();
  final CharacterService _characterService = CharacterService();
  final ChatHistoryService _historyService = ChatHistoryService();

  ChatSettings _settings = ChatSettings.defaults();
  AiCharacter? _activeCharacter;
  List<AiCharacter> _characters = [];
  final List<ChatMessage> _messages = [];
  bool _isLoading = true;

  ChatSettings get settings => _settings;
  AiCharacter? get activeCharacter => _activeCharacter;
  List<AiCharacter> get characters => _characters;
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _settings = await _settingsService.loadSettings();
    _characters = await _characterService.getCharacters();
    _activeCharacter = await _characterService.getActiveCharacter();

    if (_activeCharacter != null) {
      await loadHistory(_activeCharacter!.id);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateSettings(ChatSettings newSettings) async {
    _settings = newSettings;
    await _settingsService.saveSettings(newSettings);
    notifyListeners();
  }

  Future<void> setActiveCharacter(AiCharacter character) async {
    _activeCharacter = character;
    await _characterService.setActiveCharacterId(character.id);
    await loadHistory(character.id);
    notifyListeners();
  }

  Future<void> loadHistory(String characterId) async {
    final history = await _historyService.loadHistory(characterId);
    _messages.clear();
    if (history.isNotEmpty) {
      _messages.addAll(history);
    } else if (_activeCharacter != null) {
      _messages.add(
        ChatMessage(
          id: 'initial_greeting',
          role: 'assistant',
          content: _activeCharacter!.firstImpression,
          timestamp: DateTime.now(),
        ),
      );
    }
    notifyListeners();
  }

  Future<void> saveHistory() async {
    if (_activeCharacter != null) {
      await _historyService.saveHistory(_activeCharacter!.id, _messages);
    }
  }

  Future<void> clearHistory() async {
    if (_activeCharacter != null) {
      await _historyService.clearHistory(_activeCharacter!.id);
      _messages.clear();
      _messages.add(
        ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'assistant',
          content: _activeCharacter!.firstImpression,
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  Future<void> reloadCharacters() async {
    _characters = await _characterService.getCharacters();
    notifyListeners();
  }
}
