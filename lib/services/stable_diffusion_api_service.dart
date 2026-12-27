import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_settings.dart';

class SdProgressInfo {
  final double progress;
  final String? currentImageBase64;

  SdProgressInfo({required this.progress, this.currentImageBase64});
}

class StableDiffusionApiService {
  static const String _adultNegativePrompt = 'child, childlike, underage, loli, shota';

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

  Future<String?> autoDiscoverSdIp(int port, {String? knownHostIp}) async {
    final Set<String> subnets = {};
    if (knownHostIp != null && knownHostIp.isNotEmpty) {
      final parts = knownHostIp.split('.');
      if (parts.length == 4) {
        subnets.add('${parts[0]}.${parts[1]}.${parts[2]}');
      }
    }
    subnets.addAll(['192.168.1', '192.168.0', '192.168.43', '10.0.0']);

    final commonIps = [
      2, 3, 4, 5, 10, 11, 12, 15, 20, 25, 30, 35, 40, 45, 50, 51, 52, 53, 54, 55, 56,
      60, 70, 80, 90, 100, 101, 102, 103, 104, 105, 106, 110, 120, 130, 140, 150, 199, 200
    ];

    for (final subnet in subnets) {
      for (final i in commonIps) {
        final ip = '$subnet.$i';
        try {
          final url = Uri.parse('http://$ip:$port/sdapi/v1/samplers');
          final response = await http.get(url).timeout(const Duration(milliseconds: 300));
          if (response.statusCode == 200) {
            return ip;
          }
        } catch (_) {}
      }
    }
    return null;
  }

  Future<String> generateImage({
    required String sceneTags,
    required ChatSettings settings,
    String? stylePromptTags,
    String? referenceImageBase64,
  }) async {
    final bool isImg2Img = referenceImageBase64 != null && referenceImageBase64.isNotEmpty;
    final url = Uri.parse(
      isImg2Img ? '${settings.sdBaseUrl}/sdapi/v1/img2img' : settings.sdTxt2ImgUrl,
    );

    final List<String> promptParts = [];
    if (settings.qualityPrefix.isNotEmpty) promptParts.add(settings.qualityPrefix);
    promptParts.add('adult');
    if (stylePromptTags != null && stylePromptTags.trim().isNotEmpty) {
      promptParts.add(stylePromptTags.trim());
    }
    if (sceneTags.trim().isNotEmpty) {
      promptParts.add(sceneTags.trim());
    }
    final fullPrompt = promptParts.join(', ');

    final List<String> negParts = [];
    if (settings.negativePrompt.isNotEmpty) negParts.add(settings.negativePrompt);
    negParts.add(_adultNegativePrompt);
    final fullNegativePrompt = negParts.join(', ');

    final Map<String, dynamic> requestBodyMap = {
      'prompt': fullPrompt,
      'negative_prompt': fullNegativePrompt,
      'steps': 24,
      'cfg_scale': 6.5,
      'width': 512,
      'height': 768,
      'sampler_name': 'DPM++ 2M Karras',
    };

    if (isImg2Img) {
      requestBodyMap['init_images'] = [referenceImageBase64];
      requestBodyMap['denoising_strength'] = 0.6;
    }

    final requestBody = jsonEncode(requestBodyMap);

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(const Duration(seconds: 300));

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

  Future<String> interrogateImage({
    required String imageBase64,
    required ChatSettings settings,
  }) async {
    final url = Uri.parse('${settings.sdBaseUrl}/sdapi/v1/interrogate');
    final requestBody = jsonEncode({
      'image': imageBase64,
      'model': 'deepbooru',
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(const Duration(seconds: 120));

      if (response.statusCode != 200) {
        throw Exception('SD Interrogate error (${response.statusCode}): ${response.body}');
      }

      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      return jsonMap['caption'] as String? ?? '';
    } catch (e) {
      return '';
    }
  }

  Future<SdProgressInfo> getProgress(ChatSettings settings) async {
    final url = Uri.parse('${settings.sdBaseUrl}/sdapi/v1/progress?skip_current_image=false');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
        final progress = (jsonMap['progress'] as num?)?.toDouble() ?? 0.0;
        final currentImg = jsonMap['current_image'] as String?;
        return SdProgressInfo(
          progress: progress,
          currentImageBase64: currentImg != null && currentImg.isNotEmpty ? currentImg : null,
        );
      }
    } catch (_) {}
    return SdProgressInfo(progress: 0.0);
  }

  Future<void> interrupt(ChatSettings settings) async {
    final url = Uri.parse('${settings.sdBaseUrl}/sdapi/v1/interrupt');
    try {
      await http.post(url).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
}
