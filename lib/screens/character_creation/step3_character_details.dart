import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/ai_character.dart';
import '../../services/character_service.dart';

class Step3CharacterDetails extends StatefulWidget {
  final AiCharacter? characterToEdit;
  final String? avatarBase64;
  final String? avatarFilePath;
  final String initialGender;
  final String appearanceTags;

  final TextEditingController nameController;
  final TextEditingController ageController;
  final TextEditingController introController;
  final TextEditingController personalityController;
  final TextEditingController welcomeMessageController;

  final VoidCallback onEditAvatar;
  final Function(AiCharacter savedCharacter) onSaveSuccess;

  const Step3CharacterDetails({
    super.key,
    this.characterToEdit,
    this.avatarBase64,
    this.avatarFilePath,
    required this.initialGender,
    required this.appearanceTags,
    required this.nameController,
    required this.ageController,
    required this.introController,
    required this.personalityController,
    required this.welcomeMessageController,
    required this.onEditAvatar,
    required this.onSaveSuccess,
  });

  @override
  State<Step3CharacterDetails> createState() => _Step3CharacterDetailsState();
}

class _Step3CharacterDetailsState extends State<Step3CharacterDetails> {
  final _formKey = GlobalKey<FormState>();
  late String _selectedGender;
  bool _isSaving = false;

  final CharacterService _characterService = CharacterService();

  @override
  void initState() {
    super.initState();
    _selectedGender = widget.initialGender.isNotEmpty ? widget.initialGender : 'Female';
  }

  Future<String?> _persistAvatarFile(String characterId) async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final avatarDir = Directory('${docDir.path}/avatars');
      if (!await avatarDir.exists()) {
        await avatarDir.create(recursive: true);
      }

      final targetPath = '${avatarDir.path}/avatar_$characterId.png';

      if (widget.avatarBase64 != null && widget.avatarBase64!.isNotEmpty) {
        final bytes = base64Decode(widget.avatarBase64!);
        final file = File(targetPath);
        await file.writeAsBytes(bytes);
        return targetPath;
      } else if (widget.avatarFilePath != null && widget.avatarFilePath!.isNotEmpty) {
        final sourceFile = File(widget.avatarFilePath!);
        if (await sourceFile.exists()) {
          final file = File(targetPath);
          await file.writeAsBytes(await sourceFile.readAsBytes());
          return targetPath;
        }
      }

