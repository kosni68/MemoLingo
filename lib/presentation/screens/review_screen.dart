import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/learning_item.dart';
import '../../domain/entities/review_outcome.dart';
import '../providers.dart';
import '../widgets/page_header.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  var _questionCount = 10;
  var _started = false;
  var _loading = false;
  var _revealed = false;
  var _index = 0;
  var _correct = 0;
  var _startedCardAt = DateTime.now();
  List<LearningItem> _items = const [];

  Future<void> _start() async {
    setState(() => _loading = true);
    try {
      final items = await ref
          .read(learningRepositoryProvider)
          .getDueItems(limit: _questionCount);
      if (mounted) {
        setState(() {
          _items = items;
          _index = 0;
          _correct = 0;
          _revealed = false;
          _started = true;
          _startedCardAt = DateTime.now();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rate(ReviewRating rating) async {
    final item = _items[_index];
    final elapsed = DateTime.now().difference(_startedCardAt).inMilliseconds;
    final outcome = ref
        .read(schedulerProvider)
        .schedule(item: item, rating: rating, responseTimeMs: elapsed);
    await ref.read(learningRepositoryProvider).recordReview(item, outcome);
    final finished = _index + 1 >= _items.length;
    setState(() {
      if (rating.isCorrect) _correct++;
      if (!finished) {
        _index++;
        _revealed = false;
        _startedCardAt = DateTime.now();
      } else {
        _index++;
      }
    });
    if (finished) invalidateLearningData(ref);
  }

  void _reset() => setState(() {
    _started = false;
    _items = const [];
    _index = 0;
    _revealed = false;
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Cartes mémoire',
          subtitle:
              'Révélez la réponse, puis évaluez honnêtement votre rappel.',
        ),
        const SizedBox(height: 22),
        Expanded(
          child: !_started
              ? _SessionSetup(
                  questionCount: _questionCount,
                  loading: _loading,
                  onCountChanged: (value) =>
                      setState(() => _questionCount = value),
                  onStart: _start,
                )
              : _items.isEmpty
              ? _EmptyReview(onBack: _reset)
              : _index >= _items.length
              ? _SessionComplete(
                  correct: _correct,
                  total: _items.length,
                  onRestart: _reset,
                )
              : _Flashcard(
                  item: _items[_index],
                  index: _index,
                  total: _items.length,
                  revealed: _revealed,
                  onReveal: () => setState(() => _revealed = true),
                  onRate: _rate,
                ),
        ),
      ],
    );
  }
}

class _SessionSetup extends StatelessWidget {
  const _SessionSetup({
    required this.questionCount,
    required this.loading,
    required this.onCountChanged,
    required this.onStart,
  });

  final int questionCount;
  final bool loading;
  final ValueChanged<int> onCountChanged;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.style,
                size: 54,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 18),
              Text(
                'Préparer une session',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              const Text(
                'Les cartes dues, nouvelles et difficiles sont proposées en priorité.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 5, label: Text('5 cartes')),
                  ButtonSegment(value: 10, label: Text('10 cartes')),
                  ButtonSegment(value: 20, label: Text('20 cartes')),
                ],
                selected: {questionCount},
                onSelectionChanged: (values) => onCountChanged(values.first),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: loading ? null : onStart,
                icon: loading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: const Text('Commencer'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Flashcard extends StatelessWidget {
  const _Flashcard({
    required this.item,
    required this.index,
    required this.total,
    required this.revealed,
    required this.onReveal,
    required this.onRate,
  });

  final LearningItem item;
  final int index;
  final int total;
  final bool revealed;
  final VoidCallback onReveal;
  final ValueChanged<ReviewRating> onRate;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(value: (index + 1) / total),
              ),
              const SizedBox(width: 12),
              Text('${index + 1} / $total'),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: revealed ? null : onReveal,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.sourceLanguage,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 12),
                          SelectableText(
                            item.sourceText,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 28),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: revealed
                                ? Column(
                                    key: const ValueKey('answer'),
                                    children: [
                                      const Divider(),
                                      const SizedBox(height: 22),
                                      Text(
                                        item.targetLanguage,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelLarge,
                                      ),
                                      const SizedBox(height: 12),
                                      SelectableText(
                                        item.translation,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.headlineSmall,
                                      ),
                                      if (item.explanation != null) ...[
                                        const SizedBox(height: 16),
                                        Text(
                                          item.explanation!,
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ],
                                  )
                                : FilledButton.tonalIcon(
                                    key: const ValueKey('reveal'),
                                    onPressed: onReveal,
                                    icon: const Icon(Icons.visibility_outlined),
                                    label: const Text('Révéler la traduction'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (revealed)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: ReviewRating.values
                  .map(
                    (rating) => FilledButton.tonal(
                      onPressed: () => onRate(rating),
                      child: Text(rating.label),
                    ),
                  )
                  .toList(),
            )
          else
            const Text(
              'Cliquez sur la carte ou utilisez le bouton pour révéler la réponse.',
            ),
        ],
      ),
    ),
  );
}

class _EmptyReview extends StatelessWidget {
  const _EmptyReview({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_outline, size: 60),
        const SizedBox(height: 16),
        Text(
          'Aucune carte à réviser',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Enregistrez une traduction ou revenez à la prochaine échéance.',
        ),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: onBack, child: const Text('Retour')),
      ],
    ),
  );
}

class _SessionComplete extends StatelessWidget {
  const _SessionComplete({
    required this.correct,
    required this.total,
    required this.onRestart,
  });
  final int correct;
  final int total;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.celebration,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Session terminée',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text('$correct réponses réussies sur $total'),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onRestart,
          child: const Text('Nouvelle session'),
        ),
      ],
    ),
  );
}
