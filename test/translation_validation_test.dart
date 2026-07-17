import 'package:flutter_test/flutter_test.dart';
import 'package:memolingo/data/services/lm_studio_client.dart';
import 'package:memolingo/domain/entities/translation_result.dart';

void main() {
  test('extrait un objet JSON entouré de Markdown', () {
    final json = LmStudioClient.parseJsonObject(
      '```json\n{"translation":"hello"}\n```',
    );
    expect(json['translation'], 'hello');
  });

  test('rejette une réponse sans objet JSON', () {
    expect(
      () => LmStudioClient.parseJsonObject('hello'),
      throwsA(isA<FormatException>()),
    );
  });

  test('valide le champ traduction obligatoire et normalise la difficulté', () {
    final result = TranslationResult.fromModelJson({
      'translation': 'hello',
      'difficulty': 12,
      'alternatives': ['hi'],
    }, expectedOriginal: 'bonjour');

    expect(result.original, 'bonjour');
    expect(result.difficulty, 5);
    expect(result.alternatives, ['hi']);
    expect(
      () => TranslationResult.fromModelJson({}, expectedOriginal: 'bonjour'),
      throwsFormatException,
    );
  });
}
