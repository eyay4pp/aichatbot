import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/chat_message.dart';
import '../models/ai_character.dart';
import '../providers/app_state.dart';
import '../services/llama_api_service.dart';
import '../services/stable_diffusion_api_service.dart';
import 'character_manager_screen.dart';

class ChatScreen extends StatefulWidget {
  final AppState appState;
  const ChatScreen({super.key, required this.appState});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final LlamaApiService _apiService = LlamaApiService();
  final StableDiffusionApiService _sdApiService = StableDiffusionApiService();

  bool _isGenerating = false;
  bool _isVisualizing = false;
  String? _activeGenerationId;

  bool _isAtBottom = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (_scrollController.hasClients) {
      const threshold = 50.0;
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.offset;
      setState(() {
        _isAtBottom = (maxScroll - currentScroll) <= threshold;
      });
    }
  }

  void _scrollToBottom({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && (force || _isAtBottom)) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openCharacterManager() async {
    final character = widget.appState.activeCharacter;
    if (character == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CharacterManagerScreen(
          appState: widget.appState,
        ),
      ),
    );
  }

  void _clearChat() async {
    if (_isGenerating || _isVisualizing || widget.appState.activeCharacter == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Conversation?'),
        content: Text('Are you sure you want to clear chat history with ${widget.appState.activeCharacter!.name}?'),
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
      await widget.appState.clearHistory();
    }
  }

  void _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isGenerating || _isVisualizing) return;

    _textController.clear();
    final character = widget.appState.activeCharacter;
    if (character == null) return;

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );

    widget.appState.messages.add(userMsg);
    await widget.appState.saveHistory();
    setState(() {});

    _executeGeneration(character);
  }

  void _executeGeneration(AiCharacter character) async {
    final generationId = DateTime.now().millisecondsSinceEpoch.toString();
    final characterId = character.id;

    setState(() {
      _isGenerating = true;
      _activeGenerationId = generationId;
    });

    final assistantMsgId = '${generationId}_reply';
    final assistantMsg = ChatMessage(
      id: assistantMsgId,
      role: 'assistant',
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    widget.appState.messages.add(assistantMsg);
    setState(() {});
    _scrollToBottom(force: true);

    try {
      final stream = _apiService.streamChatCompletion(
        widget.appState.messages.sublist(0, widget.appState.messages.length - 1),
        widget.appState.settings,
        character,
      );

      String accumulatedContent = '';

      await for (final chunk in stream) {
        if (!mounted) break;
        if (_activeGenerationId != generationId || widget.appState.activeCharacter?.id != characterId) {
          break;
        }
        accumulatedContent += chunk;
        setState(() {
          assistantMsg.content = accumulatedContent;
        });
        _scrollToBottom();
      }

      if (!mounted) return;
      if (_activeGenerationId == generationId && widget.appState.activeCharacter?.id == characterId) {
        setState(() {
          assistantMsg.isStreaming = false;
          _isGenerating = false;
          _activeGenerationId = null;
        });
        await widget.appState.saveHistory();
      }
    } catch (e) {
      if (!mounted) return;
      if (_activeGenerationId == generationId && widget.appState.activeCharacter?.id == characterId) {
        setState(() {
          assistantMsg.isStreaming = false;
          assistantMsg.error = e.toString();
          assistantMsg.content = 'Error generating response: ${e.toString()}';
          _isGenerating = false;
          _activeGenerationId = null;
        });
      }
    }
  }

  void _stopGeneration() {
    _apiService.cancelSession();
    setState(() {
      _isGenerating = false;
      _activeGenerationId = null;
      for (var msg in widget.appState.messages) {
        if (msg.isStreaming) {
          msg.isStreaming = false;
          if (msg.content.isEmpty) {
            msg.content = '[Generation stopped by user]';
          }
        }
      }
    });
    widget.appState.saveHistory();
  }

  void _regenerateLast() {
    if (_isGenerating || _isVisualizing || widget.appState.messages.isEmpty) return;
    if (widget.appState.messages.last.role == 'assistant') {
      widget.appState.messages.removeLast();
      setState(() {});
    }
    final character = widget.appState.activeCharacter;
    if (character != null) {
      _executeGeneration(character);
    }
  }

  Future<void> _visualizeScenario() async {
    final character = widget.appState.activeCharacter;
    if (widget.appState.messages.isEmpty || _isGenerating || _isVisualizing || character == null) return;

    setState(() {
      _isVisualizing = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 24),
              Expanded(child: Text('Step 1/2: Extracting visual tags & character appearance...')),
            ],
          ),
        ),
      ),
    );

    try {
      final tags = await _apiService.extractVisualTags(widget.appState.messages, widget.appState.settings, character);
      final combinedTags = '${character.appearance}, $tags';

      if (!mounted) return;
      Navigator.of(context).pop();

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 24),
                Expanded(child: Text('Step 2/2: Rendering character portrait with Stable Diffusion...')),
              ],
            ),
          ),
        ),
      );

      final base64Png = await _sdApiService.generateImage(sceneTags: combinedTags, settings: widget.appState.settings);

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
              title: Text('${widget.appState.activeCharacter?.name ?? "Character"} Portrait'),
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
                  Text('${widget.appState.settings.qualityPrefix}, $tags', style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _apiService.cancelSession();
    super.dispose();
  }

  Widget _buildAppBarAvatar(AiCharacter? character, ThemeData theme) {
    if (character != null && character.avatarPath != null && character.avatarPath!.isNotEmpty) {
      final file = File(character.avatarPath!);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: 14,
          backgroundImage: FileImage(file),
        );
      }
    }
    final charName = character?.name ?? 'Companion';
    return CircleAvatar(
      radius: 14,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Text(
        charName.isNotEmpty ? charName[0] : 'A',
        style: TextStyle(fontSize: 12, color: theme.colorScheme.onPrimaryContainer),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final character = widget.appState.activeCharacter;
    final charName = character?.name ?? 'AI Companion';
    final messages = widget.appState.messages;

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
                _buildAppBarAvatar(character, theme),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(charName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Text(
                      'Connected',
                      style: TextStyle(fontSize: 10, color: Colors.green),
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
            onPressed: messages.isEmpty || _isVisualizing ? null : _visualizeScenario,
            tooltip: 'Visualize Character Portrait / Scene',
          ),
          if (messages.isNotEmpty && messages.last.role == 'assistant' && !_isGenerating)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _regenerateLast,
              tooltip: 'Regenerate Last Reply',
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: messages.isEmpty || _isGenerating ? null : _clearChat,
            tooltip: 'Clear Conversation',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: character == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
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
    final senderName = isUser ? 'You' : (widget.appState.activeCharacter?.name ?? 'Companion');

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
                  if (message.content.isEmpty && message.isStreaming)
                    Text('Thinking...', style: TextStyle(color: textColor, fontSize: 15, fontStyle: FontStyle.italic))
                  else
                    RoleplayMessageView(text: message.content, textColor: textColor),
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
    final charName = widget.appState.activeCharacter?.name ?? 'Companion';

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
              onPressed: widget.appState.messages.isEmpty || _isVisualizing || _isGenerating ? null : _visualizeScenario,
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

class RoleplayMessageView extends StatelessWidget {
  final String text;
  final Color textColor;

  const RoleplayMessageView({super.key, required this.text, required this.textColor});

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*(.*?)\*');
    int lastMatchEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: TextStyle(color: textColor, fontSize: 15),
        ));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: TextStyle(
          color: textColor.withValues(alpha: 0.9),
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ));
      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: TextStyle(color: textColor, fontSize: 15),
      ));
    }

    return Text.rich(TextSpan(children: spans));
  }
}
