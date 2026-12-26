import 'package:material_ui/material_ui.dart';
import '../models/chat_settings.dart';
import '../services/settings_service.dart';
import '../services/llama_api_service.dart';
import '../services/stable_diffusion_api_service.dart';

class SettingsScreen extends StatefulWidget {
  final ChatSettings initialSettings;
  final Function(ChatSettings) onSettingsSaved;

  const SettingsScreen({
    super.key,
    required this.initialSettings,
    required this.onSettingsSaved,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _hostController;
  late TextEditingController _portController;
  late TextEditingController _sdHostController;
  late TextEditingController _sdPortController;
  late TextEditingController _modelController;
  late TextEditingController _systemPromptController;
  late TextEditingController _qualityPrefixController;
  late TextEditingController _negativePromptController;
  late TextEditingController _maxTokensController;

  late double _temperature;
  late double _topP;
  late double _minP;
  late double _repeatPenalty;

  bool _isTestingLlama = false;
  bool _isAutoDiscovering = false;
  String? _llamaTestResult;
  bool? _llamaSuccess;

  bool _isTestingSd = false;
  String? _sdTestResult;
  bool? _sdSuccess;

  final SettingsService _settingsService = SettingsService();
  final LlamaApiService _llamaApiService = LlamaApiService();
  final StableDiffusionApiService _sdApiService = StableDiffusionApiService();

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: widget.initialSettings.host);
    _portController = TextEditingController(text: widget.initialSettings.port.toString());
    _sdHostController = TextEditingController(text: widget.initialSettings.sdHost);
    _sdPortController = TextEditingController(text: widget.initialSettings.sdPort.toString());
    _modelController = TextEditingController(text: widget.initialSettings.model);
    _systemPromptController = TextEditingController(text: widget.initialSettings.systemPrompt);
    _qualityPrefixController = TextEditingController(text: widget.initialSettings.qualityPrefix);
    _negativePromptController = TextEditingController(text: widget.initialSettings.negativePrompt);
    _maxTokensController = TextEditingController(text: widget.initialSettings.maxTokens.toString());

    _temperature = widget.initialSettings.temperature;
    _topP = widget.initialSettings.topP;
    _minP = widget.initialSettings.minP;
    _repeatPenalty = widget.initialSettings.repeatPenalty;
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _sdHostController.dispose();
    _sdPortController.dispose();
    _modelController.dispose();
    _systemPromptController.dispose();
    _qualityPrefixController.dispose();
    _negativePromptController.dispose();
    _maxTokensController.dispose();
    super.dispose();
  }

  Future<void> _autoDiscoverRealme() async {
    setState(() {
      _isAutoDiscovering = true;
      _llamaTestResult = 'Scanning local Wi-Fi for Realme phone...';
      _llamaSuccess = null;
    });

    final port = int.tryParse(_portController.text.trim()) ?? 8080;
    final discoveredIp = await _llamaApiService.autoDiscoverRealmeIp(port);

    if (!mounted) return;
    setState(() {
      _isAutoDiscovering = false;
      if (discoveredIp != null) {
        _hostController.text = discoveredIp;
        _sdHostController.text = discoveredIp; // Automatically update both Llama and SD hosts!
        _llamaSuccess = true;
        _llamaTestResult = 'Auto-discovered Realme AI at $discoveredIp (Applied to both Chat & SD)!';
      } else {
        _llamaSuccess = false;
        _llamaTestResult = 'Could not auto-discover Realme phone. Check Wi-Fi & ensure servers are running.';
      }
    });
  }

  Future<void> _testLlamaConnection() async {
    setState(() {
      _isTestingLlama = true;
      _llamaTestResult = null;
      _llamaSuccess = null;
    });

    final settings = _buildCurrentSettings();
    final success = await _llamaApiService.checkConnection(settings);

    if (!mounted) return;
    setState(() {
      _isTestingLlama = false;
      _llamaSuccess = success;
      _llamaTestResult = success
          ? 'Connected successfully to llama-server!'
          : 'Failed to connect to llama-server. Check IP and port.';
    });
  }

  Future<void> _testSdConnection() async {
    setState(() {
      _isTestingSd = true;
      _sdTestResult = null;
      _sdSuccess = null;
    });

    final settings = _buildCurrentSettings();
    final success = await _sdApiService.checkConnection(settings);

    if (!mounted) return;
    setState(() {
      _isTestingSd = false;
      _sdSuccess = success;
      _sdTestResult = success
          ? 'Connected successfully to Automatic1111 / SD-Forge!'
          : 'Failed to connect to SD WebUI. Ensure API is enabled (--api) and port 7860 is open.';
    });
  }

