class TranslationExample {
  const TranslationExample({required this.source, required this.translation});

  final String source;
  final String translation;

  Map<String, dynamic> toJson() => {
    'source': source,
    'translation': translation,
  };

  factory TranslationExample.fromJson(Map<String, dynamic> json) {
    return TranslationExample(
      source: json['source']?.toString().trim() ?? '',
      translation: json['translation']?.toString().trim() ?? '',
    );
  }
}

class TranslationResult {
  const TranslationResult({
    required this.original,
    required this.translation,
    this.detectedLanguage,
    this.alternatives = const [],
    this.grammaticalType,
    this.gender,
    this.plural,
    this.verbForm,
    this.explanation,
    this.phonetic,
    this.simplePronunciation,
    this.examples = const [],
    this.difficulty = 1,
    this.pitfalls = const [],
    this.culturalNotes,
  });

  final String original;
  final String translation;
  final String? detectedLanguage;
  final List<String> alternatives;
  final String? grammaticalType;
  final String? gender;
  final String? plural;
  final String? verbForm;
  final String? explanation;
  final String? phonetic;
  final String? simplePronunciation;
  final List<TranslationExample> examples;
  final int difficulty;
  final List<String> pitfalls;
  final String? culturalNotes;

  static String? _optionalString(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static List<String> _strings(dynamic value) => value is List
      ? value
            .map((entry) => entry.toString().trim())
            .where((entry) => entry.isNotEmpty)
            .toList()
      : const [];

  factory TranslationResult.fromModelJson(
    Map<String, dynamic> json, {
    required String expectedOriginal,
  }) {
    final translation = _optionalString(
      json['translation'] ?? json['main_translation'],
    );
    if (translation == null) {
      throw const FormatException('Le champ « translation » est manquant.');
    }
    final rawExamples = json['examples'];
    final examples = rawExamples is List
        ? rawExamples
              .whereType<Map>()
              .map(
                (entry) => TranslationExample.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              )
              .where(
                (entry) =>
                    entry.source.isNotEmpty && entry.translation.isNotEmpty,
              )
              .toList()
        : <TranslationExample>[];
    final difficulty = (json['difficulty'] as num?)?.round().clamp(1, 5) ?? 1;
    return TranslationResult(
      original: _optionalString(json['original']) ?? expectedOriginal,
      translation: translation,
      detectedLanguage: _optionalString(json['detected_language']),
      alternatives: _strings(json['alternatives']),
      grammaticalType: _optionalString(json['grammatical_type']),
      gender: _optionalString(json['gender']),
      plural: _optionalString(json['plural']),
      verbForm: _optionalString(json['verb_form']),
      explanation: _optionalString(json['explanation']),
      phonetic: _optionalString(json['phonetic']),
      simplePronunciation: _optionalString(json['simple_pronunciation']),
      examples: examples,
      difficulty: difficulty,
      pitfalls: _strings(json['pitfalls']),
      culturalNotes: _optionalString(json['cultural_notes']),
    );
  }

  Map<String, dynamic> toJson() => {
    'original': original,
    'translation': translation,
    'detected_language': detectedLanguage,
    'alternatives': alternatives,
    'grammatical_type': grammaticalType,
    'gender': gender,
    'plural': plural,
    'verb_form': verbForm,
    'explanation': explanation,
    'phonetic': phonetic,
    'simple_pronunciation': simplePronunciation,
    'examples': examples.map((entry) => entry.toJson()).toList(),
    'difficulty': difficulty,
    'pitfalls': pitfalls,
    'cultural_notes': culturalNotes,
  };
}
