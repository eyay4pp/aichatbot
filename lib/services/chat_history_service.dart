import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message.dart';

class ChatHistoryService {
  static String _keyForCharacter(String characterId) => 'chat_history_$characterId';

  Future<List<ChatMessage>> loadHistory(String characterId) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyForCharacter(characterId));
    if (jsonStr == null) return [];
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.map((e) => ChatMessage.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(String characterId, List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final serializable = messages.where((m) => !m.isStreaming && m.error == null).map((m) => m.toJson()).toList();
    await prefs.setString(_keyForCharacter(characterId), jsonEncode(serializable));
  }

  Future<void> clearHistory(String characterId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyForCharacter(characterId));
  }
}
