import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/ai_character.dart';
import '../../models/chat_settings.dart';
import '../../services/stable_diffusion_api_service.dart';
import 'image_style_data.dart';

class Step2WaitImage extends StatefulWidget {
  final ChatSettings settings;
  final String gender;
  final String description;
  final XFile? referenceImage;
  final Set<String> selectedStyleIds;
  final VoidCallback onCancel;
  final Function(String selectedImageBase64, String appearanceTags) onContinue;

  const Step2WaitImage({
    super.key,
    required this.settings,
    required this.gender,
    required this.description,
    required this.referenceImage,
    required this.selectedStyleIds,
    required this.onCancel,
    required this.onContinue,
  });

  @override
  State<Step2WaitImage> createState() => _Step2WaitImageState();
}

enum _GenerationState { generating, error, results }

class _Step2WaitImageState extends State<Step2WaitImage> {
  final StableDiffusionApiService _sdApiService = StableDiffusionApiService();

  _GenerationState _state = _GenerationState.generating;
  int _currentIndex = 0;
  int _totalCount = 1;
  double _currentProgress = 0.0;
  String? _livePreviewBase64;
  String? _errorMessage;

  final List<String> _generatedImages = [];
  int? _selectedIndex;

  Timer? _progressTimer;
  bool _isCancelled = false;

  String _finalAppearanceTags = '';

