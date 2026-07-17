import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers.dart';
import '../widgets/page_header.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Bonjour 👋',
          subtitle:
              'Une courte révision quotidienne vaut mieux qu’une longue session oubliée.',
        ),
        const SizedBox(height: 24),
        Expanded(
          child: stats.when(
            loading: () => const LoadingPane(),
            error: (error, _) => ErrorPane(
              error: error,
              onRetry: () => ref.invalidate(dashboardStatsProvider),
            ),
            data: (value) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth >= 760
                          ? (constraints.maxWidth - 36) / 4
                          : (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _MetricCard(
                            width: width,
                            icon: Icons.bookmark,
                            label: 'Éléments',
                            value: '${value.totalItems}',
                          ),
                          _MetricCard(
                            width: width,
                            icon: Icons.schedule,
                            label: 'À réviser',
                            value: '${value.dueItems}',
                            highlight: value.dueItems > 0,
                          ),
                          _MetricCard(
                            width: width,
                            icon: Icons.workspace_premium,
                            label: 'Maîtrisés',
                            value: '${value.masteredItems}',
                          ),
                          _MetricCard(
                            width: width,
                            icon: Icons.local_fire_department,
                            label: 'Série',
                            value: '${value.currentStreak} j',
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Progression',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 20),
                          _ProgressLine(
                            label: 'Taux de réussite',
                            value: value.successRate,
                            trailing: NumberFormat.percentPattern(
                              'fr',
                            ).format(value.successRate),
                          ),
                          const SizedBox(height: 18),
                          _ProgressLine(
                            label: 'Éléments maîtrisés',
                            value: value.totalItems == 0
                                ? 0
                                : value.masteredItems / value.totalItems,
                            trailing:
                                '${value.masteredItems} / ${value.totalItems}',
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined),
                              const SizedBox(width: 10),
                              Text(
                                '${value.totalMinutes} minutes d’apprentissage au total',
                              ),
                              const Spacer(),
                              Text('${value.totalReviews} réponses'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (value.totalItems == 0) ...[
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          children: [
                            Icon(
                              Icons.lightbulb_outline,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Text(
                                'Commencez dans l’onglet Traduire, puis enregistrez votre première carte.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Card(
        color: highlight ? scheme.primaryContainer : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                color: highlight ? scheme.onPrimaryContainer : scheme.primary,
              ),
              const SizedBox(height: 18),
              Text(value, style: Theme.of(context).textTheme.headlineSmall),
              Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({
    required this.label,
    required this.value,
    required this.trailing,
  });

  final String label;
  final double value;
  final String trailing;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(child: Text(label)),
          Text(trailing),
        ],
      ),
      const SizedBox(height: 8),
      LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: 9,
        borderRadius: BorderRadius.circular(9),
      ),
    ],
  );
}
