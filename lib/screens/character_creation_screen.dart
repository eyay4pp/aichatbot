import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../models/ai_character.dart';
import '../models/chat_settings.dart';
import '../services/settings_service.dart';
import 'character_creation/step1_describe_image.dart';
import 'character_creation/step2_wait_image.dart';
import 'character_creation/step3_character_details.dart';

class CharacterCreationScreen extends StatefulWidget {
  final AiCharacter? characterToEdit;

  const CharacterCreationScreen({super.key, this.characterToEdit});

  @override
  State<CharacterCreationScreen> createState() => _CharacterCreationScreenState();
}

class _CharacterCreationScreenState extends State<CharacterCreationScreen> {
  int _currentStep = 1;

  // Step 1 state
  XFile? _referenceImage;
  String? _selectedGender;
  final TextEditingController _imageDescriptionController = TextEditingController();
  final Set<String> _selectedStyleIds = {};

  // Step 2 & 3 state
  String? _selectedAvatarBase64;
  String? _uploadedAvatarFilePath;
  String _appearanceTags = '';

  // Step 3 state controllers
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _introController;
  late TextEditingController _personalityController;
  late TextEditingController _welcomeMessageController;

  ChatSettings _settings = ChatSettings.defaults();
  final SettingsService _settingsService = SettingsService();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadSettings();

    final c = widget.characterToEdit;
    if (c != null) {
      _currentStep = 3;
      _selectedGender = c.gender;
      _appearanceTags = c.appearance;
      _nameController = TextEditingController(text: c.name);
      _ageController = TextEditingController(text: c.age.toString());
      _introController = TextEditingController(text: c.background);
      _personalityController = TextEditingController(text: c.personality);
      _welcomeMessageController = TextEditingController(text: c.firstImpression);
    } else {
      _nameController = TextEditingController();
      _ageController = TextEditingController(text: '25');
      _introController = TextEditingController();
      _personalityController = TextEditingController();
      _welcomeMessageController = TextEditingController();
    }
  }

  Future<void> _loadSettings() async {
    final s = await _settingsService.loadSettings();
    if (mounted) {
      setState(() {
        _settings = s;
      });
    }
  }

  @override
  void dispose() {
    _imageDescriptionController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _introController.dispose();
    _personalityController.dispose();
    _welcomeMessageController.dispose();
    super.dispose();
  }

  bool _hasUnsavedChanges() {
    if (widget.characterToEdit != null) return true;
    return _selectedGender != null ||
        _imageDescriptionController.text.isNotEmpty ||
        _referenceImage != null ||
        _selectedStyleIds.isNotEmpty ||
        _nameController.text.isNotEmpty ||
        _introController.text.isNotEmpty;
  }

  Future<bool> _onWillPop() async {
    if (_currentStep == 2) {
      // Step 2 handles cancel via interrupt
      setState(() {
        _currentStep = 1;
      });
      return false;
    }

    if (_currentStep == 3 && widget.characterToEdit == null) {
      setState(() {
        _currentStep = 1;
      });
      return false;
    }

    if (!_hasUnsavedChanges()) return true;

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Discard Creation?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to exit? Unsaved character information will be lost.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    return shouldLeave ?? false;
  }

  void _pickReferenceImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() {
          _referenceImage = picked;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick reference image: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _uploadOwnImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() {
          _uploadedAvatarFilePath = picked.path;
          _selectedAvatarBase64 = null;
          _currentStep = 3;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload image: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _toggleStyle(String styleId) {
    setState(() {
      if (_selectedStyleIds.contains(styleId)) {
        _selectedStyleIds.remove(styleId);
      } else {
        if (_selectedStyleIds.length < 4) {
          _selectedStyleIds.add(styleId);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You can select up to 4 styles.')),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.characterToEdit != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final pop = await _onWillPop();
        if (pop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () async {
              final pop = await _onWillPop();
              if (pop && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Text(
            isEditing ? 'Edit Character' : 'Create Character',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        body: _buildCurrentStepView(),
      ),
    );
  }

  Widget _buildCurrentStepView() {
    switch (_currentStep) {
      case 1:
        return Step1DescribeImage(
          referenceImage: _referenceImage,
          selectedGender: _selectedGender,
          descriptionController: _imageDescriptionController,
          selectedStyleIds: _selectedStyleIds,
          onPickReferenceImage: _pickReferenceImage,
          onRemoveReferenceImage: () {
            setState(() {
              _referenceImage = null;
            });
          },
          onGenderSelected: (gender) {
            setState(() {
              _selectedGender = gender;
            });
          },
          onToggleStyle: _toggleStyle,
          onUploadOwnImage: _uploadOwnImage,
          onGenerate: () {
            setState(() {
              _currentStep = 2;
            });
          },
        );

      case 2:
        return Step2WaitImage(
          settings: _settings,
          gender: _selectedGender ?? 'Female',
          description: _imageDescriptionController.text,
          referenceImage: _referenceImage,
          selectedStyleIds: _selectedStyleIds,
          onCancel: () {
            setState(() {
              _currentStep = 1;
            });
          },
          onContinue: (imageBase64, appearance) {
            setState(() {
              _selectedAvatarBase64 = imageBase64;
              _uploadedAvatarFilePath = null;
              _appearanceTags = appearance;
              _currentStep = 3;
            });
          },
        );

      case 3:
        return Step3CharacterDetails(
          characterToEdit: widget.characterToEdit,
          avatarBase64: _selectedAvatarBase64,
          avatarFilePath: _uploadedAvatarFilePath,
          initialGender: _selectedGender ?? 'Female',
          appearanceTags: _appearanceTags,
          nameController: _nameController,
          ageController: _ageController,
          introController: _introController,
          personalityController: _personalityController,
          welcomeMessageController: _welcomeMessageController,
          onEditAvatar: () {
            setState(() {
              _currentStep = 1;
            });
          },
          onSaveSuccess: (savedChar) {
            Navigator.of(context).pop(savedChar);
          },
        );

      default:
        return Container();
    }
  }
}
