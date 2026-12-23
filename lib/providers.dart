import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'models.dart';

const String kSelfHostedApiUrl =
    'https://neuroflow-ai-coach.mohantypratyush37.workers.dev/';

const String kDeveloperFeedbackEmail = 'mohantypratyush37@gmail.com';

const String kBuiltInGroqKey = String.fromEnvironment(
  'GROQ_API_KEY',
  defaultValue: '',
);

final syncStatusProvider =
    StateProvider<String>((ref) => 'Offline (Local Hive)');

final studyLogsProvider =
    StateNotifierProvider<StudyLogNotifier, List<StudyBlockLog>>((ref) {
  return StudyLogNotifier(ref);
});

class StudyLogNotifier extends StateNotifier<List<StudyBlockLog>> {
  final Ref ref;
  StudyLogNotifier(this.ref) : super([]) {
    _loadLocalLogs();
  }

  final Box _box = Hive.box('study_logs_box');

  void _loadLocalLogs() {
    final data = _box.values
        .whereType()
        .map((e) => StudyBlockLog.fromMap(e))
        .toList();
    data.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    state = data;
  }

  void reloadLocalLogs() {
    _loadLocalLogs();
  }

  Future<void> addLog(StudyBlockLog log) async {
    await _box.put(log.id, log.toMap());
    state = [log, ...state];
  }

  Future<void> deleteLog(String id) async {
    await _box.delete(id);
    state = state.where((log) => log.id != id).toList();
  }

  Future<bool> submitFeedbackToCloud({
    required String sender,
    required String category,
    required int rating,
    required String message,
  }) async {
    try {
      final res = await http.post(
        Uri.parse(kSelfHostedApiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'submit_feedback',
          'sender': sender.trim().isEmpty ? 'Anonymous User' : sender.trim(),
          'category': category,
          'rating': rating,
          'message': message.trim(),
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['ok'] == true;
      }
    } catch (_) {}
    return false;
  }

  Future<List<FeedbackItem>> fetchFeedbackInbox(String adminPin) async {
    final res = await http.post(
      Uri.parse(kSelfHostedApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'action': 'get_feedback',
        'adminPin': adminPin.trim(),
      }),
    );

    final data = jsonDecode(res.body);
    if (res.statusCode == 200) {
      final rawList = data['feedbacks'];
      if (rawList is List) {
        return rawList
            .whereType()
            .map((m) => FeedbackItem.fromMap(m))
            .toList();
      }
      return <FeedbackItem>[];
    } else {
      throw Exception(data['error']?.toString() ?? 'Invalid Creator PIN');
    }
  }
}

final subjectsProvider =
    StateNotifierProvider<SubjectsNotifier, List<String>>((ref) {
  return SubjectsNotifier();
});

class SubjectsNotifier extends StateNotifier<List<String>> {
  SubjectsNotifier()
      : super(['Physics', 'Mathematics', 'Chemistry', 'Biology', 'Python / AI']) {
    _loadSubjects();
  }

  final Box _settingsBox = Hive.box('settings_box');

  void _loadSubjects() {
    final saved = _settingsBox.get('custom_subjects');
    if (saved != null && saved is List && saved.isNotEmpty) {
      state = saved.map((e) => e.toString()).toList();
    }
  }

  Future<void> addSubject(String newSubject) async {
    final trimmed = newSubject.trim();
    if (trimmed.isEmpty || state.contains(trimmed)) return;
    final updated = [...state, trimmed];
    await _settingsBox.put('custom_subjects', updated);
    state = updated;
  }

  Future<void> setSubjects(List<String> newSubjects) async {
    final cleaned = newSubjects
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (cleaned.isEmpty) return;
    await _settingsBox.put('custom_subjects', cleaned);
    state = cleaned;
  }
}

class MusicSettings {
  final String spotifyUrl;
  final String ytMusicUrl;

  MusicSettings({required this.spotifyUrl, required this.ytMusicUrl});
}

final musicSettingsProvider =
    StateNotifierProvider<MusicSettingsNotifier, MusicSettings>((ref) {
  return MusicSettingsNotifier();
});

class MusicSettingsNotifier extends StateNotifier<MusicSettings> {
  final Box _settingsBox = Hive.box('settings_box');

  MusicSettingsNotifier()
      : super(
          MusicSettings(
            spotifyUrl:
                'https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ',
            ytMusicUrl:
                'https://music.youtube.com/search?q=deep+focus+instrumental+study',
          ),
        ) {
    _load();
  }

  void _load() {
    final sp = _settingsBox.get('spotify_url') as String?;
    final yt = _settingsBox.get('yt_music_url') as String?;
    state = MusicSettings(
      spotifyUrl: (sp != null && sp.isNotEmpty) ? sp : state.spotifyUrl,
      ytMusicUrl: (yt != null && yt.isNotEmpty) ? yt : state.ytMusicUrl,
    );
  }

