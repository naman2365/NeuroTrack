import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';
import '../one_ui_85_kit.dart';

class MentorView extends ConsumerStatefulWidget {
  final String initialSubject;
  final void Function(String subject, int minutes)? onApplyStudyBlock;

  const MentorView({
    super.key,
    required this.initialSubject,
    this.onApplyStudyBlock,
  });

  @override
  ConsumerState<MentorView> createState() => _MentorViewState();
}

class _MentorViewState extends ConsumerState<MentorView> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  late String _activeSubject;

  String? _pendingImageBase64;
  String? _pendingImageMime;
  String? _pendingImageName;

  @override
  void initState() {
    super.initState();
    _activeSubject = widget.initialSubject;
  }

  @override
  void didUpdateWidget(covariant MentorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubject != widget.initialSubject) {
      _activeSubject = widget.initialSubject;
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _runQuickPrompt(Future<void> Function() generate) async {
    _scrollToBottom();
    await generate();
    _scrollToBottom();
  }

  Future<void> _pickScreenshot() async {
    if (kIsWeb) return;
    const imageGroup = XTypeGroup(
      label: 'Images',
      extensions: ['png', 'jpg', 'jpeg', 'webp'],
    );
    final file = await openFile(acceptedTypeGroups: [imageGroup]);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final lower = file.name.toLowerCase();
    String mime = 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      mime = 'image/jpeg';
    } else if (lower.endsWith('.webp')) {
      mime = 'image/webp';
    }

    setState(() {
      _pendingImageBase64 = base64Encode(bytes);
      _pendingImageMime = mime;
      _pendingImageName = file.name;
    });
  }

  void _clearPendingImage() {
    setState(() {
      _pendingImageBase64 = null;
      _pendingImageMime = null;
      _pendingImageName = null;
    });
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = (customText ?? _inputCtrl.text).trim();
    final imgB64 = customText == null ? _pendingImageBase64 : null;
    final imgMime = customText == null ? _pendingImageMime : null;
    final imgName = customText == null ? _pendingImageName : null;

    if (text.isEmpty && imgB64 == null) return;
    if (customText == null) {
      _inputCtrl.clear();
      _clearPendingImage();
    }

    _scrollToBottom();
    await ref
        .read(aiCoachProvider.notifier)
        .askAssistant(
          userMessage: text,
          currentSubject: _activeSubject,
          imageBase64: imgB64,
          imageMimeType: imgMime,
          imageName: imgName,
        );
    _scrollToBottom();
  }

  Future<void> _openProfileDialog(PlatformTokens tokens) async {
    final aiCtrl = ref.read(aiCoachProvider.notifier);
    final aiState = ref.read(aiCoachProvider);
    final goalCtrl = TextEditingController(text: aiState.userProfileGoal);
    final keyCtrl = TextEditingController(text: aiCtrl.groqApiKey);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderColor),
        ),
        title: const Text('Mentor Profile & Groq Key'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Student Profile & Learning Style',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: goalCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'e.g., Class 11 PCM preparing for JEE & SAT...',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Personal Groq API Key (Required for Vision Screenshots)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText:
                        'gsk_... (leave blank for text-only Cloud Worker)',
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
            label: 'Save',
            compact: true,
            variant: AdaptiveButtonVariant.primary,
            onPressed: () async {
              await aiCtrl.saveUserProfileGoal(goalCtrl.text);
              await aiCtrl.saveGroqApiKey(keyCtrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openPinnedNotesDialog(PlatformTokens tokens) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, dialogRef, _) {
          final notes = dialogRef.watch(aiCoachProvider).pinnedNotes;
          return AlertDialog(
            backgroundColor: tokens.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              side: BorderSide(color: tokens.borderColor),
            ),
            title: Row(
              children: [
                Icon(Icons.push_pin_rounded, size: 18, color: tokens.accent),
                const SizedBox(width: 8),
                Text('Pinned Notes (${notes.length})'),
              ],
            ),
            content: SizedBox(
              width: 520,
              height: 400,
              child: notes.isEmpty
                  ? Center(
                      child: Text(
                        'Tap the pin icon on any AI reply or formula sheet to save it here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: tokens.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: notes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final note = notes[idx];
                        return AdaptiveCard(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.accent.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      note.subject,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.accent,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  AdaptiveIconButton(
                                    icon: Icons.copy_rounded,
                                    size: 26,
                                    framed: false,
                                    tooltip: 'Copy Note',
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: note.text),
                                      );
                                    },
                                  ),
                                  AdaptiveIconButton(
                                    icon: Icons.delete_outline_rounded,
                                    size: 26,
                                    framed: false,
                                    tooltip: 'Remove Pin',
                                    onPressed: () => dialogRef
                                        .read(aiCoachProvider.notifier)
                                        .deletePinnedNote(note.id),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              _buildFormattedText(
                                note.text,
                                tokens.textPrimary,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              AdaptiveButton(
                label: 'Close',
                compact: true,
                variant: AdaptiveButtonVariant.primary,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openAndroidControlsSheet(PlatformTokens tokens) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Material(
          color: tokens.surfaceElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: Consumer(
            builder: (context, sheetRef, _) {
              final aiState = sheetRef.watch(aiCoachProvider);
              final aiCtrl = sheetRef.read(aiCoachProvider.notifier);
              final chipSubjects = [
                'General',
                ...sheetRef.watch(subjectsProvider),
              ];
              if (!chipSubjects.contains(_activeSubject)) {
                _activeSubject = 'General';
              }
              final scorePrefix = aiState.jeeNetScore > 0 ? '+' : '';

              return StatefulBuilder(
                builder: (context, setSheetState) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                      child: Column(
                        children: [
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: tokens.textSecondary.withValues(
                                alpha: 0.45,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Mentor controls',
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close controls',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.tune_rounded,
                              color: tokens.accent,
                            ),
                            title: const Text('Mentor mode'),
                            trailing: DropdownButton<MentorMode>(
                              value: aiState.mentorMode,
                              isDense: true,
                              items: MentorMode.values
                                  .map(
                                    (mode) => DropdownMenuItem(
                                      value: mode,
                                      child: Text(mode.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: aiState.isLoading
                                  ? null
                                  : (mode) {
                                      if (mode != null) {
                                        aiCtrl.setMentorMode(mode);
                                      }
                                    },
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(Icons.gavel_rounded),
                            title: const Text('JEE +4/-1 marking'),
                            value: aiState.jeeStrictGrading,
                            onChanged: aiState.isLoading
                                ? null
                                : aiCtrl.toggleJeeStrictGrading,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.psychology_alt_outlined,
                            ),
                            title: const Text('Socratic mode'),
                            value: aiState.socraticMode,
                            onChanged: aiState.isLoading
                                ? null
                                : aiCtrl.toggleSocraticMode,
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.bar_chart_rounded,
                              color: aiState.jeeNetScore < 0
                                  ? Colors.redAccent
                                  : tokens.accent,
                            ),
                            title: Text(
                              'Score: $scorePrefix${aiState.jeeNetScore}',
                            ),
                            subtitle: Text(
                              '${aiState.jeeCorrectCount} correct • '
                              '${aiState.jeeWrongCount} incorrect',
                            ),
                            trailing: TextButton(
                              onPressed: aiState.isLoading
                                  ? null
                                  : aiCtrl.resetJeeScore,
                              child: const Text('Reset'),
                            ),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.push_pin_outlined),
                            title: Text(
                              'Pinned notes (${aiState.pinnedNotes.length})',
                            ),
                            onTap: () => _openPinnedNotesDialog(tokens),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.person_outline_rounded),
                            title: const Text('Student profile & Groq key'),
                            onTap: () => _openProfileDialog(tokens),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.delete_sweep_outlined),
                            title: const Text('Clear chat history'),
                            enabled: !aiState.isLoading,
                            onTap: () {
                              aiCtrl.clearChatHistory();
                              Navigator.of(context).pop();
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Subject',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: chipSubjects.map((subject) {
                              return ChoiceChip(
                                label: Text(subject),
                                selected: _activeSubject == subject,
                                onSelected: aiState.isLoading
                                    ? null
                                    : (selected) {
                                        if (selected) {
                                          setState(
                                            () => _activeSubject = subject,
                                          );
                                          setSheetState(() {});
                                        }
                                      },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCompactAndroidMentorHeader({
    required BuildContext context,
    required String activeSubject,
    required String activeMode,
    required bool socraticOn,
    required int score,
    required bool isLoading,
    required VoidCallback onOpenControlsSheet,
    required VoidCallback onClearChat,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final pillBg = isDark ? const Color(0xFF1E1E24) : Colors.white;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onOpenControlsSheet,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: cs.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$activeSubject • $activeMode'
                        '${socraticOn ? ' • Socratic' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      'Score $score',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            visualDensity: VisualDensity.compact,
            tooltip: 'Reset drill session',
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            onPressed: isLoading ? null : onClearChat,
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedText(String raw, Color baseColor) {
    final spans = <TextSpan>[];
    final parts = raw.split('**');
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      spans.add(
        TextSpan(
          text: parts[i],
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: baseColor,
            fontWeight: i.isOdd ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      );
    }
    return SelectableText.rich(TextSpan(children: spans));
  }

  Widget _buildGradeBanner(PlatformTokens tokens, JeeGradeResult grade) {
    final isCorrect = grade.marksDelta > 0;
    final isWrong = grade.marksDelta < 0;
    final Color color = isCorrect
        ? Colors.greenAccent
        : (isWrong ? Colors.redAccent : tokens.accentSecondary);
    final String badgeText = isCorrect
        ? '+4 CORRECT'
        : (isWrong ? '-1 NEGATIVE' : '0 SKIPPED');

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  grade.topic,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                if (grade.fix.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    grade.fix,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                if (grade.loggedToMistakes) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Logged automatically to Mistake Notebook',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final topClearance = tokens.isOneUi
        ? MediaQuery.paddingOf(context).top + 60.0
        : 0.0;
    final bottomClearance = keyboardOpen
        ? 8.0
        : OneUi85Scaffold.bottomBarClearance(context);
    final aiState = ref.watch(aiCoachProvider);
    final aiCtrl = ref.read(aiCoachProvider.notifier);
    final subjects = ref.watch(subjectsProvider);
    final chipSubjects = ['General', ...subjects];
    if (!chipSubjects.contains(_activeSubject)) {
      _activeSubject = 'General';
    }

    final scorePrefix = aiState.jeeNetScore > 0 ? '+' : '';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: Padding(
          padding: tokens.isAndroid
              ? EdgeInsets.only(top: topClearance, bottom: bottomClearance)
              : const EdgeInsets.all(14),
          child: Padding(
            padding: tokens.isOneUi
                ? const EdgeInsets.symmetric(horizontal: 14)
                : EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tokens.isAndroid)
                  _buildCompactAndroidMentorHeader(
                    context: context,
                    activeSubject: _activeSubject,
                    activeMode: aiState.mentorMode.label,
                    socraticOn: aiState.socraticMode,
                    score: aiState.jeeNetScore,
                    isLoading: aiState.isLoading,
                    onOpenControlsSheet: () =>
                        _openAndroidControlsSheet(tokens),
                    onClearChat: aiCtrl.clearChatHistory,
                  )
                else
                  AdaptiveCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 18,
                                  color: tokens.accent,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'AI Mentor',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surfaceElevated,
                                borderRadius: BorderRadius.circular(
                                  tokens.controlRadius,
                                ),
                                border: Border.all(color: tokens.borderColor),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<MentorMode>(
                                  value: aiState.mentorMode,
                                  isDense: true,
                                  dropdownColor: tokens.surfaceElevated,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.accent,
                                  ),
                                  items: MentorMode.values.map((m) {
                                    return DropdownMenuItem(
                                      value: m,
                                      child: Text('Mode: ${m.label}'),
                                    );
                                  }).toList(),
                                  onChanged: (mode) {
                                    if (mode != null) {
                                      aiCtrl.setMentorMode(mode);
                                    }
                                  },
                                ),
                              ),
                            ),
                            FilterChip(
                              avatar: Icon(
                                Icons.gavel_rounded,
                                size: 15,
                                color: aiState.jeeStrictGrading
                                    ? Colors.redAccent
                                    : tokens.textSecondary,
                              ),
                              label: Text(
                                aiState.jeeStrictGrading
                                    ? 'JEE +4/-1: ON'
                                    : 'JEE +4/-1: OFF',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              visualDensity: VisualDensity.compact,
                              selected: aiState.jeeStrictGrading,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.chipRadius,
                                ),
                              ),
                              onSelected: aiCtrl.toggleJeeStrictGrading,
                            ),
                            FilterChip(
                              avatar: Icon(
                                Icons.psychology_alt_outlined,
                                size: 15,
                                color: aiState.socraticMode
                                    ? tokens.accent
                                    : tokens.textSecondary,
                              ),
                              label: Text(
                                aiState.socraticMode
                                    ? 'Socratic: ON'
                                    : 'Socratic: OFF',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              visualDensity: VisualDensity.compact,
                              selected: aiState.socraticMode,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.chipRadius,
                                ),
                              ),
                              onSelected: aiCtrl.toggleSocraticMode,
                            ),
                            Tooltip(
                              message: 'Click to reset JEE Drill Score',
                              child: InkWell(
                                onTap: aiCtrl.resetJeeScore,
                                borderRadius: BorderRadius.circular(
                                  tokens.chipRadius,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(
                                      tokens.chipRadius,
                                    ),
                                    border: Border.all(
                                      color: tokens.borderColor,
                                    ),
                                  ),
                                  child: Text(
                                    'Score: $scorePrefix${aiState.jeeNetScore} (${aiState.jeeCorrectCount}✓ ${aiState.jeeWrongCount}✗)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: aiState.jeeNetScore < 0
                                          ? Colors.redAccent
                                          : tokens.accent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            AdaptiveButton(
                              label: 'Pins (${aiState.pinnedNotes.length})',
                              icon: Icons.push_pin_outlined,
                              compact: true,
                              variant: AdaptiveButtonVariant.secondary,
                              onPressed: () => _openPinnedNotesDialog(tokens),
                            ),
                            AdaptiveIconButton(
                              icon: Icons.person_outline_rounded,
                              size: 30,
                              tooltip: 'Student Profile & Groq Key',
                              onPressed: () => _openProfileDialog(tokens),
                            ),
                            AdaptiveIconButton(
                              icon: Icons.delete_sweep_outlined,
                              size: 30,
                              tooltip: 'Clear Chat History',
                              onPressed: aiState.isLoading
                                  ? null
                                  : aiCtrl.clearChatHistory,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: chipSubjects.map((subj) {
                              final selected = _activeSubject == subj;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    subj,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  selected: selected,
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      tokens.chipRadius,
                                    ),
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _activeSubject = subj),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: tokens.isAndroid ? 6 : 12),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollCtrl,
                    physics: tokens.scrollPhysics,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount:
                        aiState.messages.length + (aiState.isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == aiState.messages.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Thinking (${aiState.mentorMode.label})...',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final msg = aiState.messages[index];
                      final isUser = msg.role == 'user';
                      final isPinned =
                          !isUser &&
                          aiState.pinnedNotes.any((n) => n.text == msg.text);

                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AdaptiveCard(
                              backgroundColor: isUser
                                  ? tokens.accent.withValues(alpha: 0.14)
                                  : tokens.surfaceBg,
                              borderColor: isUser
                                  ? tokens.accent.withValues(alpha: 0.35)
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          isUser
                                              ? 'You • ${msg.subject}'
                                              : 'Mentor • ${msg.subject}',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isUser
                                                ? tokens.accent
                                                : tokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (!isUser) ...[
                                        const Spacer(),
                                        AdaptiveIconButton(
                                          icon: Icons.copy_rounded,
                                          size: 24,
                                          framed: false,
                                          color: tokens.textSecondary,
                                          tooltip: 'Copy Reply',
                                          onPressed: () {
                                            Clipboard.setData(
                                              ClipboardData(text: msg.text),
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Copied to clipboard',
                                                ),
                                                duration: Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                        ),
                                        AdaptiveIconButton(
                                          icon: isPinned
                                              ? Icons.push_pin_rounded
                                              : Icons.push_pin_outlined,
                                          size: 24,
                                          framed: false,
                                          color: isPinned
                                              ? tokens.accent
                                              : tokens.textSecondary,
                                          tooltip: isPinned
                                              ? 'Pinned'
                                              : 'Pin to Notes',
                                          onPressed: () {
                                            aiCtrl.pinNote(
                                              msg.subject,
                                              msg.text,
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (msg.imageName != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.image_outlined,
                                            size: 14,
                                            color: tokens.accent,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              msg.imageName!,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: tokens.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 5),
                                  _buildFormattedText(
                                    msg.text,
                                    tokens.textPrimary,
                                  ),
                                  if (msg.jeeGrade != null)
                                    _buildGradeBanner(tokens, msg.jeeGrade!),
                                  if (msg.flashcards.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    ...msg.flashcards.asMap().entries.map((
                                      entry,
                                    ) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: _InteractiveFlashcard(
                                          index: entry.key + 1,
                                          card: entry.value,
                                        ),
                                      );
                                    }),
                                  ],
                                  if (msg.suggestedBlock != null &&
                                      widget.onApplyStudyBlock != null) ...[
                                    const SizedBox(height: 10),
                                    AdaptiveButton(
                                      label:
                                          'Apply to Focus Studio (${msg.suggestedBlock!.subject} • ${msg.suggestedBlock!.durationMinutes}m)',
                                      icon: Icons.play_circle_outline_rounded,
                                      compact: true,
                                      variant: AdaptiveButtonVariant.primary,
                                      onPressed: () =>
                                          widget.onApplyStudyBlock!(
                                            msg.suggestedBlock!.subject,
                                            msg.suggestedBlock!.durationMinutes,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_pendingImageName != null) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                        border: Border.all(
                          color: tokens.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.image_rounded,
                            size: 15,
                            color: tokens.accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _pendingImageName!,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: _clearPendingImage,
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    children: [
                      ActionChip(
                        avatar: const Icon(
                          Icons.local_fire_department_rounded,
                          size: 15,
                        ),
                        label: const Text('JEE Problem'),
                        visualDensity: VisualDensity.compact,
                        onPressed: aiState.isLoading
                            ? null
                            : () => _runQuickPrompt(
                                () => aiCtrl.generateJeeProblem(
                                  currentSubject: _activeSubject,
                                ),
                              ),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.calendar_view_day_rounded,
                          size: 15,
                        ),
                        label: const Text('Plan Next 3 Blocks'),
                        visualDensity: VisualDensity.compact,
                        onPressed: aiState.isLoading
                            ? null
                            : () => _runQuickPrompt(
                                () => aiCtrl.generateInterleavingPlan(
                                  currentSubject: _activeSubject,
                                ),
                              ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.style_outlined, size: 15),
                        label: const Text('Trap Flashcards'),
                        visualDensity: VisualDensity.compact,
                        onPressed: aiState.isLoading
                            ? null
                            : () => _runQuickPrompt(
                                () => aiCtrl.generateFlashcardDrill(
                                  currentSubject: _activeSubject,
                                ),
                              ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.functions_rounded, size: 15),
                        label: const Text('Formula Sheet'),
                        visualDensity: VisualDensity.compact,
                        onPressed: aiState.isLoading
                            ? null
                            : () => _runQuickPrompt(
                                () => aiCtrl.generateFormulaSheet(
                                  currentSubject: _activeSubject,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                AdaptiveCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      if (!kIsWeb) ...[
                        AdaptiveIconButton(
                          icon: Icons.add_photo_alternate_outlined,
                          size: 34,
                          framed: false,
                          color: _pendingImageName != null
                              ? tokens.accent
                              : tokens.textSecondary,
                          tooltip: 'Attach Problem Screenshot',
                          onPressed: aiState.isLoading ? null : _pickScreenshot,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          enabled: !aiState.isLoading,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: _pendingImageName != null
                                ? 'Add a question about this screenshot (or hit Send)...'
                                : 'Submit your attempt or doubt in $_activeSubject (${aiState.mentorMode.label})...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AdaptiveIconButton(
                        icon: Icons.send_rounded,
                        size: 34,
                        color: tokens.accent,
                        tooltip: 'Send',
                        onPressed: aiState.isLoading ? null : _sendMessage,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveFlashcard extends StatefulWidget {
  final int index;
  final FlashcardItem card;

  const _InteractiveFlashcard({required this.index, required this.card});

  @override
  State<_InteractiveFlashcard> createState() => _InteractiveFlashcardState();
}

class _InteractiveFlashcardState extends State<_InteractiveFlashcard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = PlatformTokens.of(context);

    return AdaptiveCard(
      elevated: true,
      borderColor: _revealed
          ? tokens.accent.withValues(alpha: 0.45)
          : tokens.borderColor,
      padding: const EdgeInsets.all(12),
      onTap: () => setState(() => _revealed = !_revealed),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TRAP CARD ${widget.index}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: tokens.accent,
                ),
              ),
              const Spacer(),
              Text(
                _revealed ? 'Tap to hide' : 'Tap to reveal trap & answer',
                style: TextStyle(fontSize: 10.5, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.card.question,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          if (_revealed) ...[
            Divider(height: 16, color: tokens.borderColor),
            Text(
              widget.card.answer,
              style: TextStyle(fontSize: 13, height: 1.4, color: tokens.accent),
            ),
          ],
        ],
      ),
    );
  }
}
