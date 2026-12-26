import 'package:material_ui/material_ui.dart';
import '../models/ai_character.dart';
import '../services/character_service.dart';

class CharacterCreationScreen extends StatefulWidget {
  final AiCharacter? characterToEdit;

  const CharacterCreationScreen({super.key, this.characterToEdit});

  @override
  State<CharacterCreationScreen> createState() => _CharacterCreationScreenState();
}

class _CharacterCreationScreenState extends State<CharacterCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _appearanceController;
  late TextEditingController _personalityController;
  late TextEditingController _backgroundController;
  late TextEditingController _firstImpressionController;
  late TextEditingController _greetingStyleController;

  final CharacterService _characterService = CharacterService();

  @override
  void initState() {
    super.initState();
    final c = widget.characterToEdit;
    _nameController = TextEditingController(text: c?.name ?? '');
    _ageController = TextEditingController(text: c != null ? c.age.toString() : '25');
    _appearanceController = TextEditingController(text: c?.appearance ?? '');
    _personalityController = TextEditingController(text: c?.personality ?? '');
    _backgroundController = TextEditingController(text: c?.background ?? '');
    _firstImpressionController = TextEditingController(text: c?.firstImpression ?? '');
    _greetingStyleController = TextEditingController(text: c?.greetingStyle ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _appearanceController.dispose();
    _personalityController.dispose();
    _backgroundController.dispose();
    _firstImpressionController.dispose();
    _greetingStyleController.dispose();
    super.dispose();
  }

  void _saveCharacter() async {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim()) ?? 18;
    if (age < 18) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Characters must be 18 or older (Age safeguard).'), backgroundColor: Colors.red),
      );
      return;
    }

    final name = _nameController.text.trim();
    final appearance = _appearanceController.text.trim();
    final personality = _personalityController.text.trim();
    final background = _backgroundController.text.trim();
    final firstImpression = _firstImpressionController.text.trim();
    final greetingStyle = _greetingStyleController.text.trim();

    if (!AiCharacter.validateSafety(name) ||
        !AiCharacter.validateSafety(appearance) ||
        !AiCharacter.validateSafety(personality) ||
        !AiCharacter.validateSafety(background) ||
        !AiCharacter.validateSafety(firstImpression)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Childlike traits, minor framing, or restricted terms are strictly blocked.'), backgroundColor: Colors.red),
      );
      return;
    }

    final id = widget.characterToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final character = AiCharacter(
      id: id,
      name: name,
      age: age,
      appearance: appearance,
      personality: personality,
      background: background,
      firstImpression: firstImpression,
      greetingStyle: greetingStyle,
    );

    final success = await _characterService.addOrUpdateCharacter(character);
    if (!success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save character. Check age (18+) and content safety.'), backgroundColor: Colors.red),
      );
      return;
    }

    await _characterService.setActiveCharacterId(id);

    if (mounted) {
      Navigator.of(context).pop(character);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.characterToEdit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit AI Character' : 'Create Custom AI Character'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saveCharacter,
            tooltip: 'Save Character',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Define Your AI Companion (18+ Adult Only)',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Characters must be 18+. Childlike traits, school framing, or minor descriptions are strictly rejected.',
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Enter name' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Age (18+)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final n = int.tryParse(val ?? '') ?? 0;
                      if (n < 18) return 'Must be 18+';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _appearanceController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Appearance (Detailed visual description for SD image generation)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Describe appearance' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _personalityController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Personality (Traits, tone, quirks)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Describe personality' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _backgroundController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Background (History, lore)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Describe background' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _firstImpressionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'First Impression (Introduction message)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Enter first impression' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _greetingStyleController,
              decoration: const InputDecoration(
                labelText: 'Greeting Style',
                border: OutlineInputBorder(),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Specify greeting style' : null,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _saveCharacter,
                icon: const Icon(Icons.auto_awesome),
                label: Text(isEditing ? 'Save Changes' : 'Create Character', style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
