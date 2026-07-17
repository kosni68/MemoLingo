import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/learning_item.dart';
import '../providers.dart';
import '../widgets/page_header.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  var _query = '';

  Future<void> _archive(LearningItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archiver cet élément ?'),
        content: Text(
          '« ${item.sourceText} » ne sera plus proposé en révision.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archiver'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(learningRepositoryProvider).deleteItem(item.id);
    invalidateLearningData(ref);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider(_query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Bibliothèque',
          subtitle:
              'Retrouvez, recherchez et organisez vos traductions enregistrées.',
        ),
        const SizedBox(height: 20),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Rechercher un mot, une traduction ou un thème…',
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: items.when(
            loading: () => const LoadingPane(),
            error: (error, _) => ErrorPane(
              error: error,
              onRetry: () => ref.invalidate(itemsProvider(_query)),
            ),
            data: (entries) => entries.isEmpty
                ? const Center(
                    child: Text(
                      'Aucun élément ne correspond à cette recherche.',
                    ),
                  )
                : ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = entries[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          title: Text(
                            item.sourceText,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.translation),
                                const SizedBox(height: 7),
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 7,
                                  children: [
                                    _SmallTag(
                                      '${item.sourceLanguage} → ${item.targetLanguage}',
                                    ),
                                    _SmallTag(item.status.label),
                                    if (item.theme != null)
                                      _SmallTag(item.theme!),
                                    _SmallTag(
                                      'Ajouté le ${DateFormat.yMd('fr').format(item.createdAt)}',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Archiver',
                            onPressed: () => _archive(item),
                            icon: const Icon(Icons.archive_outlined),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}
