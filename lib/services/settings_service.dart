import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_settings.dart';

class SettingsService {
  static const String _keyHost = 'setting_host';
  static const String _keyPort = 'setting_port';
  static const String _keySdHost = 'setting_sd_host';
  static const String _keySdPort = 'setting_sd_port';
  static const String _keyModel = 'setting_model';
  static const String _keySystemPrompt = 'setting_system_prompt';
  static const String _keyQualityPrefix = 'setting_quality_prefix';
  static const String _keyNegativePrompt = 'setting_negative_prompt';
  static const String _keyTemperature = 'setting_temperature';
  static const String _keyTopP = 'setting_top_p';
  static const String _keyMinP = 'setting_min_p';
  static const String _keyRepeatPenalty = 'setting_repeat_penalty';
  static const String _keyMaxTokens = 'setting_max_tokens';

  Future<ChatSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final defaults = ChatSettings.defaults();

    return ChatSettings(
      host: prefs.getString(_keyHost) ?? defaults.host,
      port: prefs.getInt(_keyPort) ?? defaults.port,
      sdHost: prefs.getString(_keySdHost) ?? defaults.sdHost,
      sdPort: prefs.getInt(_keySdPort) ?? defaults.sdPort,
      model: prefs.getString(_keyModel) ?? defaults.model,
      systemPrompt: prefs.getString(_keySystemPrompt) ?? defaults.systemPrompt,
      qualityPrefix: prefs.getString(_keyQualityPrefix) ?? defaults.qualityPrefix,
      negativePrompt: prefs.getString(_keyNegativePrompt) ?? defaults.negativePrompt,
      temperature: prefs.getDouble(_keyTemperature) ?? defaults.temperature,
      topP: prefs.getDouble(_keyTopP) ?? defaults.topP,
      minP: prefs.getDouble(_keyMinP) ?? defaults.minP,
      repeatPenalty: prefs.getDouble(_keyRepeatPenalty) ?? defaults.repeatPenalty,
      maxTokens: prefs.getInt(_keyMaxTokens) ?? defaults.maxTokens,
    );
  }

  Future<void> saveSettings(ChatSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyHost, settings.host);
    await prefs.setInt(_keyPort, settings.port);
    await prefs.setString(_keySdHost, settings.sdHost);
    await prefs.setInt(_keySdPort, settings.sdPort);
    await prefs.setString(_keyModel, settings.model);
    await prefs.setString(_keySystemPrompt, settings.systemPrompt);
    await prefs.setString(_keyQualityPrefix, settings.qualityPrefix);
    await prefs.setString(_keyNegativePrompt, settings.negativePrompt);
    await prefs.setDouble(_keyTemperature, settings.temperature);
    await prefs.setDouble(_keyTopP, settings.topP);
    await prefs.setDouble(_keyMinP, settings.minP);
    await prefs.setDouble(_keyRepeatPenalty, settings.repeatPenalty);
    await prefs.setInt(_keyMaxTokens, settings.maxTokens);
  }
}
