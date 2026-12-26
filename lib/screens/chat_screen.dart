import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../models/chat_message.dart';
import '../models/chat_settings.dart';
import '../models/ai_character.dart';
import '../services/settings_service.dart';
import '../services/character_service.dart';
import '../services/chat_history_service.dart';
import '../services/llama_api_service.dart';
import '../services/stable_diffusion_api_service.dart';
import 'character_manager_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => ChatScreenState();

  static ChatScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<ChatScreenState>();
}

class ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatSettings _settings = ChatSettings.defaults();
  AiCharacter? _activeCharacter;

  final SettingsService _settingsService = SettingsService();
  final CharacterService _characterService = CharacterService();
  final ChatHistoryService _historyService = ChatHistoryService();
  final LlamaApiService _apiService = LlamaApiService();
  final StableDiffusionApiService _sdApiService = StableDiffusionApiService();

  bool _isGenerating = false;
  bool _isVisualizing = false;
  bool _isConnected = false;
  bool _isSdConnected = false;

  @override
  void initState() {
    super.initState();
    _loadDataAndPing();
  }

  Future<void> _loadDataAndPing() async {
    final loadedSettings = await _settingsService.loadSettings();
    final character = await _characterService.getActiveCharacter();

    if (!mounted) return;
    setState(() {
      _settings = loadedSettings;
      _activeCharacter = character;
    });

    if (character != null) {
      await _loadCharacterHistory(character.id);
    }

    _checkConnections();
  }

  Future<void> _loadCharacterHistory(String characterId) async {
    final history = await _historyService.loadHistory(characterId);
    if (!mounted) return;
    setState(() {
      _messages.clear();
      if (history.isNotEmpty) {
        _messages.addAll(history);
      } else if (_activeCharacter != null) {
        _messages.add(
          ChatMessage(
            id: 'initial_greeting',
            role: 'assistant',
            content: _activeCharacter!.firstImpression,
            timestamp: DateTime.now(),
          ),
        );
      }
    });
    _scrollToBottom();
  }

  Future<void> switchCharacter(AiCharacter newCharacter) async {
    setState(() {
      _activeCharacter = newCharacter;
    });
    await _loadCharacterHistory(newCharacter.id);
  }

  Future<void> _checkConnections() async {
    final connected = await _apiService.checkConnection(_settings);
    final sdConnected = await _sdApiService.checkConnection(_settings);
    if (mounted) {
      setState(() {
        _isConnected = connected;
        _isSdConnected = sdConnected;
      });
    }
  }

  void _openCharacterManager() async {
    if (_activeCharacter == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CharacterManagerScreen(
          activeCharacter: _activeCharacter!,
          onCharacterSwitched: (newChar) async {
            await switchCharacter(newChar);
          },
        ),
      ),
    );
  }

  void _clearChat() async {
    if (_isGenerating || _isVisualizing || _activeCharacter == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Conversation?'),
        content: Text('Are you sure you want to clear chat history with ${_activeCharacter!.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _historyService.clearHistory(_activeCharacter!.id);
      if (!mounted) return;
      setState(() {
        _messages.clear();
        _messages.add(
          ChatMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            role: 'assistant',
            content: _activeCharacter!.firstImpression,
            timestamp: DateTime.now(),
          ),
        );
      });
    }
  }

  void _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isGenerating || _isVisualizing || _activeCharacter == null) return;

    _textController.clear();

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );

    final assistantMsgId = (DateTime.now().millisecondsSinceEpoch + 1).toString();
    final assistantMsg = ChatMessage(
      id: assistantMsgId,
      role: 'assistant',
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(assistantMsg);
      _isGenerating = true;
    });

    _scrollToBottom();

    try {
      final effectiveSettings = ChatSettings(
        host: _settings.host,
        port: _settings.port,
        sdHost: _settings.sdHost,
        sdPort: _settings.sdPort,
        model: _settings.model,
        systemPrompt: _activeCharacter!.toSystemPrompt(),
        qualityPrefix: _settings.qualityPrefix,
        negativePrompt: _settings.negativePrompt,
        temperature: _settings.temperature,
        topP: _settings.topP,
        minP: _settings.minP,
        repeatPenalty: _settings.repeatPenalty,
        maxTokens: _settings.maxTokens,
      );

      final stream = _apiService.streamChatCompletion(
        _messages.sublist(0, _messages.length - 1),
        effectiveSettings,
      );

      String accumulatedContent = '';

      await for (final chunk in stream) {
        if (!mounted) break;
        accumulatedContent += chunk;
        setState(() {
          assistantMsg.content = accumulatedContent;
        });
        _scrollToBottom();
      }

      if (!mounted) return;
      setState(() {
        assistantMsg.isStreaming = false;
        _isGenerating = false;
      });

      await _historyService.saveHistory(_activeCharacter!.id, _messages);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        assistantMsg.isStreaming = false;
        assistantMsg.error = e.toString();
        if (assistantMsg.content.isEmpty) {
          assistantMsg.content = 'Error: Failed to generate response. ${e.toString()}';
        }
        _isGenerating = false;
      });
    }
  }

  void _stopGeneration() {
    _apiService.cancelStream();
    setState(() {
      _isGenerating = false;
      for (var msg in _messages) {
        if (msg.isStreaming) {
          msg.isStreaming = false;
          if (msg.content.isEmpty) {
            msg.content = '[Generation stopped by user]';
          }
        }
      }
    });
    if (_activeCharacter != null) {
      _historyService.saveHistory(_activeCharacter!.id, _messages);
    }
  }

  Future<void> _visualizeScenario() async {
    if (_messages.isEmpty || _isGenerating || _isVisualizing || _activeCharacter == null) return;

    setState(() {
      _isVisualizing = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 24),
            Expanded(child: Text('Step 1/2: Extracting visual tags & character appearance...')),
          ],
        ),
      ),
    );

    try {
      final effectiveSettings = ChatSettings(
        host: _settings.host,
        port: _settings.port,
        sdHost: _settings.sdHost,
        sdPort: _settings.sdPort,
        model: _settings.model,
        systemPrompt: _activeCharacter!.toSystemPrompt(),
        qualityPrefix: _settings.qualityPrefix,
        negativePrompt: _settings.negativePrompt,
        temperature: _settings.temperature,
        topP: _settings.topP,
        minP: _settings.minP,
        repeatPenalty: _settings.repeatPenalty,
        maxTokens: _settings.maxTokens,
      );

      final tags = await _apiService.extractVisualTags(_messages, effectiveSettings);
      final combinedTags = '${_activeCharacter!.appearance}, $tags';

      if (!mounted) return;
      Navigator.of(context).pop();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 24),
              Expanded(child: Text('Step 2/2: Rendering character portrait with Stable Diffusion...')),
            ],
          ),
        ),
      );

      final base64Png = await _sdApiService.generateImage(sceneTags: combinedTags, settings: _settings);

      if (!mounted) return;
      Navigator.of(context).pop();

      setState(() {
        _isVisualizing = false;
      });

      _showImageViewer(base64Png, combinedTags);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      setState(() {
        _isVisualizing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Visualization failed: ${e.toString()}'), backgroundColor: Colors.red),
      );
    }
  }

  void _showImageViewer(String base64Png, String tags) {
    final imageBytes = base64Decode(base64Png);
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBar(
              title: Text('${_activeCharacter?.name ?? "Character"} Portrait'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(imageBytes, fit: BoxFit.contain),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SD Prompt Used:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${_settings.qualityPrefix}, $tags', style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _apiService.cancelStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final charName = _activeCharacter?.name ?? 'AI Companion';

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _openCharacterManager,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(charName.isNotEmpty ? charName[0] : 'A', style: TextStyle(fontSize: 12, color: theme.colorScheme.onPrimaryContainer)),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(charName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(
                      _isConnected
                          ? (_isSdConnected ? 'LLM & SD Connected' : 'LLM Connected (SD: ${_settings.sdHost})')
                          : 'Offline',
                      style: TextStyle(
                        fontSize: 10,
                        color: _isConnected ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.arrow_drop_down, size: 20),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.image),
            onPressed: _messages.isEmpty || _isVisualizing ? null : _visualizeScenario,
            tooltip: 'Visualize Character Portrait / Scene',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _messages.isEmpty || _isGenerating ? null : _clearChat,
            tooltip: 'Clear Conversation',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _activeCharacter == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return _buildMessageBubble(message, theme);
                    },
                  ),
          ),
          if (_isGenerating || _isVisualizing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(_isVisualizing ? 'Rendering character portrait with SD...' : 'Embodying $charName (streaming)...'),
                  const Spacer(),
                  if (_isGenerating)
                    TextButton.icon(
                      onPressed: _stopGeneration,
                      icon: const Icon(Icons.stop, color: Colors.red),
                      label: const Text('Stop', style: TextStyle(color: Colors.red)),
                    ),
                ],
              ),
            ),
          _buildInputBar(theme),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, ThemeData theme) {
    final isUser = message.role == 'user';
    final alignment = isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = isUser
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final textColor = isUser
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurfaceVariant;
    final senderName = isUser ? 'You' : (_activeCharacter?.name ?? 'Companion');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                senderName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.outline,
                ),
              ),
              if (!isUser && !message.isStreaming && message.content.isNotEmpty) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: _isVisualizing ? null : _visualizeScenario,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.camera_alt, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 2),
                        Text(
                          'Visualize',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.85,
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
                  bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUser)
                    Text(
                      message.content,
                      style: TextStyle(color: textColor, fontSize: 15),
                    )
                  else
                    MarkdownBody(
                      data: message.content.isEmpty && message.isStreaming
                          ? 'Thinking...'
                          : message.content,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet(
                        p: TextStyle(color: textColor, fontSize: 15),
                      ),
                    ),
                  if (message.isStreaming) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Generating...',
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(ThemeData theme) {
    final charName = _activeCharacter?.name ?? 'Companion';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              onPressed: _messages.isEmpty || _isVisualizing || _isGenerating ? null : _visualizeScenario,
              icon: Icon(Icons.image, color: theme.colorScheme.primary),
              tooltip: 'Visualize Portrait / Scene',
            ),
            const SizedBox(width: 4),
            Expanded(
              child: TextField(
                controller: _textController,
                maxLines: 4,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Message $charName...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _isGenerating || _isVisualizing ? null : _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            _isGenerating
                ? FloatingActionButton.small(
                    heroTag: 'stop_gen',
                    backgroundColor: Colors.red,
                    onPressed: _stopGeneration,
                    child: const Icon(Icons.stop, color: Colors.white),
                  )
                : FloatingActionButton.small(
                    heroTag: 'send_msg',
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    onPressed: _sendMessage,
                    child: const Icon(Icons.send),
                  ),
          ],
        ),
      ),
    );
  }
}
