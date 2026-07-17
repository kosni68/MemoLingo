import '../entities/app_settings.dart';
import '../entities/translation_result.dart';

class ConnectionDiagnostic {
  const ConnectionDiagnostic({
    required this.serverReachable,
    required this.apiCompatible,
    required this.models,
    required this.inferenceSucceeded,
    required this.message,
  });

  final bool serverReachable;
  final bool apiCompatible;
  final List<String> models;
  final bool inferenceSucceeded;
  final String message;

  bool get isSuccess =>
      serverReachable &&
      apiCompatible &&
      models.isNotEmpty &&
      inferenceSucceeded;
}

abstract interface class TranslationEngine {
  Future<TranslationResult> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
    required AppSettings settings,
  });

  Future<ConnectionDiagnostic> testConnection(AppSettings settings);
}
