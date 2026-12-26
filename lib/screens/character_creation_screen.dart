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
    _appearanceController = TextEditingController(text: c?.appearance ?? '');
    _personalityController = TextEditingController(text: c?.personality ?? '');
    _backgroundController = TextEditingController(text: c?.background ?? '');
    _firstImpressionController = TextEditingController(text: c?.firstImpression ?? '');
    _greetingStyleController = TextEditingController(text: c?.greetingStyle ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _appearanceController.dispose();
    _personalityController.dispose();
    _backgroundController.dispose();
    _firstImpressionController.dispose();
    _greetingStyleController.dispose();
    super.dispose();
  }

  void _saveCharacter() async {
    if (!_formKey.currentState!.validate()) return;

    final id = widget.characterToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final character = AiCharacter(
      id: id,
      name: _nameController.text.trim(),
      appearance: _appearanceController.text.trim(),
      personality: _personalityController.text.trim(),
      background: _backgroundController.text.trim(),
      firstImpression: _firstImpressionController.text.trim(),
      greetingStyle: _greetingStyleController.text.trim(),
    );

    await _characterService.addOrUpdateCharacter(character);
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
              'Define Your AI Companion',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Craft a unique personality, appearance, and background. Your local Llama model will fully embody this character.',
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name: What should I be called?',
                border: OutlineInputBorder(),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _appearanceController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Appearance: How do I look? (Detailed visual description for SD image generation)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please describe appearance' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _personalityController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Personality: What's my personality like? (Traits, tone, quirks)",
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please describe personality' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _backgroundController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Background: What's my history? (Where from, occupation, lore)",
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please describe background' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _firstImpressionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'First Impression: How should I introduce myself?',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter first impression' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _greetingStyleController,
              decoration: const InputDecoration(
                labelText: 'Greeting Style: How do I greet the user? (Casual, formal, playful, etc.)',
                border: OutlineInputBorder(),
              ),
              validator: (val) => val == null || val.trim().isEmpty ? 'Please specify greeting style' : null,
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
                label: Text(isEditing ? 'Save Changes & Embody' : 'Create & Start Chatting', style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
