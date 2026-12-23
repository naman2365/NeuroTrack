import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';
import '../one_ui_85_kit.dart';

class MistakeNotebookView extends ConsumerStatefulWidget {
  final void Function(String subject, String topic, String trap) onDrillMistake;

  const MistakeNotebookView({super.key, required this.onDrillMistake});

  @override
  ConsumerState<MistakeNotebookView> createState() =>
      _MistakeNotebookViewState();
}

class _MistakeNotebookViewState extends ConsumerState<MistakeNotebookView> {
  String _filterSubject = 'All';
  bool _showMastered = false;

  Future<void> _openAddMistakeDialog(PlatformTokens tokens) async {
    final subjects = ref.read(subjectsProvider);
    String selectedSubj = subjects.isNotEmpty ? subjects.first : 'Physics';
    final topicCtrl = TextEditingController();
    final trapCtrl = TextEditingController();
    final fixCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.borderColor),
          ),
          title: const Text('Log Test / Mock Mistake'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedSubj,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      labelText: 'Subject',
                    ),
                    items: subjects
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedSubj = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: topicCtrl,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      labelText: 'Topic',
                      hintText:
                          'e.g., Rotational Dynamics / Definite Integration',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: trapCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'What went wrong / Trap',
                      hintText: 'e.g., Forgot pseudo-force torque about COM',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: fixCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: '1-Line Fix / Rule',
                      hintText:
                          'e.g., Always check frame acceleration before τ = Iα',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            AdaptiveButton(
              label: 'Cancel',
              compact: true,
              variant: AdaptiveButtonVariant.ghost,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            AdaptiveButton(
              label: 'Save Mistake',
              compact: true,
              variant: AdaptiveButtonVariant.primary,
              onPressed: () async {
                if (trapCtrl.text.trim().isEmpty) return;
                await ref
                    .read(aiCoachProvider.notifier)
                    .addManualMistake(
                      subject: selectedSubj,
                      topic: topicCtrl.text,
                      trap: trapCtrl.text,
                      fix: fixCtrl.text,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final aiState = ref.watch(aiCoachProvider);
    final aiCtrl = ref.read(aiCoachProvider.notifier);
    final subjects = ['All', ...ref.watch(subjectsProvider)];

    final allMistakes = aiState.mistakeNotebook;
    final activeCount = allMistakes.where((m) => !m.mastered).length;
    final masteredCount = allMistakes.where((m) => m.mastered).length;
    final totalGraded = aiState.jeeCorrectCount + aiState.jeeWrongCount;
    final accuracy = totalGraded == 0
        ? '—'
        : '${((aiState.jeeCorrectCount / totalGraded) * 100).round()}%';

    final filtered = allMistakes.where((m) {
      if (m.mastered != _showMastered) return false;
      if (_filterSubject != 'All' && m.subject != _filterSubject) return false;
      return true;
    }).toList();

    final scorePrefix = aiState.jeeNetScore > 0 ? '+' : '';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1020),
        child: Padding(
          padding: tokens.isOneUi
              ? OneUi85Scaffold.scrollPadding(context)
              : const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth >= 700;
                  final tiles = [
                    _MistakeStatTile(
                      label: 'JEE Net Score',
                      value: '$scorePrefix${aiState.jeeNetScore}',
                      color: aiState.jeeNetScore < 0
                          ? Colors.redAccent
                          : tokens.accent,
                      tokens: tokens,
                    ),
                    _MistakeStatTile(
                      label: 'Drill Accuracy',
                      value: accuracy,
                      color: Colors.lightBlueAccent,
                      tokens: tokens,
                    ),
                    _MistakeStatTile(
                      label: 'Active Traps',
                      value: '$activeCount',
                      color: Colors.redAccent,
                      tokens: tokens,
                    ),
                    _MistakeStatTile(
                      label: 'Mastered',
                      value: '$masteredCount',
                      color: Colors.greenAccent,
                      tokens: tokens,
                    ),
                  ];

                  if (wide) {
                    return Row(
                      children: [
                        for (int i = 0; i < tiles.length; i++) ...[
                          Expanded(child: tiles[i]),
                          if (i < tiles.length - 1) const SizedBox(width: 10),
                        ],
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[1]),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: tiles[2]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[3]),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              AdaptiveCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: subjects.map((s) {
                        return ChoiceChip(
                          label: Text(s, style: const TextStyle(fontSize: 12)),
                          selected: _filterSubject == s,
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              tokens.chipRadius,
                            ),
                          ),
                          onSelected: (_) => setState(() => _filterSubject = s),
                        );
                      }).toList(),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Active ($activeCount)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: !_showMastered,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _showMastered = false),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Mastered ($masteredCount)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _showMastered,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _showMastered = true),
                    ),
                    AdaptiveButton(
                      label: 'Add Mistake',
                      icon: Icons.add_rounded,
                      compact: true,
                      variant: AdaptiveButtonVariant.primary,
                      onPressed: () => _openAddMistakeDialog(tokens),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          _showMastered
                              ? 'No mastered traps yet. Check off mistakes once you stop repeating them.'
                              : 'No active mistakes here. Wrong (-1) or skipped (0) JEE drills auto-log here, or tap + Add Mistake for test-series errors.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: tokens.scrollPhysics,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final item = filtered[idx];
                          final isNeg = item.marksDelta < 0;
                          final badgeColor = isNeg
                              ? Colors.redAccent
                              : tokens.accentSecondary;

                          return AdaptiveCard(
                            padding: const EdgeInsets.all(14),
                            borderColor: item.mastered
                                ? Colors.greenAccent.withValues(alpha: 0.35)
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeColor.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        isNeg ? '-1 TRAP' : '0 GAP',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: badgeColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${item.subject} • ${item.topic}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AdaptiveButton(
                                      label: 'Re-Drill',
                                      icon: Icons.local_fire_department_rounded,
                                      compact: true,
                                      variant: AdaptiveButtonVariant.secondary,
                                      onPressed: () => widget.onDrillMistake(
                                        item.subject,
                                        item.topic,
                                        item.trap,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    AdaptiveIconButton(
                                      icon: item.mastered
                                          ? Icons.check_circle_rounded
                                          : Icons.check_circle_outline_rounded,
                                      size: 30,
                                      framed: false,
                                      color: item.mastered
                                          ? Colors.greenAccent
                                          : tokens.textSecondary,
                                      tooltip: item.mastered
                                          ? 'Move to Active'
                                          : 'Mark Mastered',
                                      onPressed: () =>
                                          aiCtrl.toggleMistakeMastered(item.id),
                                    ),
                                    AdaptiveIconButton(
                                      icon: Icons.delete_outline_rounded,
                                      size: 30,
                                      framed: false,
                                      color: tokens.textSecondary,
                                      tooltip: 'Delete Entry',
                                      onPressed: () =>
                                          aiCtrl.deleteMistake(item.id),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Trap: ${item.trap}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                if (item.fix.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Fix: ${item.fix}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.accent,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MistakeStatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final PlatformTokens tokens;

  const _MistakeStatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
