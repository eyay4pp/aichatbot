import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/ai_character.dart';
import '../services/character_service.dart';
import '../providers/app_state.dart';
import 'character_creation_screen.dart';
import 'main_navigation_screen.dart';

class CharacterManagerScreen extends StatefulWidget {
  final AppState appState;
  const CharacterManagerScreen({super.key, required this.appState});

  @override
  State<CharacterManagerScreen> createState() => _CharacterManagerScreenState();
}

class _CharacterManagerScreenState extends State<CharacterManagerScreen> {
  final CharacterService _characterService = CharacterService();

  void _createNewCharacter() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CharacterCreationScreen(),
      ),
    );
    if (!mounted) return;
    if (result != null && result is AiCharacter) {
      await widget.appState.reloadCharacters();
      await widget.appState.setActiveCharacter(result);
      if (!mounted) return;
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
      await widget.appState.reloadCharacters();
      if (widget.appState.activeCharacter?.id == result.id) {
        await widget.appState.setActiveCharacter(result);
      }
    }
  }

  void _deleteCharacter(AiCharacter character) async {
    if (widget.appState.characters.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must keep at least one AI character.')),
      );
      return;
    }

    await _characterService.deleteCharacter(character.id);
    await widget.appState.reloadCharacters();
    final newActive = widget.appState.characters.first;
    await widget.appState.setActiveCharacter(newActive);
  }

  void _selectCharacter(AiCharacter character) async {
    await widget.appState.setActiveCharacter(character);
    if (!mounted) return;
    MainNavigationScreen.of(context)?.switchToTab(0);
  }

  Widget _buildAvatar(AiCharacter char, bool isActive, ThemeData theme) {
    if (char.avatarPath != null && char.avatarPath!.isNotEmpty) {
      final file = File(char.avatarPath!);
      if (file.existsSync()) {
        return CircleAvatar(
          backgroundImage: FileImage(file),
        );
      }
    }
    return CircleAvatar(
      backgroundColor: isActive ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
      foregroundColor: isActive ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
      child: Text(char.name.isNotEmpty ? char.name[0].toUpperCase() : 'AI'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final characters = widget.appState.characters;
    final activeChar = widget.appState.activeCharacter;
    final theme = Theme.of(context);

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
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: characters.length,
        itemBuilder: (context, index) {
          final char = characters[index];
          final isActive = char.id == activeChar?.id;

          return Card(
            elevation: isActive ? 4 : 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isActive ? theme.colorScheme.primary : Colors.transparent,
                width: 2,
              ),
            ),
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: _buildAvatar(char, isActive, theme),
              title: Row(
                children: [
                  Text(char.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('(${char.age})', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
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
                  if (characters.length > 1)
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
