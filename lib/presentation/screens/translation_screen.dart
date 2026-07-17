import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/languages.dart';
import '../../domain/entities/translation_result.dart';
import '../providers.dart';
import '../widgets/page_header.dart';

class TranslationScreen extends ConsumerStatefulWidget {
  const TranslationScreen({super.key});

  @override
  ConsumerState<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends ConsumerState<TranslationScreen> {
  final _textController = TextEditingController();
  var _sourceLanguage = 'Auto-détection';
  var _targetLanguage = 'Anglais';
  String? _theme;
  TranslationResult? _result;
  bool _translating = false;
  bool _saving = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _swapLanguages() {
    setState(() {
      final previousSource = _sourceLanguage;
      _sourceLanguage = _targetLanguage;
      _targetLanguage = previousSource == 'Auto-détection'
          ? 'Français'
          : previousSource;
      if (_result case final result?) {
        _textController.text = result.translation;
        _result = null;
      }
    });
  }

  Future<void> _translate() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _translating = true;
      _result = null;
    });
    try {
      final settings = await ref.read(appSettingsProvider.future);
      final result = await ref
          .read(translationEngineProvider)
          .translate(
            text: _textController.text,
            sourceLanguage: _sourceLanguage,
            targetLanguage: _targetLanguage,
            settings: settings,
          );
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _save() async {
    final result = _result;
    if (result == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(learningRepositoryProvider)
          .saveTranslation(
            result: result,
            sourceLanguage: _sourceLanguage,
            targetLanguage: _targetLanguage,
            theme: _theme,
          );
      invalidateLearningData(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Traduction enregistrée dans la bibliothèque.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentItemsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Traduire',
          subtitle:
              'La requête est envoyée uniquement au serveur LM Studio que vous avez configuré.',
        ),
        const SizedBox(height: 22),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _LanguagePicker(
                                value: _sourceLanguage,
                                allowAuto: true,
                                onChanged: (value) =>
                                    setState(() => _sourceLanguage = value),
                              ),
                            ),
                            IconButton.filledTonal(
                              onPressed: _swapLanguages,
                              tooltip: 'Inverser les langues',
                              icon: const Icon(Icons.swap_horiz),
                            ),
                            Expanded(
                              child: _LanguagePicker(
                                value: _targetLanguage,
                                allowAuto: false,
                                onChanged: (value) =>
                                    setState(() => _targetLanguage = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _textController,
                          minLines: 4,
                          maxLines: 9,
                          textInputAction: TextInputAction.newline,
                          decoration: const InputDecoration(
                            labelText: 'Texte à traduire',
                            hintText:
                                'Saisissez un mot, une expression ou un court texte…',
                            alignLabelWithHint: true,
                          ),
                          onSubmitted: (_) => _translate(),
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _translating ? null : _translate,
                            icon: _translating
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.auto_awesome),
                            label: Text(
                              _translating
                                  ? 'Traduction…'
                                  : 'Traduire avec LM Studio',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_result case final result?) ...[
                  const SizedBox(height: 18),
                  _TranslationCard(
                    result: result,
                    theme: _theme,
                    saving: _saving,
                    onThemeChanged: (value) => setState(() => _theme = value),
                    onSave: _save,
                  ),
                ],
                const SizedBox(height: 26),
                Text(
                  'Historique récent',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                recent.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (error, _) => Text(error.toString()),
                  data: (items) => items.isEmpty
                      ? const Text(
                          'Aucune traduction enregistrée pour le moment.',
                        )
                      : Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: items
                              .map(
                                (item) => SizedBox(
                                  width: 280,
                                  child: Card(
                                    child: ListTile(
                                      title: Text(
                                        item.sourceText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        item.translation,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: Text(
                                        item.targetLanguage,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelSmall,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({
    required this.value,
    required this.allowAuto,
    required this.onChanged,
  });

  final String value;
  final bool allowAuto;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: allowAuto ? 'Langue source' : 'Langue cible',
    ),
    items: supportedLanguages
        .where((language) => allowAuto || language != 'Auto-détection')
        .map(
          (language) =>
              DropdownMenuItem(value: language, child: Text(language)),
        )
        .toList(),
    onChanged: (value) {
      if (value != null) onChanged(value);
    },
  );
}

class _TranslationCard extends StatelessWidget {
  const _TranslationCard({
    required this.result,
    required this.theme,
    required this.saving,
    required this.onThemeChanged,
    required this.onSave,
  });

  final TranslationResult result;
  final String? theme;
  final bool saving;
  final ValueChanged<String?> onThemeChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Traduction',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: scheme.primary),
            ),
            const SizedBox(height: 8),
            SelectableText(
              result.translation,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (result.phonetic != null ||
                result.simplePronunciation != null) ...[
              const SizedBox(height: 8),
              Text(
                [
                  result.phonetic,
                  result.simplePronunciation,
                ].whereType<String>().join(' · '),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
            if (result.alternatives.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: result.alternatives
                    .map((text) => Chip(label: Text(text)))
                    .toList(),
              ),
            ],
            if (result.explanation != null) ...[
              const Divider(height: 32),
              Text(result.explanation!),
            ],
            if (result.examples.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('Exemples', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...result.examples.map(
                (example) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('• ${example.source}\n  ${example.translation}'),
                ),
              ),
            ],
            if (result.pitfalls.isNotEmpty || result.culturalNotes != null) ...[
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    [
                      ...result.pitfalls,
                      if (result.culturalNotes != null) result.culturalNotes!,
                    ].join('\n'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: theme,
                    decoration: const InputDecoration(
                      labelText: 'Thème (facultatif)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Sans thème'),
                      ),
                      ...defaultThemes.map(
                        (value) => DropdownMenuItem<String?>(
                          value: value,
                          child: Text(value),
                        ),
                      ),
                    ],
                    onChanged: onThemeChanged,
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: saving ? null : onSave,
                  icon: saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Enregistrer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
