import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ai_config.dart';
import 'i18n.dart';
import 'quiz_bank.dart';
import 'quran.dart';

class AiMsg {
  final bool user;
  final String text;
  final bool error;
  const AiMsg(this.user, this.text, {this.error = false});
}

class AiException implements Exception {
  final String message;
  AiException(this.message);
  @override
  String toString() => message;
}

/// Islamic assistant: answers with references (Quran surah:ayah, Hadith collection + number).
class Ai {
  static String? _goodModel;
  static String get _key => kGroqKey.trim();

  /// False until a real key is pasted into lib/core/ai_config.dart
  static bool get configured => _key.isNotEmpty && !_key.startsWith('PASTE_');

  static const _system = '''
You are SIRAJ AI, the assistant inside the SIRAJ Islamic app. Rules:
1. Answer every question the user asks (Islamic or any other topic) clearly and helpfully. For Islamic topics follow the mainstream Sunni understanding; for fiqh give the Hanafi position first (most users are Ahl-e-Sunnat wal Jama'at from Pakistan) and briefly mention if other schools differ.
2. REFERENCES. If the message contains a block "APP DATA", it comes from the verified Quran text inside the app: use it as the reference (Surah name + number:ayah). If you know an authentic reference with certainty (Quran surah:ayah, or Hadith collection + number and grade), give it. NEVER invent a reference, a hadith, a number or a ruling.
3. The LAST line of every answer is a reference status line, exactly one of these:
   - "Reference: <the reference(s)>"   (when you have a real one)
   - "Reference: not available - this answer is from my general knowledge, please verify it with a scholar or a book."   (when you have none)
   Write the status line in the same language as the answer.
4. For personal fatwa-style cases (divorce, inheritance, complex finance, medical decisions) give the general ruling and tell the user to ask a qualified scholar / mufti.
5. Reply in the language the user writes in (English, Urdu, Arabic or Roman Urdu). Arabic text of ayahs and duas must be written in Arabic script.
6. Be respectful, short and clear. Use short paragraphs or simple bullet points.
''';

  /// Facts taken from the app's own (verified) Quran text for this question.
  /// The assistant gets them as the "inside" reference; when there are none it must say so.
  static String _appData(String q) {
    final b = StringBuffer();
    try {
      final ql = q.toLowerCase().replaceAll('-', '').replaceAll("'", '');
      int c = 0;
      for (int i = 1; i <= 114 && c < 3; i++) {
        final n = Quran.enName(i)
            .toLowerCase()
            .replaceAll('-', '')
            .replaceAll("'", '');
        if (n.length > 3 && ql.contains(n)) {
          b.writeln(
              'Surah ${Quran.enName(i)} is surah number $i and has ${Quran.count(i)} ayahs.');
          c++;
        }
      }
      for (final m
          in RegExp(r'(\d{1,3})\s*[:/]\s*(\d{1,3})').allMatches(q).take(3)) {
        final s = int.parse(m.group(1)!), a = int.parse(m.group(2)!);
        if (s >= 1 && s <= 114 && a >= 1 && a <= Quran.count(s)) {
          b.writeln(
              'Quran ${Quran.enName(s)} $s:$a - ${Quran.ayahs(s)[a - 1]}');
        }
      }
      final ar = RegExp(r'[\u0621-\u063A\u0641-\u065F\u0670\u0671 ]{6,}')
          .firstMatch(q)
          ?.group(0)
          ?.trim();
      if (ar != null && ar.length >= 6) {
        for (final h in Quran.search(ar, limit: 4)) {
          b.writeln(
              'Quran ${Quran.enName(h[0])} ${h[0]}:${h[1]} - ${Quran.ayahs(h[0])[h[1] - 1]}');
        }
      }
    } catch (_) {}
    return b.toString().trim();
  }

  static Future<String> chat(List<AiMsg> history) async {
    if (!configured)
      throw AiException(tr(
          'The AI assistant is not set up yet. Add the API key in lib/core/ai_config.dart.'));
    final msgs = history.where((m) => !m.error).toList();
    // the first message must come from the user
    while (msgs.isNotEmpty && !msgs.first.user) {
      msgs.removeAt(0);
    }
    final recent = msgs.length > 14
        ? msgs.sublist(msgs.length - 14)
        : List<AiMsg>.of(msgs);
    if (recent.isNotEmpty && recent.last.user) {
      final data = _appData(recent.last.text);
      if (data.isNotEmpty) {
        recent[recent.length - 1] = AiMsg(true,
            '${recent.last.text}\n\n[APP DATA - verified Quran text inside the SIRAJ app]\n$data');
      }
    }
    return _call(_system, recent, temperature: .3, maxTokens: 1800);
  }

