import 'package:material_ui/material_ui.dart';
import '../models/ai_character.dart';
import '../services/character_service.dart';
import 'character_creation_screen.dart';
import 'main_navigation_screen.dart';

class CharacterManagerScreen extends StatefulWidget {
  final AiCharacter activeCharacter;
  final Function(AiCharacter) onCharacterSwitched;

  const CharacterManagerScreen({
    super.key,
    required this.activeCharacter,
    required this.onCharacterSwitched,
  });

  @override
  State<CharacterManagerScreen> createState() => _CharacterManagerScreenState();
}

class _CharacterManagerScreenState extends State<CharacterManagerScreen> {
  final CharacterService _characterService = CharacterService();
  List<AiCharacter> _characters = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  Future<void> _loadCharacters() async {
    final chars = await _characterService.getCharacters();
    if (mounted) {
      setState(() {
        _characters = chars;
        _isLoading = false;
      });
    }
  }

  void _createNewCharacter() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CharacterCreationScreen(),
      ),
    );
    if (!mounted) return;
    if (result != null && result is AiCharacter) {
      await _loadCharacters();
      if (!mounted) return;
      widget.onCharacterSwitched(result);
      MainNavigationScreen.of(context)?.switchToTab(0);
    }
  }

  void _editCharacter(AiCharacter character) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CharacterCreationScreen(characterToEdit: character),
      ),
    );
    if (!mounted) return;
    if (result != null && result is AiCharacter) {
      await _loadCharacters();
      if (!mounted) return;
      widget.onCharacterSwitched(result);
    }
  }

  void _deleteCharacter(AiCharacter character) async {
    if (_characters.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must keep at least one AI character.')),
      );
      return;
    }

    await _characterService.deleteCharacter(character.id);
    if (!mounted) return;
    await _loadCharacters();
    if (!mounted) return;
    final newActive = await _characterService.getActiveCharacter();
    if (!mounted) return;
    if (newActive != null) {
      await _characterService.setActiveCharacterId(newActive.id);
      if (!mounted) return;
      widget.onCharacterSwitched(newActive);
    }
  }

  void _selectCharacter(AiCharacter character) async {
    await _characterService.setActiveCharacterId(character.id);
    if (!mounted) return;
    widget.onCharacterSwitched(character);
    if (!mounted) return;
    final mainNav = MainNavigationScreen.of(context);
    if (mainNav != null) {
      mainNav.switchToTab(0);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Character Companion Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createNewCharacter,
            tooltip: 'Create New Character',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _characters.length,
              itemBuilder: (context, index) {
                final char = _characters[index];
                final isActive = char.id == widget.activeCharacter.id;

                return Card(
                  elevation: isActive ? 4 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isActive ? Theme.of(context).colorScheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: isActive ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                      foregroundColor: isActive ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurfaceVariant,
                      child: Text(char.name.isNotEmpty ? char.name[0].toUpperCase() : 'AI'),
                    ),
                    title: Row(
                      children: [
                        Text(char.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (isActive) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Active',
                              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Personality: ${char.personality}', maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text('Background: ${char.background}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'select') {
                          _selectCharacter(char);
                        } else if (value == 'edit') {
                          _editCharacter(char);
                        } else if (value == 'delete') {
                          _deleteCharacter(char);
                        }
                      },
                      itemBuilder: (context) => [
                        if (!isActive)
                          const PopupMenuItem(value: 'select', child: Text('Chat with Character')),
                        const PopupMenuItem(value: 'edit', child: Text('Edit Persona')),
                        if (_characters.length > 1)
                          const PopupMenuItem(value: 'delete', child: Text('Delete Character', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                    onTap: () => _selectCharacter(char),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewCharacter,
        icon: const Icon(Icons.person_add),
        label: const Text('New AI Persona'),
      ),
    );
  }
}
