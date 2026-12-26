class AiCharacter {
  final String id;
  String name;
  String appearance;
  String personality;
  String background;
  String firstImpression;
  String greetingStyle;

  AiCharacter({
    required this.id,
    required this.name,
    required this.appearance,
    required this.personality,
    required this.background,
    required this.firstImpression,
    required this.greetingStyle,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'appearance': appearance,
      'personality': personality,
      'background': background,
      'firstImpression': firstImpression,
      'greetingStyle': greetingStyle,
    };
  }

  factory AiCharacter.fromJson(Map<String, dynamic> json) {
    return AiCharacter(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name'] ?? 'Assistant',
      appearance: json['appearance'] ?? 'Friendly AI assistant',
      personality: json['personality'] ?? 'Helpful, polite, and intelligent',
      background: json['background'] ?? 'Created locally on llama.cpp',
      firstImpression: json['firstImpression'] ?? 'Hello! I am ready to help you.',
      greetingStyle: json['greetingStyle'] ?? 'Casual and warm',
    );
  }

  String toSystemPrompt() {
    return 'You are $name. Appearance: $appearance. Personality: $personality. Background: $background. Greeting style: $greetingStyle. Always stay fully in character, reflecting your background, traits, and appearance in your tone and responses.';
  }
}