  Future<void> updateUrls(String spotify, String ytMusic) async {
    final spTrimmed = spotify.trim();
    final ytTrimmed = ytMusic.trim();
    await _settingsBox.put('spotify_url', spTrimmed);
    await _settingsBox.put('yt_music_url', ytTrimmed);
    state = MusicSettings(spotifyUrl: spTrimmed, ytMusicUrl: ytTrimmed);
  }
}

enum MentorMode {
  jeeAdvanced(
    'JEE Advanced',
    'Brutal JEE Advanced rank-booster mentor. Zero spoon-feeding, zero polite fluff. Demand multi-concept integration, boundary/limiting cases, sign/unit traps, and rigorous derivations. Never ask trivial textbook definitions.',
  ),
  examOriented(
    'JEE Mains / Exam',
    'High-yield JEE Mains & competitive exam coach. Focus on PYQ patterns, fast elimination shortcuts, common exam traps, and time-saving heuristics.',
  ),
  deepDive(
    'Deep Dive',
    'First-principles derivations, non-obvious edge cases, and rigorous mathematical/physical proofs.',
  ),
  feynman(
    'Feynman',
    'Strip away jargon and explain the core physical/mathematical intuition so clearly the student can derive it from scratch.',
  ),
  casual(
    'Casual',
    'Friendly, conversational explanations with everyday analogies for low-energy recovery blocks.',
  );

  final String label;
  final String instruction;
  const MentorMode(this.label, this.instruction);

  static MentorMode fromName(String? name) {
    return MentorMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => MentorMode.jeeAdvanced,
    );
  }
}

class PinnedNote {
  final String id;
  final String subject;
  final String text;
  final DateTime timestamp;

