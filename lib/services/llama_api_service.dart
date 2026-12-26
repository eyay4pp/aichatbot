import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import '../models/chat_settings.dart';
import '../models/ai_character.dart';

class LlamaApiService {
  http.Client? _client;

  Future<bool> checkConnection(ChatSettings settings) async {
    try {
      final url = Uri.parse(settings.healthUrl);
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      try {
        final modelsUrl = Uri.parse('${settings.baseUrl}/v1/models');
        final response = await http.get(modelsUrl).timeout(const Duration(seconds: 3));
        return response.statusCode == 200;
      } catch (_) {
        return false;
      }
    }
  }

  Future<String?> autoDiscoverRealmeIp(int port) async {
    final subnets = ['192.168.1', '192.168.0', '192.168.43', '10.0.0'];
    final commonIps = [1, 2, 45, 56, 100, 101, 102, 103, 104, 105, 106, 110, 150, 199];

    for (final subnet in subnets) {
      for (final i in commonIps) {
        final ip = '$subnet.$i';
        try {
          final url = Uri.parse('http://$ip:$port/health');
          final response = await http.get(url).timeout(const Duration(milliseconds: 350));
          if (response.statusCode == 200) {
            return ip;
          }
        } catch (_) {}
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _prepareMessages(List<ChatMessage> history, String systemPrompt) {
    final trimmedMessages = <Map<String, dynamic>>[];

    if (systemPrompt.isNotEmpty) {
      trimmedMessages.add({
        'role': 'system',
        'content': systemPrompt,
      });
    }

    final validHistory = history.where((m) => m.error == null).toList();
    final recentHistory = validHistory.length > 10 ? validHistory.sublist(validHistory.length - 10) : validHistory;

    int totalChars = systemPrompt.length;
    final tempList = <Map<String, dynamic>>[];

    for (final msg in recentHistory.reversed) {
      final entry = msg.toJson();
      final charLen = (msg.content).length;
      if (totalChars + charLen > 4000 && tempList.isNotEmpty) {
        break;
      }
      tempList.insert(0, entry);
      totalChars += charLen;
    }

    trimmedMessages.addAll(tempList);
    return trimmedMessages;
  }

  Stream<String> streamChatCompletion(
    List<ChatMessage> history,
    ChatSettings settings,
    AiCharacter character,
  ) async* {
    _client = http.Client();
    final url = Uri.parse(settings.completionsUrl);

    final systemPrompt = character.toSystemPrompt(settings.systemPrompt);
    final messagesPayload = _prepareMessages(history, systemPrompt);

    final charName = character.name;
    final stopStrings = [
      '\nUser:',
      '\nYOU:',
      '\n$charName:',
      '\n${charName.toLowerCase()}:',
      'User:',
      'YOU:',
      '$charName:',
      '<|im_end|>',
      '<|endoftext|>',
      '</s>',
    ];

    final requestBody = jsonEncode({
      'model': settings.model,
      'messages': messagesPayload,
      'temperature': settings.temperature,
      'top_p': settings.topP,
      'min_p': settings.minP,
      'repeat_penalty': settings.repeatPenalty,
      'max_tokens': settings.maxTokens,
      'stream': true,
      'stop': stopStrings,
    });

    try {
      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Accept'] = 'text/event-stream'
        ..body = requestBody;

      final streamedResponse = await _client!.send(request);

      if (streamedResponse.statusCode != 200) {
        final respBody = await streamedResponse.stream.bytesToString();
        throw Exception('Server error (${streamedResponse.statusCode}): $respBody');
      }

      final lineStream = streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      await for (final line in lineStream) {
        if (line.isEmpty) continue;
        if (line.startsWith(':')) continue;

        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6).trim();
          if (dataStr == '[DONE]') {
            break;
          }

          try {
            final jsonMap = jsonDecode(dataStr) as Map<String, dynamic>;
            final choices = jsonMap['choices'] as List<dynamic>?;
            if (choices != null && choices.isNotEmpty) {
              final delta = choices[0]['delta'] as Map<String, dynamic>?;
              if (delta != null && delta.containsKey('content')) {
                final content = delta['content'] as String?;
                if (content != null && content.isNotEmpty) {
                  yield content;
                }
              }
            }
          } catch (e) {
            // Skip malformed chunk
          }
        }
      }
    } catch (e) {
      rethrow;
    } finally {
      _client?.close();
      _client = null;
    }
  }

  Future<String> extractVisualTags(List<ChatMessage> history, ChatSettings settings, AiCharacter character) async {
    final url = Uri.parse(settings.completionsUrl);

    final validHistory = history.where((m) => m.error == null).toList();
    final recentHistory = validHistory.length > 4 ? validHistory.sublist(validHistory.length - 4) : validHistory;

    final messages = <Map<String, dynamic>>[
      {
        'role': 'system',
        'content': 'Convert the following roleplay scene into a single line of comma-separated Stable Diffusion image tags describing subjects, appearance, attire, pose, expression, setting, and lighting based on ${character.name}\'s appearance (${character.appearance}). Output ONLY tags, no sentences or explanations.',
      }
    ];

    for (final msg in recentHistory) {
      messages.add({
        'role': msg.role,
        'content': msg.content,
      });
    }

    final requestBody = jsonEncode({
      'model': settings.model,
      'messages': messages,
      'temperature': 0.4,
      'max_tokens': 120,
      'stream': false,
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode != 200) {
        throw Exception('Tag extraction failed (${response.statusCode}): ${response.body}');
      }

      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = jsonMap['choices'] as List<dynamic>?;
      if (choices != null && choices.isNotEmpty) {
        final message = choices[0]['message'] as Map<String, dynamic>?;
        if (message != null && message.containsKey('content')) {
          return (message['content'] as String? ?? '').trim();
        }
      }
      return '';
    } catch (e) {
      rethrow;
    }
  }

  void cancelSession() {
    _client?.close();
    _client = null;
  }
}