  @override
  void initState() {
    super.initState();
    _startGenerationProcess();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  void _startProgressPolling() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) async {
      if (!mounted || _isCancelled || _state != _GenerationState.generating) return;
      final info = await _sdApiService.getProgress(widget.settings);
      if (!mounted || _isCancelled || _state != _GenerationState.generating) return;
      setState(() {
        _currentProgress = info.progress;
        if (info.currentImageBase64 != null) {
          _livePreviewBase64 = info.currentImageBase64;
        }
      });
    });
  }

  void _stopProgressPolling() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  Future<void> _startGenerationProcess() async {
    setState(() {
      _state = _GenerationState.generating;
      _errorMessage = null;
      _generatedImages.clear();
      _selectedIndex = null;
      _currentIndex = 0;
      _isCancelled = false;
    });

    // 1. Safety Validation (Warning only, does not block generation)
    if (widget.description.isNotEmpty) {
      final warning = AiCharacter.getSafetyWarning(widget.description);
      if (warning != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(warning), backgroundColor: Colors.orange),
            );
          }
        });
      }
    }

    // 2. Reference image base64 & Interrogate
    String? refImageBase64;
    String userDescription = widget.description.trim();

    if (widget.referenceImage != null) {
      try {
        final bytes = await File(widget.referenceImage!.path).readAsBytes();
        refImageBase64 = base64Encode(bytes);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _state = _GenerationState.error;
          _errorMessage = 'Failed to read reference image: $e';
        });
        return;
      }

      // Interrogate reference image tags to combine with user description
      _startProgressPolling();
      try {
        final interrogated = await _sdApiService.interrogateImage(
          imageBase64: refImageBase64,
          settings: widget.settings,
        );
        _stopProgressPolling();
        if (_isCancelled) return;

        if (interrogated.isNotEmpty) {
          final warning = AiCharacter.getSafetyWarning(interrogated);
          if (warning != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Interrogated: $warning'), backgroundColor: Colors.orange),
                );
              }
            });
          }
          if (userDescription.isNotEmpty) {
            userDescription = '$userDescription, $interrogated';
          } else {
            userDescription = interrogated;
          }
        }
      } catch (_) {
        _stopProgressPolling();
      }
    }

    _finalAppearanceTags = userDescription.isNotEmpty
        ? userDescription
        : '${widget.gender} character avatar portrait';

    // 3. Determine styles to generate
    final List<ImageStyle?> stylesToRun = [];
    if (widget.selectedStyleIds.isEmpty) {
      stylesToRun.add(null);
    } else {
      for (final id in widget.selectedStyleIds) {
        final found = availableImageStyles.firstWhere(
          (s) => s.id == id,
          orElse: () => ImageStyle(id: id, name: id, promptTags: id),
        );
        stylesToRun.add(found);
      }
    }

    _totalCount = stylesToRun.length;

    _startProgressPolling();

    for (int i = 0; i < stylesToRun.length; i++) {
      if (_isCancelled || !mounted) break;

      setState(() {
        _currentIndex = i + 1;
        _currentProgress = 0.0;
        _livePreviewBase64 = null;
      });

      final style = stylesToRun[i];
      try {
        final base64Image = await _sdApiService.generateImage(
          sceneTags: '$userDescription, ${widget.gender}',
          settings: widget.settings,
          stylePromptTags: style?.promptTags,
          referenceImageBase64: refImageBase64,
        );

        if (_isCancelled || !mounted) break;
        _generatedImages.add(base64Image);
      } catch (e) {
        _stopProgressPolling();
        if (!mounted || _isCancelled) return;
        setState(() {
          _state = _GenerationState.error;
          _errorMessage = 'Generation failed on image $_currentIndex of $_totalCount: ${e.toString()}';
        });
        return;
      }
    }

    _stopProgressPolling();

    if (_isCancelled || !mounted) return;

    if (_generatedImages.isNotEmpty) {
      setState(() {
        _state = _GenerationState.results;
        _selectedIndex = 0; // Default select first
      });
    }
  }

  void _handleCancel() {
    _isCancelled = true;
    _stopProgressPolling();
    _sdApiService.interrupt(widget.settings);
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    const cardBg = Color(0xFF1E1E1E);
    const yellowAccent = Color(0xFFFFE500);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _buildBody(cardBg, yellowAccent),
        ),
      ),
    );
  }

  Widget _buildBody(Color cardBg, Color yellowAccent) {
    switch (_state) {
      case _GenerationState.generating:
        return _buildGeneratingUI(cardBg, yellowAccent);
      case _GenerationState.error:
        return _buildErrorUI(cardBg, yellowAccent);
      case _GenerationState.results:
        return _buildResultsUI(cardBg, yellowAccent);
    }
  }

  Widget _buildGeneratingUI(Color cardBg, Color yellowAccent) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        // Preview Frame
        Container(
          width: 240,
          height: 320,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade800),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _livePreviewBase64 != null
                ? Image.memory(
                    base64Decode(_livePreviewBase64!),
                    fit: BoxFit.cover,
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: yellowAccent),
                      const SizedBox(height: 16),
                      Text(
                        'Preparing SD model...',
                        style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 32),

        // Progress Text
        Text(
          'Generating $_currentIndex of $_totalCount',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Progress Bar
        SizedBox(
          width: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _currentProgress > 0 ? _currentProgress : null,
              backgroundColor: cardBg,
              valueColor: AlwaysStoppedAnimation<Color>(yellowAccent),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${(_currentProgress * 100).toInt()}%',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
        ),

        const Spacer(),

        // Cancel Button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.grey.shade700),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: _handleCancel,
            child: const Text('Cancel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildErrorUI(Color cardBg, Color yellowAccent) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, color: Colors.redAccent, size: 64),
        const SizedBox(height: 16),
        const Text(
          'Generation Failed',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            _errorMessage ?? 'An unknown error occurred.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade300, fontSize: 14),
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey.shade700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: widget.onCancel,
                  child: const Text('Back'),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: yellowAccent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  onPressed: _startGenerationProcess,
                  child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResultsUI(Color cardBg, Color yellowAccent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Avatar Image',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap an image to choose your character avatar',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        ),
        const SizedBox(height: 16),

        // Grid
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.75,
            ),
            itemCount: _generatedImages.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedIndex == index;
              final imageBytes = base64Decode(_generatedImages[index]);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? yellowAccent : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.memory(
                      imageBytes,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Bottom Actions: Regenerate & Continue
        Row(
          children: [
            Expanded(
              flex: 1,
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey.shade700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                  onPressed: _startGenerationProcess,
                  icon: const Icon(Icons.refresh, size: 20),
                  label: const Text('Regenerate'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: yellowAccent,
                    disabledBackgroundColor: Colors.grey.shade800,
                    foregroundColor: Colors.black,
                    disabledForegroundColor: Colors.grey.shade600,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                    elevation: 0,
                  ),
                  onPressed: _selectedIndex != null
                      ? () => widget.onContinue(
                            _generatedImages[_selectedIndex!],
                            _finalAppearanceTags,
                          )
                      : null,
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