  const PinnedNote({
    required this.id,
    required this.subject,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'subject': subject,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
      };

  factory PinnedNote.fromMap(Map<dynamic, dynamic> map) {
    return PinnedNote(
      id: map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      subject: map['subject']?.toString() ?? 'General',
      text: map['text']?.toString() ?? '',
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class MistakeEntry {
  final String id;
  final String subject;
  final String topic;
  final String trap;
  final String fix;
  final int marksDelta; // -1 (wrong) or 0 (skipped/gap)
  final DateTime timestamp;
  final bool mastered;

  const MistakeEntry({
    required this.id,
    required this.subject,
    required this.topic,
    required this.trap,
    required this.fix,
    required this.marksDelta,
    required this.timestamp,
    this.mastered = false,
  });

  MistakeEntry copyWith({bool? mastered}) {
    return MistakeEntry(
      id: id,
      subject: subject,
      topic: topic,
      trap: trap,
      fix: fix,
      marksDelta: marksDelta,
      timestamp: timestamp,
      mastered: mastered ?? this.mastered,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'subject': subject,
        'topic': topic,
        'trap': trap,
        'fix': fix,
        'marksDelta': marksDelta,
        'timestamp': timestamp.toIso8601String(),
        'mastered': mastered,
      };

  factory MistakeEntry.fromMap(Map<dynamic, dynamic> map) {
    return MistakeEntry(
      id: map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      subject: map['subject']?.toString() ?? 'General',
      topic: map['topic']?.toString() ?? 'Concept Gap',
      trap: map['trap']?.toString() ?? '',
      fix: map['fix']?.toString() ?? '',
      marksDelta: (map['marksDelta'] as num?)?.toInt() ?? -1,
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      mastered: map['mastered'] == true,
    );
  }
}

class JeeGradeResult {
  final int marksDelta; // +4, -1, or 0
  final String topic;
  final String trap;
  final String fix;
  final bool loggedToMistakes;

  const JeeGradeResult({
    required this.marksDelta,
    required this.topic,
    required this.trap,
    required this.fix,
    this.loggedToMistakes = false,
  });

  Map<String, dynamic> toMap() => {
        'marksDelta': marksDelta,
        'topic': topic,
        'trap': trap,
        'fix': fix,
        'loggedToMistakes': loggedToMistakes,
      };

  factory JeeGradeResult.fromMap(Map<dynamic, dynamic> map) {
    return JeeGradeResult(
      marksDelta: (map['marksDelta'] as num?)?.toInt() ?? 0,
      topic: map['topic']?.toString() ?? '',
      trap: map['trap']?.toString() ?? '',
      fix: map['fix']?.toString() ?? '',
      loggedToMistakes: map['loggedToMistakes'] == true,
    );
  }
}

class StudyActionSuggestion {
  final String subject;
  final int durationMinutes;

  const StudyActionSuggestion({
    required this.subject,
    required this.durationMinutes,
  });

  Map<String, dynamic> toMap() => {
        'subject': subject,
        'durationMinutes': durationMinutes,
      };

  factory StudyActionSuggestion.fromMap(Map<dynamic, dynamic> map) {
    return StudyActionSuggestion(
      subject: map['subject']?.toString() ?? 'Physics',
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 75,
    );
  }
}

class FlashcardItem {
  final String question;
  final String answer;

  const FlashcardItem({required this.question, required this.answer});

  Map<String, dynamic> toMap() => {'question': question, 'answer': answer};

  factory FlashcardItem.fromMap(Map<dynamic, dynamic> map) {
    return FlashcardItem(
      question: map['question']?.toString() ?? '',
      answer: map['answer']?.toString() ?? '',
    );
  }
}

class AiChatMessage {
  final String role;
  final String text;
  final String subject;
  final DateTime timestamp;
  final String? imageName;
  final StudyActionSuggestion? suggestedBlock;
  final List<FlashcardItem> flashcards;
  final JeeGradeResult? jeeGrade;

  AiChatMessage({
    required this.role,
    required this.text,
    required this.subject,
    required this.timestamp,
    this.imageName,
    this.suggestedBlock,
    this.flashcards = const [],
    this.jeeGrade,
  });

  Map<String, dynamic> toMap() => {
        'role': role,
        'text': text,
        'subject': subject,
        'timestamp': timestamp.toIso8601String(),
        if (imageName != null) 'imageName': imageName,
        if (suggestedBlock != null) 'suggestedBlock': suggestedBlock!.toMap(),
        if (flashcards.isNotEmpty)
          'flashcards': flashcards.map((f) => f.toMap()).toList(),
        if (jeeGrade != null) 'jeeGrade': jeeGrade!.toMap(),
      };

  factory AiChatMessage.fromMap(Map<dynamic, dynamic> map) {
    final rawBlock = map['suggestedBlock'];
    final rawCards = map['flashcards'];
    final rawGrade = map['jeeGrade'];
    return AiChatMessage(
      role: map['role']?.toString() ?? 'assistant',
      text: map['text']?.toString() ?? '',
      subject: map['subject']?.toString() ?? 'General',
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      imageName: map['imageName']?.toString(),
      suggestedBlock:
          rawBlock is Map ? StudyActionSuggestion.fromMap(rawBlock) : null,
      flashcards: rawCards is List
          ? rawCards
              .whereType()
              .map((c) => FlashcardItem.fromMap(c))
              .toList()
          : const [],
      jeeGrade: rawGrade is Map ? JeeGradeResult.fromMap(rawGrade) : null,
    );
  }
}

class AiCoachState {
  final bool isLoading;
  final List<AiChatMessage> messages;
  final String userProfileGoal;
  final MentorMode mentorMode;
  final bool socraticMode;
  final bool jeeStrictGrading;
  final int jeeNetScore;
  final int jeeCorrectCount;
  final int jeeWrongCount;
  final List<PinnedNote> pinnedNotes;
  final List<MistakeEntry> mistakeNotebook;

  AiCoachState({
    this.isLoading = false,
    this.messages = const [],
    this.userProfileGoal = '',
    this.mentorMode = MentorMode.jeeAdvanced,
    this.socraticMode = false,
    this.jeeStrictGrading = true,
    this.jeeNetScore = 0,
    this.jeeCorrectCount = 0,
    this.jeeWrongCount = 0,
    this.pinnedNotes = const [],
    this.mistakeNotebook = const [],
  });

  AiCoachState copyWith({
    bool? isLoading,
    List<AiChatMessage>? messages,
    String? userProfileGoal,
    MentorMode? mentorMode,
    bool? socraticMode,
    bool? jeeStrictGrading,
    int? jeeNetScore,
    int? jeeCorrectCount,
    int? jeeWrongCount,
    List<PinnedNote>? pinnedNotes,
    List<MistakeEntry>? mistakeNotebook,
  }) {
    return AiCoachState(
      isLoading: isLoading ?? this.isLoading,
      messages: messages ?? this.messages,
      userProfileGoal: userProfileGoal ?? this.userProfileGoal,
      mentorMode: mentorMode ?? this.mentorMode,
      socraticMode: socraticMode ?? this.socraticMode,
      jeeStrictGrading: jeeStrictGrading ?? this.jeeStrictGrading,
      jeeNetScore: jeeNetScore ?? this.jeeNetScore,
      jeeCorrectCount: jeeCorrectCount ?? this.jeeCorrectCount,
      jeeWrongCount: jeeWrongCount ?? this.jeeWrongCount,
      pinnedNotes: pinnedNotes ?? this.pinnedNotes,
      mistakeNotebook: mistakeNotebook ?? this.mistakeNotebook,
    );
  }
}

final aiCoachProvider =
    StateNotifierProvider<AiCoachNotifier, AiCoachState>((ref) {
  return AiCoachNotifier(ref);
});

enum _GroqTaskRoute { vision, heavyReasoning, fastUtility }

class AiCoachNotifier extends StateNotifier<AiCoachState> {
  final Ref ref;
  final Box _settingsBox = Hive.box('settings_box');

  AiCoachNotifier(this.ref) : super(AiCoachState()) {
    _loadSavedChatAndProfile();
  }

  void _loadSavedChatAndProfile() {
    final savedGoal = _settingsBox.get(
      'user_profile_goal',
      defaultValue:
          'Class 11 PCM student preparing for JEE Mains & Advanced and Digital SAT. Prefers high-rigor multi-concept problems, clean Unicode math, and zero fluff.',
    ) as String;

    final savedMode = MentorMode.fromName(
      _settingsBox.get('mentor_mode') as String?,
    );
    final savedSocratic =
        _settingsBox.get('mentor_socratic_mode', defaultValue: false) == true;
    final savedGrading =
        _settingsBox.get('mentor_jee_grading', defaultValue: true) == true;
    final savedScore =
        (_settingsBox.get('jee_net_score', defaultValue: 0) as num).toInt();
    final savedCorrect =
        (_settingsBox.get('jee_correct_count', defaultValue: 0) as num).toInt();
    final savedWrong =
        (_settingsBox.get('jee_wrong_count', defaultValue: 0) as num).toInt();

    final rawPins = _settingsBox.get('ai_pinned_notes');
    final loadedPins = rawPins is List
        ? rawPins.whereType().map((m) => PinnedNote.fromMap(m)).toList()
        : <PinnedNote>[];

    final rawMistakes = _settingsBox.get('jee_mistake_notebook');
    final loadedMistakes = rawMistakes is List
        ? rawMistakes
            .whereType()
            .map((m) => MistakeEntry.fromMap(m))
            .toList()
        : <MistakeEntry>[];

    final rawMessages = _settingsBox.get('ai_chat_history');
    List<AiChatMessage> loadedMessages = [];

    if (rawMessages is List && rawMessages.isNotEmpty) {
      loadedMessages = rawMessages
          .whereType()
          .map((m) => AiChatMessage.fromMap(m))
          .toList();
    } else {
      loadedMessages = [
        AiChatMessage(
          role: 'assistant',
          subject: 'Groq AI Mentor',
          timestamp: DateTime.now(),
          text:
              '🔥 **NeuroTrack JEE Mentor v2.0 Ready.**\n'
              '• **JEE Advanced Mode** & **`+4 / -1` Strict Grading** are active.\n'
              '• Tap **JEE Problem** to face a multi-concept trap, submit your working, and any `-1` or `0` attempt is automatically saved to your **Mistake Notebook** tab.',
        ),
      ];
    }

    state = AiCoachState(
      isLoading: false,
      messages: loadedMessages,
      userProfileGoal: savedGoal,
      mentorMode: savedMode,
      socraticMode: savedSocratic,
      jeeStrictGrading: savedGrading,
      jeeNetScore: savedScore,
      jeeCorrectCount: savedCorrect,
      jeeWrongCount: savedWrong,
      pinnedNotes: loadedPins,
      mistakeNotebook: loadedMistakes,
    );
  }

  String get groqApiKey {
    final userSavedKey = _cleanKey(
      _settingsBox.get('groq_api_key', defaultValue: '') as String,
    );
    if (userSavedKey.isNotEmpty) return userSavedKey;
    return _cleanKey(kBuiltInGroqKey);
  }

  String _cleanKey(String raw) {
    return raw.replaceAll(RegExp(r'[\s"' "'" r']'), '');
  }

  Future<void> saveGroqApiKey(String key) async {
    final cleaned = _cleanKey(key);
    await _settingsBox.put('groq_api_key', cleaned);
  }

  Future<void> saveUserProfileGoal(String newGoal) async {
    final trimmed = newGoal.trim();
    await _settingsBox.put('user_profile_goal', trimmed);
    state = state.copyWith(userProfileGoal: trimmed);
  }

  Future<void> setMentorMode(MentorMode mode) async {
    await _settingsBox.put('mentor_mode', mode.name);
    state = state.copyWith(mentorMode: mode);
  }

  Future<void> toggleSocraticMode(bool enabled) async {
    await _settingsBox.put('mentor_socratic_mode', enabled);
    state = state.copyWith(socraticMode: enabled);
  }

  Future<void> toggleJeeStrictGrading(bool enabled) async {
    await _settingsBox.put('mentor_jee_grading', enabled);
    state = state.copyWith(jeeStrictGrading: enabled);
  }

  Future<void> resetJeeScore() async {
    await _settingsBox.put('jee_net_score', 0);
    await _settingsBox.put('jee_correct_count', 0);
    await _settingsBox.put('jee_wrong_count', 0);
    state = state.copyWith(
      jeeNetScore: 0,
      jeeCorrectCount: 0,
      jeeWrongCount: 0,
    );
  }

  Future<void> addManualMistake({
    required String subject,
    required String topic,
    required String trap,
    required String fix,
    int marksDelta = -1,
  }) async {
    final entry = MistakeEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      subject: subject.trim().isEmpty ? 'General' : subject.trim(),
      topic: topic.trim().isEmpty ? 'Concept Trap' : topic.trim(),
      trap: trap.trim(),
      fix: fix.trim(),
      marksDelta: marksDelta,
      timestamp: DateTime.now(),
    );
    final updated = [entry, ...state.mistakeNotebook];
    await _settingsBox.put(
      'jee_mistake_notebook',
      updated.map((m) => m.toMap()).toList(),
    );
    state = state.copyWith(mistakeNotebook: updated);
  }

  Future<void> toggleMistakeMastered(String id) async {
    final updated = state.mistakeNotebook
        .map((m) => m.id == id ? m.copyWith(mastered: !m.mastered) : m)
        .toList();
    await _settingsBox.put(
      'jee_mistake_notebook',
      updated.map((m) => m.toMap()).toList(),
    );
    state = state.copyWith(mistakeNotebook: updated);
  }

  Future<void> deleteMistake(String id) async {
    final updated = state.mistakeNotebook.where((m) => m.id != id).toList();
    await _settingsBox.put(
      'jee_mistake_notebook',
      updated.map((m) => m.toMap()).toList(),
    );
    state = state.copyWith(mistakeNotebook: updated);
  }

  Future<void> pinNote(String subject, String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;
    if (state.pinnedNotes.any((n) => n.text == cleanText)) return;
    final note = PinnedNote(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      subject: subject,
      text: cleanText,
      timestamp: DateTime.now(),
    );
    final updated = [note, ...state.pinnedNotes];
    await _settingsBox.put(
      'ai_pinned_notes',
      updated.map((n) => n.toMap()).toList(),
    );
    state = state.copyWith(pinnedNotes: updated);
  }

  Future<void> deletePinnedNote(String id) async {
    final updated = state.pinnedNotes.where((n) => n.id != id).toList();
    await _settingsBox.put(
      'ai_pinned_notes',
      updated.map((n) => n.toMap()).toList(),
    );
    state = state.copyWith(pinnedNotes: updated);
  }

  Future<void> clearChatHistory() async {
    final welcome = AiChatMessage(
      role: 'assistant',
      subject: 'Groq AI Mentor',
      timestamp: DateTime.now(),
      text:
          '✨ **Fresh drill session.** Pick your subject, hit **JEE Problem**, and submit your attempt for `+4 / -1` grading.',
    );
    await _settingsBox.put('ai_chat_history', [welcome.toMap()]);
    state = state.copyWith(isLoading: false, messages: [welcome]);
  }

  String _prettifyMathAndFormatting(String raw) {
    String out = raw;
    out = out.replaceAll(r'\(', '').replaceAll(r'\)', '');
    out = out.replaceAll(r'\[', '').replaceAll(r'\]', '');
    out = out.replaceAll(r'$$', '');

    out = out.replaceAll(r'\frac12', '½').replaceAll(r'\frac{1}{2}', '½');
    out = out.replaceAll(r'\frac13', '⅓').replaceAll(r'\frac{1}{3}', '⅓');
    out = out.replaceAll(r'\frac14', '¼').replaceAll(r'\frac{1}{4}', '¼');
    out = out.replaceAllMapped(
      RegExp(r'\\frac\{([^}]+)\}\{([^}]+)\}'),
      (m) => '(${m.group(1)})/(${m.group(2)})',
    );

    const replacements = {
      r'\theta': 'θ',
      r'\alpha': 'α',
      r'\beta': 'β',
      r'\gamma': 'γ',
      r'\delta': 'Δ',
      r'\Delta': 'Δ',
      r'\pi': 'π',
      r'\omega': 'ω',
      r'\Omega': 'Ω',
      r'\mu': 'μ',
      r'\lambda': 'λ',
      r'\sigma': 'σ',
      r'\tau': 'τ',
      r'\phi': 'φ',
      r'\infty': '∞',
      r'\approx': '≈',
      r'\neq': '≠',
      r'\leq': '≤',
      r'\geq': '≥',
      r'\times': '×',
      r'\cdot': '·',
      r'\pm': '±',
      r'\rightarrow': '→',
      r'\Rightarrow': '⇒',
      r'\sqrt': '√',
      r'\cos': 'cos',
      r'\sin': 'sin',
      r'\tan': 'tan',
      r'\log': 'log',
      r'\ln': 'ln',
      '^2': '²',
      '^3': '³',
      '_0': '₀',
      '_1': '₁',
      '_2': '₂',
    };
    replacements.forEach((latex, unicode) {
      out = out.replaceAll(latex, unicode);
    });

    out = out.replaceAllMapped(
      RegExp(r'\{([a-zA-Z0-9²³]+)\}'),
      (m) => m.group(1)!,
    );
    return out.trim();
  }

  StudyActionSuggestion? _extractStudyBlock(String text) {
    final match = RegExp(
      r'\[APPLY_BLOCK:\s*([^|\]]+?)\s*\|\s*(\d{2,3})\s*\]',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final subj = match.group(1)!.trim();
    final mins = int.tryParse(match.group(2)!.trim()) ?? 75;
    return StudyActionSuggestion(
      subject: subj,
      durationMinutes: mins.clamp(15, 120),
    );
  }

  List<FlashcardItem> _extractFlashcards(String text) {
    final cards = <FlashcardItem>[];
    final matches = RegExp(
      r'\[CARD\]\s*Q:\s*(.*?)\s*\|\s*A:\s*(.*?)\s*\[/CARD\]',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(text);
    for (final m in matches) {
      final q = m.group(1)?.trim() ?? '';
      final a = m.group(2)?.trim() ?? '';
      if (q.isNotEmpty && a.isNotEmpty) {
        cards.add(FlashcardItem(question: q, answer: a));
      }
    }
    return cards;
  }

  JeeGradeResult? _extractJeeGrade(String text) {
    final match = RegExp(
      r'\[JEE_GRADE:\s*([+-]?\d+)\s*\|\s*([^|\]]+?)\s*\|\s*([^|\]]+?)\s*\|\s*([^\]]+?)\s*\]',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final rawMarks = int.tryParse(match.group(1)!.trim()) ?? 0;
    final marks = rawMarks > 0 ? 4 : (rawMarks < 0 ? -1 : 0);
    return JeeGradeResult(
      marksDelta: marks,
      topic: match.group(2)!.trim(),
      trap: match.group(3)!.trim(),
      fix: match.group(4)!.trim(),
      loggedToMistakes: marks <= 0,
    );
  }

  String _stripControlTags(String text) {
    return text
        .replaceAll(
          RegExp(r'\[APPLY_BLOCK:[^\]]+\]', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\[JEE_GRADE:[^\]]+\]', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\[CARD\].*?\[/CARD\]', caseSensitive: false, dotAll: true),
          '',
        )
        .trim();
  }

  Future<void> askAssistant({
    required String userMessage,
    required String currentSubject,
    String? imageBase64,
    String? imageMimeType,
    String? imageName,
    bool requestFlashcards = false,
    bool requestPlanTag = false,
  }) async {
    final trimmedQuery = userMessage.trim();
    if (trimmedQuery.isEmpty && imageBase64 == null) return;

    final displayQuery = trimmedQuery.isEmpty
        ? 'Analyze this screenshot and solve or explain it clearly.'
        : trimmedQuery;

    final userChatMsg = AiChatMessage(
      role: 'user',
      subject: currentSubject,
      text: displayQuery,
      timestamp: DateTime.now(),
      imageName: imageName,
    );

    final updatedHistory = [...state.messages, userChatMsg];
    state = state.copyWith(isLoading: true, messages: updatedHistory);

    final logs = ref.read(studyLogsProvider).take(10).toList();
    final subjects = ref.read(subjectsProvider);

    final logsSummary = logs.isEmpty
        ? 'No study blocks logged yet.'
        : logs
            .map((l) =>
                '- ${l.subject}: ${l.durationMinutes}m, Fatigue${l.fatigueScore}/5, Spills: ${l.memorySpills}, Breadcrumb: "${l.breadcrumb}"')
            .join('\n');

    final recentConvo = updatedHistory
        .skip(updatedHistory.length > 6 ? updatedHistory.length - 6 : 0)
        .take(5)
        .map((m) => '${m.role.toUpperCase()} (${m.subject}):${m.text}')
        .join('\n');

    final socraticRule = state.socraticMode
        ? '\nSOCRATIC MODE IS ON: Do NOT spoil the final numerical answer on the first ask. Give the key physical/mathematical constraint, a conceptual nudge, and demand the student compute the next step.'
        : '';

    final rigorRule = (state.mentorMode == MentorMode.jeeAdvanced ||
            state.mentorMode == MentorMode.examOriented)
        ? '''
JEE RIGOR RULES (STRICT):
- Drop polite filler ("Great question!", "Nice try!", "You got this!"). Speak like a demanding top-ranker JEE coach.
- NEVER ask basic textbook definitions or 1-formula plug-and-chug problems.
- Physics/Math: Combine at least 2 concepts (constraints + energy, calculus + geometry, non-inertial frames, limiting cases).
- Chemistry: Test exceptions, stereochemistry, mechanism intermediates, and thermodynamic vs. kinetic traps.
- Always call out the #1 exam trap on this topic.'''
        : '';

    final gradingRule = state.jeeStrictGrading
        ? '''
JEE +4/-1 STRICT GRADING PROTOCOL:
- ONLY when the student is submitting an answer, derivation, or giving up on a problem you previously asked:
  * Award +4 ONLY if final value, sign, units, and key assumption are completely right.
  * Award -1 if the answer, sign, option, or core assumption is wrong.
  * Award 0 if they skipped or gave up without attempting.
- Whenever you grade an attempt, you MUST append this exact single-line tag at the very end of your reply:
  [JEE_GRADE: +4 | <Short Topic> | None | <1-line key takeaway>]
  OR
  [JEE_GRADE: -1 | <Short Topic> | <Exact mistake or trap> | <1-line rule to never repeat it>]
  OR
  [JEE_GRADE: 0 | <Short Topic> | <Concept gap> | <1-line starting approach>]
- Do NOT output [JEE_GRADE: ...] when you are posing a new question or answering a general doubt.'''
        : '';

    final flashcardRule = requestFlashcards
        ? '\nFLASHCARD FORMAT (REQUIRED): Output exactly 3 brutal JEE conceptual-trap flashcards using this exact tag syntax on separate lines:\n[CARD] Q: <tricky question> | A: <crisp answer + trap in Unicode math> [/CARD]'
        : '';

    final planTagRule = requestPlanTag
        ? '\nACTION TAG (REQUIRED): At the very end of your response, append a single line for the recommended FIRST study block in this exact format:\n[APPLY_BLOCK: <SubjectName> | <Minutes>] (Minutes must be 45, 75, or 90).'
        : '';

    final prompt = '''
You are NeuroTrack Mentor — a sharp, demanding JEE & competitive-exam coach.
USER MODE: ${state.mentorMode.label} — ${state.mentorMode.instruction}$socraticRule
$rigorRule
$gradingRule

STUDENT PROFILE:
${state.userProfileGoal}

ACTIVE SUBJECT: $currentSubject
ALL SUBJECTS: ${subjects.join(', ')}

RECENT STUDY LOGS & BREADCRUMBS:
$logsSummary

RECENT CHAT:
$recentConvo

STUDENT'S MESSAGE ($currentSubject):
"$displayQuery"

STRICT FORMATTING RULES:
1. NEVER use LaTeX slashes like \\frac, \\(, \\), \\theta, or \\cos! Write clean Unicode math directly: θ, π, Δ, √, ½, x², v², ×, ÷, →, ≥, ≤.
2. Use short, high-signal sections with **Bold Headings**.
3. Keep explanations dense and rigorous (up to 350 words). No fluff.$flashcardRule$planTagRule
''';

    final key = groqApiKey;
    final hasImage = imageBase64 != null && imageBase64.isNotEmpty;
    final _GroqTaskRoute route = hasImage
        ? _GroqTaskRoute.vision
        : ((requestFlashcards ||
                requestPlanTag ||
                state.mentorMode == MentorMode.casual)
            ? _GroqTaskRoute.fastUtility
            : _GroqTaskRoute.heavyReasoning);

    String rawReply = '';

    try {
      if (key.isNotEmpty) {
        rawReply = await _callGroqDirect(
          key,
          prompt,
          route: route,
          imageBase64: imageBase64,
          imageMimeType: imageMimeType,
        );
      } else if (hasImage) {
        rawReply =
            '📷 **Screenshot Vision requires your personal Groq API Key.**\nTap the **Person/Profile** icon in the Mentor header and paste your free Groq key (`gsk_...`) to unlock instant image doubt solving.';
      } else {
        rawReply = await _callSelfHostedGroqWorker(prompt);
      }
    } catch (e) {
      if (!hasImage) {
        try {
          rawReply = await _callSelfHostedGroqWorker(prompt);
        } catch (workerErr) {
          rawReply = 'Groq Connection Error: $workerErr';
        }
      } else {
        rawReply = 'Vision Model Error: $e';
      }
    }

    final pretty = _prettifyMathAndFormatting(rawReply);
    final suggestedBlock = _extractStudyBlock(pretty);
    final flashcards = _extractFlashcards(pretty);
    final jeeGrade = _extractJeeGrade(pretty);
    final cleanBody = _stripControlTags(pretty);

    int nextScore = state.jeeNetScore;
    int nextCorrect = state.jeeCorrectCount;
    int nextWrong = state.jeeWrongCount;
    List<MistakeEntry> nextMistakes = state.mistakeNotebook;

    if (jeeGrade != null) {
      nextScore += jeeGrade.marksDelta;
      if (jeeGrade.marksDelta > 0) {
        nextCorrect++;
      } else if (jeeGrade.marksDelta < 0) {
        nextWrong++;
      }
      await _settingsBox.put('jee_net_score', nextScore);
      await _settingsBox.put('jee_correct_count', nextCorrect);
      await _settingsBox.put('jee_wrong_count', nextWrong);

      if (jeeGrade.marksDelta <= 0) {
        final newMistake = MistakeEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          subject: currentSubject,
          topic: jeeGrade.topic,
          trap: jeeGrade.trap,
          fix: jeeGrade.fix,
          marksDelta: jeeGrade.marksDelta,
          timestamp: DateTime.now(),
        );
        nextMistakes = [newMistake, ...state.mistakeNotebook];
        await _settingsBox.put(
          'jee_mistake_notebook',
          nextMistakes.map((m) => m.toMap()).toList(),
        );
      }
    }

    final botMsg = AiChatMessage(
      role: 'assistant',
      subject: currentSubject,
      text: cleanBody.isEmpty && flashcards.isNotEmpty
          ? '🃏 **JEE Trap Drill ($currentSubject)** — Tap any card to reveal the trap & answer:'
          : cleanBody,
      timestamp: DateTime.now(),
      suggestedBlock: suggestedBlock,
      flashcards: flashcards,
      jeeGrade: jeeGrade,
    );

    final finalMessages = [...updatedHistory, botMsg];
    final toSave = finalMessages
        .skip(finalMessages.length > 20 ? finalMessages.length - 20 : 0)
        .map((m) => m.toMap())
        .toList();
    await _settingsBox.put('ai_chat_history', toSave);

    state = state.copyWith(
      isLoading: false,
      messages: finalMessages,
      jeeNetScore: nextScore,
      jeeCorrectCount: nextCorrect,
      jeeWrongCount: nextWrong,
      mistakeNotebook: nextMistakes,
    );
  }

  Future<void> generateInterleavingPlan(
      {String currentSubject = 'General'}) async {
    await askAssistant(
      userMessage:
          'Build my personalized 3-block interleaved study plan for the next 3 hours using my fatigue scores, spills, and breadcrumbs.',
      currentSubject: currentSubject,
      requestPlanTag: true,
    );
  }

  Future<void> generateFlashcardDrill({required String currentSubject}) async {
    await askAssistant(
      userMessage:
          'Create 3 brutal JEE-level conceptual-trap flashcards for $currentSubject based on my latest breadcrumb. '
          'Ban basic definitions — test edge cases, sign/assumption traps, or multi-concept results, and include the exact trap in the answer.',
      currentSubject: currentSubject,
      requestFlashcards: true,
    );
  }

  Future<void> generateJeeProblem({required String currentSubject}) async {
    await askAssistant(
      userMessage:
          'Give me ONE authentic JEE Advanced-level multi-concept numerical or multi-correct problem in $currentSubject '
          '(anchored to my latest breadcrumb if available). State the problem cleanly with exact constraints and values. '
          'Do NOT reveal the full solution yet — wait for my approach and final answer, then grade me strictly with JEE +4/-1.',
      currentSubject: currentSubject,
    );
  }

  Future<void> generateFormulaSheet({required String currentSubject}) async {
    await askAssistant(
      userMessage:
          'Generate a high-yield JEE Unicode formula, limiting-case, and trap cheat sheet for $currentSubject focused on my latest breadcrumb.',
      currentSubject: currentSubject,
    );
  }

  Future<String> _callSelfHostedGroqWorker(String prompt) async {
    final response = await http.post(
      Uri.parse(kSelfHostedApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'prompt': prompt}),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      final text = data['advice']?.toString() ?? '';
      if (text.isNotEmpty) return text;
    }
    throw Exception(
      data['error']?.toString() ??
          'HTTP ${response.statusCode}: ${response.body}',
    );
  }

  Future<String> _callGroqDirect(
    String apiKey,
    String prompt, {
    required _GroqTaskRoute route,
    String? imageBase64,
    String? imageMimeType,
  }) async {
    final hasImage = imageBase64 != null && imageBase64.isNotEmpty;

    final List<String> candidateModels = switch (route) {
      _GroqTaskRoute.vision => [
          'qwen/qwen3.8-27b',
          'meta-models/muse-spark-open',
        ],
      _GroqTaskRoute.heavyReasoning => [
          'openai/gpt-oss-120b',
          'qwen/qwen3.8-27b',
          'openai/gpt-oss-20b',
        ],
      _GroqTaskRoute.fastUtility => [
          'openai/gpt-oss-20b',
          'openai/gpt-oss-120b',
          'qwen/qwen3.8-27b',
        ],
    };

    final dynamic userContent = hasImage
        ? [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:${imageMimeType ?? 'image/png'};base64,$imageBase64',
              },
            },
          ]
        : prompt;

    String lastError = 'No compatible Groq model found';
    for (final model in candidateModels) {
      try {
        final response = await http.post(
          Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'messages': [
              {'role': 'user', 'content': userContent}
            ],
            'max_tokens': route == _GroqTaskRoute.heavyReasoning ? 1400 : 900,
          }),
        );

        final data = jsonDecode(response.body);
        if (response.statusCode == 200) {
          final reply =
              data['choices']?[0]?['message']?['content']?.toString() ?? '';
          if (reply.isNotEmpty) return reply;
        } else {
          lastError = data['error']?['message']?.toString() ??
              'HTTP ${response.statusCode}';
        }
      } catch (e) {
        lastError = e.toString();
      }
    }
    throw Exception(lastError);
  }
}

final recommendedDurationProvider = Provider<int>((ref) {
  final logs = ref.watch(studyLogsProvider);
  if (logs.isEmpty) return 75;

  final last = logs.first;
  if (last.fatigueScore >= 4 || last.memorySpills >= 5) {
    return 45;
  } else if (last.fatigueScore <= 2 && last.memorySpills <= 1) {
    return 90;
  }
  return 75;
});

final recommendedBreakProvider = Provider<int>((ref) {
  final logs = ref.watch(studyLogsProvider);
  if (logs.isEmpty) return 15;
  return logs.first.fatigueScore >= 4 ? 25 : 15;
});