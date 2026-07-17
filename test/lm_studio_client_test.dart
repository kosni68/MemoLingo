import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:memolingo/core/errors/app_exception.dart';
import 'package:memolingo/data/services/lm_studio_client.dart';
import 'package:memolingo/domain/entities/app_settings.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late LmStudioClient client;

  setUp(() {
    dio = Dio();
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    client = LmStudioClient(dio: dio);
  });

  test('traduit avec un serveur LM Studio simulé', () async {
    adapter.onPost(
      'http://localhost:1234/v1/chat/completions',
      (server) => server.reply(200, {
        'choices': [
          {
            'message': {
              'content':
                  '{"original":"bonjour","translation":"hello","alternatives":[],"examples":[],"difficulty":1,"pitfalls":[]}',
            },
          },
        ],
      }),
      data: Matchers.any,
    );

    final result = await client.translate(
      text: 'bonjour',
      sourceLanguage: 'Français',
      targetLanguage: 'Anglais',
      settings: const AppSettings(model: 'local-model'),
    );

    expect(result.translation, 'hello');
  });

  test('limite la réparation JSON à une nouvelle tentative', () async {
    adapter.onPost(
      'http://localhost:1234/v1/chat/completions',
      (server) => server.reply(200, {
        'choices': [
          {
            'message': {'content': 'réponse invalide'},
          },
        ],
      }),
      data: Matchers.any,
    );

    expect(
      () => client.translate(
        text: 'bonjour',
        sourceLanguage: 'Français',
        targetLanguage: 'Anglais',
        settings: const AppSettings(model: 'local-model'),
      ),
      throwsA(isA<LmStudioException>()),
    );
  });

  test('signale une entrée trop longue avant tout appel réseau', () {
    expect(
      () => client.translate(
        text: 'abcdef',
        sourceLanguage: 'Français',
        targetLanguage: 'Anglais',
        settings: const AppSettings(model: 'local-model', maxInputLength: 5),
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}