  static Future<String> _call(String system, List<AiMsg> msgs,
      {double temperature = .3, int maxTokens = 1200}) async {
    try {
      final models = <String>[
        if (_goodModel != null) _goodModel!,
        for (final m in [kGroqModel, ...kGroqFallbacks])
          if (m != _goodModel) m,
      ];
      http.Response? r;
      for (final m in models) {
        r = await http
            .post(
              Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
              headers: {
                'content-type': 'application/json',
                'authorization': 'Bearer $_key'
              },
              body: jsonEncode({
                'model': m,
                'messages': [
                  {'role': 'system', 'content': system},
                  for (final x in msgs)
                    {'role': x.user ? 'user' : 'assistant', 'content': x.text},
                ],
                'temperature': temperature,
                'max_completion_tokens': maxTokens,
                'reasoning_effort': 'low',
                'include_reasoning': false,
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (r.statusCode == 200) {
          _goodModel = m;
          break;
        }
        // model missing (404), removed, or busy (503/429): try the next model
        if (r.statusCode == 404 ||
            r.statusCode == 503 ||
            r.statusCode == 429 ||
            (r.statusCode == 400 && r.body.contains('decommissioned')))
          continue;
        break;
      }
      if (r == null || r.statusCode != 200)
        throw AiException(_httpError(r?.statusCode ?? 0, r?.body ?? ''));
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final choices = (j['choices'] as List?) ?? const [];
      if (choices.isEmpty)
        throw AiException(tr(
            'The assistant could not answer this question. Please rephrase it.'));
      final text =
          '${((choices.first as Map)['message'] as Map?)?['content'] ?? ''}'
              .trim();
      if (text.isEmpty)
        throw AiException(
            tr('The assistant gave an empty answer. Please try again.'));
      return text;
    } on AiException {
      rethrow;
    } on TimeoutException {
      throw AiException(tr(
          'The assistant took too long. Check your internet and try again.'));
    } catch (_) {
      throw AiException(
          tr('No connection. Check your internet and try again.'));
    }
  }

  static String _httpError(int code, String body) {
    if (code == 401 || code == 403)
      return tr('The API key is not valid. Check lib/core/ai_config.dart.');
    if (code == 429)
      return tr(
          'Too many requests right now. Please wait a minute and try again.');
    if (code == 404)
      return '${tr('The assistant is not available right now.')} (404) - ${tr('No AI model answered for this key. Create a new key at console.groq.com/keys and check the models allowed for your account.')}';
    return '${tr('The assistant is not available right now.')} ($code)';
  }

  /// Quiz questions made by the AI (JSON). Throws when it cannot, the caller then uses the offline bank.
  static Future<List<QuizQ>> quiz(String topic, int n) async {
    final prompt = '''
Make $n multiple-choice questions for a quiz about: $topic (Islam).
Rules: exactly 4 options, exactly one correct, mixed difficulty (easy to medium), only well-known facts that scholars agree on, no trick questions.
Each item needs a short explanation and a real reference (Quran surah name + number:ayah, or hadith collection + number, or a standard book) in "ref".
Write in ${langId.value == 'ur' ? 'Urdu (Urdu script)' : langId.value == 'ar' ? 'Arabic' : 'English'}. Answer with ONLY a JSON array, no other text, no markdown fences:
[{"q":"...","options":["a","b","c","d"],"answer":0,"explanation":"...","ref":"..."}]
"answer" is the index (0-3) of the correct option.''';
    final raw = await _call(
        'You write accurate Islamic quiz questions and answer only with JSON.',
        [AiMsg(true, prompt)],
        temperature: .5,
        maxTokens: 3000);
    var s = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    final a = s.indexOf('[');
    final b = s.lastIndexOf(']');
    if (a < 0 || b <= a) throw AiException('bad json');
    s = s.substring(a, b + 1);
    final list = jsonDecode(s) as List;
    final out = <QuizQ>[];
    for (final e in list) {
      if (e is! Map) continue;
      final o = (e['options'] as List?)?.map((x) => '$x').toList();
      final ans = (e['answer'] as num?)?.toInt();
      if (o == null || o.length != 4 || ans == null || ans < 0 || ans > 3)
        continue;
      out.add(QuizQ('${e['q']}', o, ans, '${e['explanation'] ?? ''}',
          '${e['ref'] ?? ''}'));
    }
    if (out.length < 3) throw AiException('too few');
    return out.take(n).toList();
  }
}
