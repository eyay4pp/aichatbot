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
      systemPrompt: 'You are a character in an immersive 1-on-1 roleplay. Never break character or act like an assistant.',
      qualityPrefix: 'masterpiece, best quality, highly detailed, cinematic lighting, dramatic atmosphere',
      negativePrompt: 'bad anatomy, blurry, low quality, deformed, extra limbs, bad proportions',
      temperature: 0.85,
      topP: 0.92,
      minP: 0.05,
      repeatPenalty: 1.05,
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
