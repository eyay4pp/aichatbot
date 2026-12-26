import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_settings.dart';

class StableDiffusionApiService {
  Future<bool> checkConnection(ChatSettings settings) async {
    try {
      final url = Uri.parse(settings.sdOptionsUrl);
      final response = await http.get(url).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      try {
        final samplersUrl = Uri.parse('${settings.sdBaseUrl}/sdapi/v1/samplers');
        final response = await http.get(samplersUrl).timeout(const Duration(seconds: 3));
        return response.statusCode == 200;
      } catch (_) {
        return false;
      }
    }
  }

  Future<String> generateImage({
    required String sceneTags,
    required ChatSettings settings,
  }) async {
    final url = Uri.parse(settings.sdTxt2ImgUrl);

    final prompt = '${settings.qualityPrefix}, $sceneTags';

    final requestBody = jsonEncode({
      'prompt': prompt,
      'negative_prompt': settings.negativePrompt,
      'steps': 24,
      'cfg_scale': 6.5,
      'width': 512,
      'height': 768,
      'sampler_name': 'DPM++ 2M Karras',
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(const Duration(seconds: 120));

      if (response.statusCode != 200) {
        throw Exception('SD WebUI error (${response.statusCode}): ${response.body}');
      }

      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      final images = jsonMap['images'] as List<dynamic>?;

      if (images != null && images.isNotEmpty) {
        return images[0] as String; // Base64 encoded PNG string
      } else {
        throw Exception('No images returned from SD WebUI');
      }
    } catch (e) {
      rethrow;
    }
  }
}
