import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_character.dart';

class CharacterService {
  static const String _keyCharacters = 'saved_ai_characters';
  static const String _keyActiveCharacterId = 'active_ai_character_id';

  Future<List<AiCharacter>> getCharacters() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyCharacters);
    if (jsonString == null) {
      return [_defaultCharacter()];
    }
    try {
      final List<dynamic> list = jsonDecode(jsonString);
      final chars = list.map((e) => AiCharacter.fromJson(e)).toList();
      return chars.isEmpty ? [_defaultCharacter()] : chars;
    } catch (_) {
      return [_defaultCharacter()];
    }
  }

  Future<void> saveCharacters(List<AiCharacter> characters) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(characters.map((c) => c.toJson()).toList());
    await prefs.setString(_keyCharacters, jsonString);
  }

  Future<AiCharacter?> getActiveCharacter() async {
    final chars = await getCharacters();
    final prefs = await SharedPreferences.getInstance();
    final activeId = prefs.getString(_keyActiveCharacterId);

    if (activeId != null) {
      for (final c in chars) {
        if (c.id == activeId) return c;
      }
    }
    return chars.first;
  }

  Future<void> setActiveCharacterId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveCharacterId, id);
  }

  Future<void> addOrUpdateCharacter(AiCharacter character) async {
    final chars = await getCharacters();
    final index = chars.indexWhere((c) => c.id == character.id);
    if (index >= 0) {
      chars[index] = character;
    } else {
      chars.add(character);
    }
    await saveCharacters(chars);
  }

  Future<void> deleteCharacter(String id) async {
    var chars = await getCharacters();
    if (chars.length <= 1) return;
    chars.removeWhere((c) => c.id == id);
    await saveCharacters(chars);
  }

  AiCharacter _defaultCharacter() {
    return AiCharacter(
      id: 'default_luna',
      name: 'Luna',
      appearance: 'Silver hair, expressive amber eyes, wearing casual futuristic attire.',
      personality: 'Witty, deeply curious, highly analytical, and warm.',
      background: 'An advanced digital companion residing on your local network node.',
      firstImpression: 'Hello there! I am Luna. What shall we explore or create together today?',
      greetingStyle: 'Warm and intellectual',
    );
  }
}
