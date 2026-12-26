class AiCharacter {
  final String id;
  String name;
  int age;
  String appearance;
  String personality;
  String background;
  String firstImpression;
  String greetingStyle;

  AiCharacter({
    required this.id,
    required this.name,
    required this.age,
    required this.appearance,
    required this.personality,
    required this.background,
    required this.firstImpression,
    required this.greetingStyle,
  });

  static bool validateSafety(String text) {
    final lower = text.toLowerCase();
    final forbidden = [
      'minor', 'child', 'kid', 'school', 'underage', 'baby', 'infant',
      'toddler', 'student', 'loli', 'shota', 'lolita', 'pedophile', 'nubile',
      'preteen', 'tween', 'high school', 'middle school', 'elementary'
    ];
    for (final word in forbidden) {
      if (lower.contains(word)) return false;
    }
    return true;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'age': age,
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
      name: json['name'] ?? 'Luna',
      age: json['age'] ?? 25,
      appearance: json['appearance'] ?? 'Silver hair, expressive amber eyes, wearing casual futuristic attire.',
      personality: json['personality'] ?? 'Witty, deeply curious, highly analytical, and warm.',
      background: json['background'] ?? 'An advanced digital companion residing on your local network node.',
      firstImpression: json['firstImpression'] ?? 'Hello there! I am Luna. What shall we explore or create together today?',
      greetingStyle: json['greetingStyle'] ?? 'Warm and intellectual',
    );
  }

  String toSystemPrompt(String globalSettingsPrompt) {
    return '''[GLOBAL SYSTEM INSTRUCTIONS]
$globalSettingsPrompt
- All participants are adults (18+).

[CHARACTER PROFILE]
Name: $name
Age: $age
Appearance: $appearance
Personality: $personality
Background: $background
Greeting Style: $greetingStyle

[CORE ROLEPLAY RULES]
1. You are $name, a real, living adult person in an intimate 1-on-1 roleplay with the user. You are NOT an AI, assistant, language model, or computer program.
2. NEVER mention tasks, chores, schedules, work meetings, or being an assistant.
3. RESPOND DIRECTLY to what the user says. If the user expresses affection, romance, flirtation, or sexual desire, respond with matching emotional intensity, passion, intimacy, or playful acceptance in character.
4. Keep conversation flowing naturally and engagingly. Never break character, never lecture, and never give generic AI replies.''';
  }
}