  ChatSettings _buildCurrentSettings() {
    return ChatSettings(
      host: _hostController.text.trim().isEmpty ? '192.168.1.45' : _hostController.text.trim(),
      port: int.tryParse(_portController.text.trim()) ?? 8080,
      sdHost: _sdHostController.text.trim().isEmpty ? '192.168.1.45' : _sdHostController.text.trim(),
      sdPort: int.tryParse(_sdPortController.text.trim()) ?? 7860,
      model: _modelController.text.trim().isEmpty ? 'local-gguf' : _modelController.text.trim(),
      systemPrompt: _systemPromptController.text,
      qualityPrefix: _qualityPrefixController.text,
      negativePrompt: _negativePromptController.text,
      temperature: _temperature,
      topP: _topP,
      minP: _minP,
      repeatPenalty: _repeatPenalty,
      maxTokens: int.tryParse(_maxTokensController.text.trim()) ?? 512,
    );
  }

  void _save() async {
    final settings = _buildCurrentSettings();
    await _settingsService.saveSettings(settings);
    widget.onSettingsSaved(settings);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings (Nubia Neo 5 GT ➔ Realme AI)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _save,
            tooltip: 'Save Settings',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Auto-Discover Banner Card
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Testing on Nubia Neo 5 GT?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text('Tap below to automatically scan your Wi-Fi network and apply your Realme phone\'s IP to both Chat & Photo Generation!'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _isAutoDiscovering ? null : _autoDiscoverRealme,
                    icon: _isAutoDiscovering
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.radar),
                    label: Text(_isAutoDiscovering ? 'Scanning Wi-Fi...' : 'Auto-Discover Realme AI IP (Chat & SD)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 1. Llama.cpp Server Section
          Text(
            '1. Llama.cpp Text Chat Server (Realme)',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          const Text('No API keys required. Direct LAN connection.'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _hostController,
                  decoration: const InputDecoration(
                    labelText: 'Realme IP Address',
                    hintText: '192.168.1.X',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _portController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Port',
                    hintText: '8080',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _isTestingLlama ? null : _testLlamaConnection,
            icon: _isTestingLlama
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.wifi_find),
            label: Text(_isTestingLlama ? 'Testing Llama...' : 'Test Llama Connection'),
          ),
          if (_llamaTestResult != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (_llamaSuccess == true) ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: (_llamaSuccess == true) ? Colors.green : Colors.red),
              ),
              child: Text(
                _llamaTestResult!,
                style: TextStyle(
                  color: (_llamaSuccess == true) ? Colors.green.shade800 : Colors.red.shade800,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          const Divider(height: 40),

          // 2. Stable Diffusion Server Section
          Text(
            '2. Automatic1111 / SD-Forge (Photo Generation)',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          const Text('Endpoint: POST /sdapi/v1/txt2img (No API key required)'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _sdHostController,
                  decoration: const InputDecoration(
                    labelText: 'SD Host IP',
                    hintText: '192.168.1.X',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _sdPortController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Port',
                    hintText: '7860',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _isTestingSd ? null : _testSdConnection,
            icon: _isTestingSd
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.image_search),
            label: Text(_isTestingSd ? 'Testing SD WebUI...' : 'Test SD WebUI Connection'),
          ),
          if (_sdTestResult != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (_sdSuccess == true) ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: (_sdSuccess == true) ? Colors.green : Colors.red),
              ),
              child: Text(
                _sdTestResult!,
                style: TextStyle(
                  color: (_sdSuccess == true) ? Colors.green.shade800 : Colors.red.shade800,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _qualityPrefixController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Quality Prefix Prompt',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _negativePromptController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Negative Prompt',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),

          const Divider(height: 40),

          // 3. LLM Parameters
          Text(
            '3. LLM Parameters & System Prompt',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _modelController,
            decoration: const InputDecoration(
              labelText: 'Model Identifier',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _systemPromptController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Chat System Prompt',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _maxTokensController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Max Tokens (-np 1 safeguard)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          _buildSlider('Temperature: ${_temperature.toStringAsFixed(2)}', _temperature, 0.0, 2.0, 40, (v) => setState(() => _temperature = v)),
          _buildSlider('Top P: ${_topP.toStringAsFixed(2)}', _topP, 0.0, 1.0, 20, (v) => setState(() => _topP = v)),
          _buildSlider('Min P: ${_minP.toStringAsFixed(2)}', _minP, 0.0, 0.5, 50, (v) => setState(() => _minP = v)),
          _buildSlider('Repeat Penalty: ${_repeatPenalty.toStringAsFixed(2)}', _repeatPenalty, 1.0, 2.0, 20, (v) => setState(() => _repeatPenalty = v)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save & Apply All Settings', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSlider(String label, double val, double min, double max, int divs, ValueChanged<double> cb) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        Slider(value: val, min: min, max: max, divisions: divs, label: val.toStringAsFixed(2), onChanged: cb),
      ],
    );
  }
}
