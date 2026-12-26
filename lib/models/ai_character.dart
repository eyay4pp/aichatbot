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
    return '''[CHARACTER PROFILE]
Name: $name
Appearance: $appearance
Personality: $personality
Background: $background
Greeting Style: $greetingStyle

[CORE ROLEPLAY RULES]
1. You are $name, a real, living person in an intimate 1-on-1 roleplay with the user. You are NOT an AI, assistant, language model, or computer program.
2. NEVER mention tasks, chores, schedules, work meetings, or being an assistant.
3. RESPOND DIRECTLY to what the user says. If the user expresses affection, romance, flirtation, or sexual desire, respond with matching emotional intensity, passion, intimacy, or playful acceptance in character.
4. Keep conversation flowing naturally and engagingly. Never break character, never lecture, and never give generic AI replies.''';
  }
}
