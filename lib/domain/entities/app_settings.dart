import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.baseUrl = 'http://localhost:1234/v1',
    this.model = '',
    this.temperature = 0.2,
    this.maxTokens = 1200,
    this.timeoutSeconds = 30,
    this.maxInputLength = 4000,
    this.themeMode = ThemeMode.system,
    this.textScale = 1,
    this.preferredLanguages = const ['Français', 'Anglais'],
  });

  final String baseUrl;
  final String model;
  final double temperature;
  final int maxTokens;
  final int timeoutSeconds;
  final int maxInputLength;
  final ThemeMode themeMode;
  final double textScale;
  final List<String> preferredLanguages;

  AppSettings copyWith({
    String? baseUrl,
    String? model,
    double? temperature,
    int? maxTokens,
    int? timeoutSeconds,
    int? maxInputLength,
    ThemeMode? themeMode,
    double? textScale,
    List<String>? preferredLanguages,
  }) {
    return AppSettings(
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
      maxInputLength: maxInputLength ?? this.maxInputLength,
      themeMode: themeMode ?? this.themeMode,
      textScale: textScale ?? this.textScale,
      preferredLanguages: preferredLanguages ?? this.preferredLanguages,
    );
  }

  Map<String, dynamic> toJson() => {
    'baseUrl': baseUrl,
    'model': model,
    'temperature': temperature,
    'maxTokens': maxTokens,
    'timeoutSeconds': timeoutSeconds,
    'maxInputLength': maxInputLength,
    'themeMode': themeMode.name,
    'textScale': textScale,
    'preferredLanguages': preferredLanguages,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      baseUrl: json['baseUrl'] as String? ?? 'http://localhost:1234/v1',
      model: json['model'] as String? ?? '',
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.2,
      maxTokens: (json['maxTokens'] as num?)?.toInt() ?? 1200,
      timeoutSeconds: (json['timeoutSeconds'] as num?)?.toInt() ?? 30,
      maxInputLength: (json['maxInputLength'] as num?)?.toInt() ?? 4000,
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      textScale: (json['textScale'] as num?)?.toDouble() ?? 1,
      preferredLanguages:
          (json['preferredLanguages'] as List?)?.whereType<String>().toList() ??
          const ['Français', 'Anglais'],
    );
  }
}
