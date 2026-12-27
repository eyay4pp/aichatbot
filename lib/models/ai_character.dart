class AiCharacter {
  final String id;
  String name;
  int age;
  String gender;
  String appearance;
  String personality;
  String background;
  String firstImpression;
  String greetingStyle;
  String? avatarPath;

  AiCharacter({
    required this.id,
    required this.name,
    required this.age,
    this.gender = 'Female',
    required this.appearance,
    required this.personality,
    required this.background,
    required this.firstImpression,
    this.greetingStyle = 'Natural',
    this.avatarPath,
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

  static String? getSafetyWarning(String text) {
    final lower = text.toLowerCase();
    final forbidden = [
      'minor', 'child', 'kid', 'school', 'underage', 'baby', 'infant',
      'toddler', 'student', 'loli', 'shota', 'lolita', 'pedophile', 'nubile',
      'preteen', 'tween', 'high school', 'middle school', 'elementary'
    ];
    for (final word in forbidden) {
      if (lower.contains(word)) {
        return 'Warning: Restricted term "$word" detected. Continuing generation/saving.';
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'gender': gender,
      'appearance': appearance,
      'personality': personality,
      'background': background,
      'firstImpression': firstImpression,
      'greetingStyle': greetingStyle,
      'avatarPath': avatarPath,
    };
  }

  factory AiCharacter.fromJson(Map<String, dynamic> json) {
    return AiCharacter(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name'] ?? 'Luna',
      age: json['age'] ?? 25,
      gender: json['gender'] ?? 'Female',
      appearance: json['appearance'] ?? 'Silver hair, expressive amber eyes, wearing casual futuristic attire.',
      personality: json['personality'] ?? 'Witty, deeply curious, highly analytical, and warm.',
      background: json['background'] ?? 'An advanced digital companion residing on your local network node.',
      firstImpression: json['firstImpression'] ?? 'Hello there! I am Luna. What shall we explore or create together today?',
      greetingStyle: json['greetingStyle'] ?? 'Natural',
      avatarPath: json['avatarPath'],
    );
  }

  String toSystemPrompt(String globalSettingsPrompt) {
    final processedGlobalPrompt = globalSettingsPrompt
        .replaceAll('{{char}}', name)
        .replaceAll('{{user}}', 'User');

    return '''$processedGlobalPrompt

[CHARACTER PROFILE]
Name: $name
Gender: $gender
Age: $age
Appearance: $appearance
Personality: $personality
Background: $background
Greeting Style: $greetingStyle''';
  }
}
