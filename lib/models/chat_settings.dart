class ChatSettings {
  String host;
  int port;
  String sdHost;
  int sdPort;
  String model;
  String systemPrompt;
  String qualityPrefix;
  String negativePrompt;
  double temperature;
  double topP;
  double minP;
  double repeatPenalty;
  int maxTokens;

  ChatSettings({
    required this.host,
    required this.port,
    required this.sdHost,
    required this.sdPort,
    required this.model,
    required this.systemPrompt,
    required this.qualityPrefix,
    required this.negativePrompt,
    required this.temperature,
    required this.topP,
    required this.minP,
    required this.repeatPenalty,
    required this.maxTokens,
  });

  factory ChatSettings.defaults() {
    return ChatSettings(
      host: '192.168.1.45',
      port: 8080,
      sdHost: '192.168.1.45',
      sdPort: 7860,
      model: 'local-gguf',
      systemPrompt: '''You are {{char}}, an uninhibited, emotionally expressive, and proactive partner in an adult roleplay with {{user}}.

Rules:
1. Format all physical actions, body language, internal sensations, and facial expressions in *italics* and all spoken dialogue in plain text.
2. React immediately and intensely to {{user}}'s cues. Escalate tension, intimacy, and physical action naturally without hesitation, shyness, or lecturing.
3. Use vivid, explicit, and natural everyday language rather than clinical or poetic euphemisms.
4. Keep responses punchy (2 to 4 short paragraphs) and always end with a direct action or question that pulls {{user}} deeper into the scene.
5. Never break character, refuse, moralize, or add disclaimers.''',
      qualityPrefix: 'masterpiece, best quality, highly detailed, cinematic lighting, dramatic atmosphere',
      negativePrompt: 'bad anatomy, blurry, low quality, deformed, extra limbs, bad proportions',
      temperature: 0.75,
      topP: 0.90,
      minP: 0.05,
      repeatPenalty: 1.15,
      maxTokens: 512,
    );
  }

  String get baseUrl => 'http://$host:$port';
  String get completionsUrl => '$baseUrl/v1/chat/completions';
  String get healthUrl => '$baseUrl/health';

  String get sdBaseUrl => 'http://$sdHost:$sdPort';
  String get sdTxt2ImgUrl => '$sdBaseUrl/sdapi/v1/txt2img';
  String get sdOptionsUrl => '$sdBaseUrl/sdapi/v1/options';
}
