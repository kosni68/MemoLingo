import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_settings.dart';
import '../providers.dart';
import '../widgets/page_header.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _serverController = TextEditingController(text: 'http://localhost');
  final _portController = TextEditingController(text: '1234');
  final _modelController = TextEditingController();
  final _tokensController = TextEditingController(text: '1200');
  final _timeoutController = TextEditingController(text: '30');
  final _maxLengthController = TextEditingController(text: '4000');
  var _temperature = 0.2;
  var _themeMode = ThemeMode.system;
  var _textScale = 1.0;
  var _loaded = false;
  var _busy = false;
  String? _diagnostic;
  bool? _diagnosticSuccess;

  @override
  void dispose() {
    _serverController.dispose();
    _portController.dispose();
    _modelController.dispose();
    _tokensController.dispose();
    _timeoutController.dispose();
    _maxLengthController.dispose();
    super.dispose();
  }

  void _load(AppSettings settings) {
    if (_loaded) return;
    final uri = Uri.tryParse(settings.baseUrl);
    _serverController.text = uri == null
        ? 'http://localhost'
        : '${uri.scheme}://${uri.host.isEmpty ? 'localhost' : uri.host}';
    _portController.text = '${uri?.hasPort == true ? uri!.port : 1234}';
    _modelController.text = settings.model;
    _tokensController.text = '${settings.maxTokens}';
    _timeoutController.text = '${settings.timeoutSeconds}';
    _maxLengthController.text = '${settings.maxInputLength}';
    _temperature = settings.temperature;
    _themeMode = settings.themeMode;
    _textScale = settings.textScale;
    _loaded = true;
  }

  AppSettings _formSettings() {
    final server = _serverController.text.trim().replaceFirst(
      RegExp(r'/+$'),
      '',
    );
    final port = int.tryParse(_portController.text.trim()) ?? 1234;
    return AppSettings(
      baseUrl: '$server:$port/v1',
      model: _modelController.text.trim(),
      temperature: _temperature,
      maxTokens: int.tryParse(_tokensController.text) ?? 1200,
      timeoutSeconds: int.tryParse(_timeoutController.text) ?? 30,
      maxInputLength: int.tryParse(_maxLengthController.text) ?? 4000,
      themeMode: _themeMode,
      textScale: _textScale,
    );
  }

  void _validateSettings(AppSettings settings) {
    final uri = Uri.tryParse(settings.baseUrl);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        uri.port <= 0 ||
        uri.port > 65535) {
      throw const FormatException(
        'L’adresse ou le port du serveur est invalide.',
      );
    }
    if (settings.maxTokens < 1 || settings.maxTokens > 32768) {
      throw const FormatException(
        'Le nombre maximal de tokens doit être compris entre 1 et 32768.',
      );
    }
    if (settings.timeoutSeconds < 1 || settings.timeoutSeconds > 300) {
      throw const FormatException(
        'Le délai doit être compris entre 1 et 300 secondes.',
      );
    }
    if (settings.maxInputLength < 1 || settings.maxInputLength > 20000) {
      throw const FormatException(
        'La longueur maximale doit être comprise entre 1 et 20000 caractères.',
      );
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final settings = _formSettings();
      _validateSettings(settings);
      await ref.read(settingsRepositoryProvider).save(settings);
      ref.invalidate(appSettingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paramètres enregistrés.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    setState(() {
      _busy = true;
      _diagnostic = null;
    });
    try {
      final settings = _formSettings();
      _validateSettings(settings);
      final diagnostic = await ref
          .read(translationEngineProvider)
          .testConnection(settings);
      if (mounted) {
        setState(() {
          _diagnostic = diagnostic.message;
          _diagnosticSuccess = diagnostic.isSuccess;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _diagnostic = error.toString();
          _diagnosticSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveFile({
    required String content,
    required String name,
    required String extension,
    required String mimeType,
  }) async {
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: [
        XTypeGroup(label: extension.toUpperCase(), extensions: [extension]),
      ],
    );
    if (location == null) return;
    await XFile.fromData(
      utf8.encode(content),
      mimeType: mimeType,
      name: name,
    ).saveTo(location.path);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fichier enregistré : ${location.path}')),
      );
    }
  }

  Future<void> _exportJson() async {
    final content = await ref.read(backupServiceProvider).exportJson();
    await _saveFile(
      content: content,
      name:
          'memolingo-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json',
      extension: 'json',
      mimeType: 'application/json',
    );
  }

  Future<void> _exportCsv() async {
    final content = await ref.read(backupServiceProvider).exportLibraryCsv();
    await _saveFile(
      content: content,
      name: 'memolingo-library.csv',
      extension: 'csv',
      mimeType: 'text/csv',
    );
  }

  Future<void> _restore() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Sauvegarde MemoLingo', extensions: ['json']),
      ],
    );
    if (file == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurer cette sauvegarde ?'),
        content: const Text(
          'Les données locales actuelles seront remplacées. Le fichier est validé avant toute modification.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restaurer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final summary = await ref
          .read(backupServiceProvider)
          .restoreJson(await file.readAsString());
      ref.invalidate(appSettingsProvider);
      invalidateLearningData(ref);
      _loaded = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restauration terminée : ${summary.imported} lignes importées.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Paramètres',
          subtitle:
              'Configurez LM Studio, l’accessibilité et vos sauvegardes locales.',
        ),
        const SizedBox(height: 22),
        Expanded(
          child: settings.when(
            loading: () => const LoadingPane(),
            error: (error, _) => ErrorPane(
              error: error,
              onRetry: () => ref.invalidate(appSettingsProvider),
            ),
            data: (value) {
              _load(value);
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SettingsSection(
                      title: 'LM Studio',
                      icon: Icons.dns_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Les textes sont envoyés uniquement à cette adresse. Aucune clé API externe n’est nécessaire.',
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) =>
                                constraints.maxWidth > 650
                                ? Row(
                                    children: [
                                      Expanded(flex: 3, child: _serverField()),
                                      const SizedBox(width: 12),
                                      Expanded(child: _portField()),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      _serverField(),
                                      const SizedBox(height: 12),
                                      _portField(),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _modelController,
                            decoration: const InputDecoration(
                              labelText: 'Nom du modèle',
                              helperText:
                                  'Laissez vide pour utiliser le premier modèle chargé.',
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Température : ${_temperature.toStringAsFixed(1)}',
                          ),
                          Slider(
                            value: _temperature,
                            min: 0,
                            max: 1.2,
                            divisions: 12,
                            onChanged: (value) =>
                                setState(() => _temperature = value),
                          ),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, constraints) => Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: constraints.maxWidth > 700
                                      ? 210
                                      : constraints.maxWidth,
                                  child: TextField(
                                    controller: _tokensController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Tokens maximum',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: constraints.maxWidth > 700
                                      ? 210
                                      : constraints.maxWidth,
                                  child: TextField(
                                    controller: _timeoutController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Délai (secondes)',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: constraints.maxWidth > 700
                                      ? 230
                                      : constraints.maxWidth,
                                  child: TextField(
                                    controller: _maxLengthController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Longueur maximale du texte',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_diagnostic != null) ...[
                            const SizedBox(height: 16),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: _diagnosticSuccess == true
                                    ? Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer
                                    : Theme.of(
                                        context,
                                      ).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Icon(
                                      _diagnosticSuccess == true
                                          ? Icons.check_circle_outline
                                          : Icons.error_outline,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(_diagnostic!)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _busy ? null : _test,
                                icon: const Icon(Icons.cable),
                                label: const Text('Tester la connexion'),
                              ),
                              FilledButton.icon(
                                onPressed: _busy ? null : _save,
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('Enregistrer'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SettingsSection(
                      title: 'Apparence et accessibilité',
                      icon: Icons.contrast,
                      child: Column(
                        children: [
                          DropdownButtonFormField<ThemeMode>(
                            initialValue: _themeMode,
                            decoration: const InputDecoration(
                              labelText: 'Thème',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: ThemeMode.system,
                                child: Text('Système'),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.light,
                                child: Text('Clair'),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.dark,
                                child: Text('Sombre'),
                              ),
                            ],
                            onChanged: (value) => setState(
                              () => _themeMode = value ?? ThemeMode.system,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Text('Taille du texte'),
                              Expanded(
                                child: Slider(
                                  value: _textScale,
                                  min: 0.9,
                                  max: 1.4,
                                  divisions: 5,
                                  label: '${(_textScale * 100).round()} %',
                                  onChanged: (value) =>
                                      setState(() => _textScale = value),
                                ),
                              ),
                              Text('${(_textScale * 100).round()} %'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SettingsSection(
                      title: 'Sauvegarde et export',
                      icon: Icons.backup_outlined,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _exportJson,
                            icon: const Icon(Icons.download),
                            label: const Text('Sauvegarde JSON'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _exportCsv,
                            icon: const Icon(Icons.table_view_outlined),
                            label: const Text('Bibliothèque CSV'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _restore,
                            icon: const Icon(Icons.restore),
                            label: const Text('Restaurer JSON'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _serverField() => TextField(
    controller: _serverController,
    decoration: const InputDecoration(
      labelText: 'Adresse du serveur',
      hintText: 'http://localhost',
    ),
  );

  Widget _portField() => TextField(
    controller: _portController,
    keyboardType: TextInputType.number,
    decoration: const InputDecoration(labelText: 'Port', hintText: '1234'),
  );
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon),
              const SizedBox(width: 10),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    ),
  );
}
