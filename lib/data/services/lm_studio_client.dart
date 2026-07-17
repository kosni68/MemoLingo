import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/translation_result.dart';
import '../../domain/services/translation_engine.dart';
import 'prompt_templates.dart';

class LmStudioClient implements TranslationEngine {
  LmStudioClient({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  String _url(AppSettings settings, String path) =>
      '${settings.baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/$path';

  Options _options(AppSettings settings) => Options(
    sendTimeout: Duration(seconds: settings.timeoutSeconds),
    receiveTimeout: Duration(seconds: settings.timeoutSeconds),
    headers: const {'Content-Type': 'application/json'},
  );

  Future<List<String>> _models(AppSettings settings) async {
    final response = await _dio.get<dynamic>(
      _url(settings, 'models'),
      options: _options(settings),
    );
    if (response.data is! Map) {
      throw const LmStudioException('Réponse /models incompatible.');
    }
    final data = (response.data as Map)['data'];
    if (data is! List) {
      throw const LmStudioException('Aucune liste de modèles reçue.');
    }
    return data
        .whereType<Map>()
        .map((model) => model['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
  }

  Future<String> _chat({
    required AppSettings settings,
    required String model,
    required List<Map<String, String>> messages,
  }) async {
    final response = await _dio.post<dynamic>(
      _url(settings, 'chat/completions'),
      data: {
        'model': model,
        'temperature': settings.temperature,
        'max_tokens': settings.maxTokens,
        'stream': false,
        'response_format': {'type': 'json_object'},
        'messages': messages,
      },
      options: _options(settings),
    );
    final data = response.data;
    if (data is! Map ||
        data['choices'] is! List ||
        (data['choices'] as List).isEmpty) {
      throw const LmStudioException(
        'Réponse de génération vide ou incompatible.',
      );
    }
    final first = (data['choices'] as List).first;
    if (first is! Map || first['message'] is! Map) {
      throw const LmStudioException('Réponse de génération mal formée.');
    }
    final content = (first['message'] as Map)['content'];
    if (content is Map) return jsonEncode(content);
    final text = content?.toString().trim() ?? '';
    if (text.isEmpty) {
      throw const LmStudioException('Le modèle a renvoyé une réponse vide.');
    }
    return text;
  }

  static Map<String, dynamic> parseJsonObject(String raw) {
    var candidate = raw.trim();
    if (candidate.startsWith('```')) {
      candidate = candidate.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
      candidate = candidate.replaceFirst(RegExp(r'\s*```$'), '');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(candidate);
    } on FormatException {
      final start = candidate.indexOf('{');
      final end = candidate.lastIndexOf('}');
      if (start < 0 || end <= start) rethrow;
      decoded = jsonDecode(candidate.substring(start, end + 1));
    }
    if (decoded is! Map) {
      throw const FormatException('Un objet JSON était attendu.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  @override
  Future<TranslationResult> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
    required AppSettings settings,
  }) async {
    final input = text.trim();
    if (input.isEmpty) {
      throw const ValidationException('Saisissez un texte à traduire.');
    }
    if (input.length > settings.maxInputLength) {
      throw ValidationException(
        'Le texte dépasse la limite de ${settings.maxInputLength} caractères.',
      );
    }
    if (sourceLanguage == targetLanguage) {
      throw const ValidationException(
        'Les langues source et cible doivent être différentes.',
      );
    }

    try {
      final availableModels = settings.model.trim().isEmpty
          ? await _models(settings)
          : <String>[];
      final model = settings.model.trim().isNotEmpty
          ? settings.model.trim()
          : availableModels.firstOrNull;
      if (model == null) {
        throw const LmStudioException(
          'Aucun modèle n’est chargé dans LM Studio. Chargez-en un puis réessayez.',
        );
      }
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': PromptTemplates.translationSystem},
        {
          'role': 'user',
          'content': PromptTemplates.translationUser(
            text: input,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
          ),
        },
      ];
      final firstResponse = await _chat(
        settings: settings,
        model: model,
        messages: messages,
      );
      try {
        return TranslationResult.fromModelJson(
          parseJsonObject(firstResponse),
          expectedOriginal: input,
        );
      } on FormatException {
        final repaired = await _chat(
          settings: settings,
          model: model,
          messages: [
            ...messages,
            {'role': 'assistant', 'content': firstResponse},
            {
              'role': 'user',
              'content':
                  'Corrige uniquement le format de ta réponse. Retourne un objet JSON strict respectant exactement le schéma demandé.',
            },
          ],
        );
        try {
          return TranslationResult.fromModelJson(
            parseJsonObject(repaired),
            expectedOriginal: input,
          );
        } on FormatException catch (error) {
          throw LmStudioException(
            'Le modèle a renvoyé deux réponses JSON invalides. Essayez un autre modèle ou réduisez le texte.',
            cause: error,
          );
        }
      }
    } on AppException {
      rethrow;
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw LmStudioException(
          'LM Studio ne répond pas dans le délai configuré.',
          cause: error,
        );
      }
      throw LmStudioException(
        'Impossible de joindre LM Studio à ${settings.baseUrl}. Vérifiez que le serveur local est démarré.',
        cause: error,
      );
    } on StateError catch (error) {
      throw LmStudioException(
        'Aucun modèle n’est chargé dans LM Studio.',
        cause: error,
      );
    }
  }

  @override
  Future<ConnectionDiagnostic> testConnection(AppSettings settings) async {
    var reachable = false;
    var compatible = false;
    var models = <String>[];
    try {
      models = await _models(settings);
      reachable = true;
      compatible = true;
      if (models.isEmpty && settings.model.trim().isEmpty) {
        return const ConnectionDiagnostic(
          serverReachable: true,
          apiCompatible: true,
          models: [],
          inferenceSucceeded: false,
          message: 'Serveur accessible, mais aucun modèle n’est chargé.',
        );
      }
      final model = settings.model.trim().isNotEmpty
          ? settings.model.trim()
          : models.first;
      await _chat(
        settings: settings.copyWith(maxTokens: 20, temperature: 0),
        model: model,
        messages: const [
          {
            'role': 'system',
            'content': 'Réponds uniquement avec {"status":"ok"}.',
          },
          {'role': 'user', 'content': 'Test de connexion.'},
        ],
      );
      return ConnectionDiagnostic(
        serverReachable: true,
        apiCompatible: true,
        models: models,
        inferenceSucceeded: true,
        message: 'Connexion réussie. Le modèle « $model » répond correctement.',
      );
    } on DioException catch (error) {
      return ConnectionDiagnostic(
        serverReachable: reachable,
        apiCompatible: compatible,
        models: models,
        inferenceSucceeded: false,
        message: error.type == DioExceptionType.connectionTimeout
            ? 'Délai dépassé. Vérifiez l’adresse, le port et le serveur LM Studio.'
            : 'Serveur inaccessible. Démarrez le serveur local LM Studio et vérifiez l’adresse.',
      );
    } on AppException catch (error) {
      return ConnectionDiagnostic(
        serverReachable: reachable,
        apiCompatible: compatible,
        models: models,
        inferenceSucceeded: false,
        message: error.message,
      );
    } catch (_) {
      return ConnectionDiagnostic(
        serverReachable: reachable,
        apiCompatible: compatible,
        models: models,
        inferenceSucceeded: false,
        message: reachable
            ? 'Le serveur répond, mais son API ou la réponse du modèle est incompatible.'
            : 'Serveur inaccessible ou API incompatible.',
      );
    }
  }
}