      if (widget.characterToEdit != null && widget.characterToEdit!.avatarPath != null) {
        return widget.characterToEdit!.avatarPath;
      }
    } catch (e) {
      debugPrint('Error persisting avatar file: $e');
    }
    return widget.characterToEdit?.avatarPath;
  }

  void _saveCharacter() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    final age = int.tryParse(widget.ageController.text.trim()) ?? 18;
    if (age < 18) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Characters must be 18 or older (Age safeguard).'), backgroundColor: Colors.red),
      );
      return;
    }

    final name = widget.nameController.text.trim();
    final personality = widget.personalityController.text.trim();
    final background = widget.introController.text.trim();
    final firstImpression = widget.welcomeMessageController.text.trim();
    final appearance = widget.appearanceTags.isNotEmpty
        ? widget.appearanceTags
        : (widget.characterToEdit?.appearance ?? '$name visual appearance');

    if (!AiCharacter.validateSafety(name) ||
        !AiCharacter.validateSafety(_selectedGender) ||
        !AiCharacter.validateSafety(appearance) ||
        !AiCharacter.validateSafety(personality) ||
        !AiCharacter.validateSafety(background) ||
        !AiCharacter.validateSafety(firstImpression)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Childlike traits, minor framing, or restricted terms are strictly blocked.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final id = widget.characterToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final savedAvatarPath = await _persistAvatarFile(id);

    final character = AiCharacter(
      id: id,
      name: name,
      age: age,
      gender: _selectedGender,
      appearance: appearance,
      personality: personality,
      background: background,
      firstImpression: firstImpression,
      greetingStyle: widget.characterToEdit?.greetingStyle ?? 'Natural',
      avatarPath: savedAvatarPath,
    );

    final success = await _characterService.addOrUpdateCharacter(character);
    if (!success) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save character. Check age (18+) and content safety.'), backgroundColor: Colors.red),
      );
      return;
    }

    await _characterService.setActiveCharacterId(id);

    if (mounted) {
      widget.onSaveSuccess(character);
    }
  }

  @override
  Widget build(BuildContext context) {
    const cardBg = Color(0xFF1E1E1E);
    const yellowAccent = Color(0xFFFFE500);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar Preview Header
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: cardBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: yellowAccent, width: 2),
                      ),
                      child: ClipOval(
                        child: _buildAvatarImage(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: widget.onEditAvatar,
                      icon: const Icon(Icons.edit, size: 16, color: yellowAccent),
                      label: const Text(
                        'Edit avatar',
                        style: TextStyle(color: yellowAccent, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 1. Name Field (Max 80 with counter)
              _buildFieldLabel('Name', isRequired: true),
              const SizedBox(height: 6),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: widget.nameController,
                builder: (context, value, child) {
                  return Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextFormField(
                      controller: widget.nameController,
                      maxLength: 80,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Character name',
                        hintStyle: TextStyle(color: Colors.grey.shade600),
                        border: InputBorder.none,
                        counterStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Enter character name' : null,
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 2. Gender
              _buildFieldLabel('Gender', isRequired: true),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: _buildGenderChip('Male', cardBg, yellowAccent)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildGenderChip('Female', cardBg, yellowAccent)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildGenderChip('Non-binary', cardBg, yellowAccent)),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Age
              _buildFieldLabel('Age (18+)', isRequired: true),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: TextFormField(
                  controller: widget.ageController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'e.g. 25',
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    border: InputBorder.none,
                  ),
                  validator: (val) {
                    final n = int.tryParse(val ?? '') ?? 0;
                    if (n < 18) return 'Age must be 18 or older';
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 4. Intro (Background)
              _buildFieldLabel('Intro', isRequired: true),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextFormField(
                  controller: widget.introController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Who the character is and their backstory...',
                    hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    border: InputBorder.none,
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter character intro' : null,
                ),
              ),
              const SizedBox(height: 16),

              // 5. Personality
              _buildFieldLabel('Personality', isRequired: true),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextFormField(
                  controller: widget.personalityController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Traits, tone, quirks...',
                    hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    border: InputBorder.none,
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter personality traits' : null,
                ),
              ),
              const SizedBox(height: 16),

              // 6. Welcome message (First impression)
              _buildFieldLabel('Welcome Message', isRequired: true),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextFormField(
                  controller: widget.welcomeMessageController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'The first message they send in chat...',
                    hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    border: InputBorder.none,
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter welcome message' : null,
                ),
              ),
              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: yellowAccent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                    elevation: 0,
                  ),
                  onPressed: _isSaving ? null : _saveCharacter,
                  child: _isSaving
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                      : const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool isRequired = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        if (isRequired) const Text(' *', style: TextStyle(color: Colors.redAccent, fontSize: 15)),
      ],
    );
  }

  Widget _buildGenderChip(String gender, Color cardBg, Color yellowAccent) {
    final isSelected = _selectedGender == gender;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGender = gender;
        });
      },
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? yellowAccent.withValues(alpha: 0.15) : cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? yellowAccent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(
          gender,
          style: TextStyle(
            color: isSelected ? yellowAccent : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarImage() {
    if (widget.avatarBase64 != null && widget.avatarBase64!.isNotEmpty) {
      return Image.memory(base64Decode(widget.avatarBase64!), fit: BoxFit.cover);
    }
    if (widget.avatarFilePath != null && widget.avatarFilePath!.isNotEmpty) {
      return Image.file(File(widget.avatarFilePath!), fit: BoxFit.cover);
    }
    if (widget.characterToEdit?.avatarPath != null && widget.characterToEdit!.avatarPath!.isNotEmpty) {
      final file = File(widget.characterToEdit!.avatarPath!);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }
    return Icon(Icons.person, color: Colors.grey.shade500, size: 50);
  }
}
