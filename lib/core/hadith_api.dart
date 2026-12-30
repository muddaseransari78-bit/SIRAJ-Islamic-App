import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show compute;
import 'package:http/http.dart' as http;
import 'i18n.dart';
import 'prefs.dart';

/// Hadith data: Free Hadith API (github.com/fawazahmed0/hadith-api, Unlicense / open data).
/// Editions are named  ara-<book>  (Arabic),  eng-<book>  (English),  urd-<book>  (Urdu).

class HadithBook {
  final String id;
  final String en, ur, ar;
  final String byEn, byUr, byAr;
  final bool hasUrdu;
  final bool six;
  const HadithBook(
      this.id, this.en, this.ur, this.ar, this.byEn, this.byUr, this.byAr,
      {this.hasUrdu = true, this.six = false});

  String get name =>
      langId.value == 'ur' ? ur : (langId.value == 'ar' ? ar : en);
  String get by =>
      langId.value == 'ur' ? byUr : (langId.value == 'ar' ? byAr : byEn);
}

const kHadithBooks = <HadithBook>[
  HadithBook(
      'bukhari',
      'Sahih al-Bukhari',
      'صحیح بخاری',
      'صحيح البخاري',
      'Imam al-Bukhari (d. 256 AH)',
      'امام بخاری (م 256 ھ)',
      'الإمام البخاري (ت 256 هـ)',
      six: true),
  HadithBook(
      'muslim',
      'Sahih Muslim',
      'صحیح مسلم',
      'صحيح مسلم',
      'Imam Muslim (d. 261 AH)',
      'امام مسلم (م 261 ھ)',
      'الإمام مسلم (ت 261 هـ)',
      six: true),
  HadithBook(
      'abudawud',
      'Sunan Abi Dawud',
      'سنن ابی داؤد',
      'سنن أبي داود',
      'Imam Abu Dawud (d. 275 AH)',
      'امام ابوداؤد (م 275 ھ)',
      'الإمام أبو داود (ت 275 هـ)',
      six: true),
  HadithBook(
      'tirmidhi',
      'Jami at-Tirmidhi',
      'جامع ترمذی',
      'جامع الترمذي',
      'Imam at-Tirmidhi (d. 279 AH)',
      'امام ترمذی (م 279 ھ)',
      'الإمام الترمذي (ت 279 هـ)',
      six: true),
  HadithBook(
      'nasai',
      'Sunan an-Nasai',
      'سنن نسائی',
      'سنن النسائي',
      'Imam an-Nasai (d. 303 AH)',
      'امام نسائی (م 303 ھ)',
      'الإمام النسائي (ت 303 هـ)',
      six: true),
  HadithBook(
      'ibnmajah',
      'Sunan Ibn Majah',
      'سنن ابن ماجہ',
      'سنن ابن ماجه',
      'Imam Ibn Majah (d. 273 AH)',
      'امام ابن ماجہ (م 273 ھ)',
      'الإمام ابن ماجه (ت 273 هـ)',
      six: true),
  HadithBook(
      'malik',
      'Muwatta Imam Malik',
      'موطا امام مالک',
      'موطأ الإمام مالك',
      'Imam Malik (d. 179 AH)',
      'امام مالک (م 179 ھ)',
      'الإمام مالك (ت 179 هـ)'),
  HadithBook(
      'nawawi',
      'Forty Hadith of an-Nawawi',
      'اربعینِ نووی',
      'الأربعون النووية',
      'Imam an-Nawawi (d. 676 AH)',
      'امام نووی (م 676 ھ)',
      'الإمام النووي (ت 676 هـ)',
      hasUrdu: false),
  HadithBook('qudsi', 'Forty Hadith Qudsi', 'چالیس احادیثِ قدسی',
      'الأربعون القدسية', 'Hadith Qudsi', 'احادیثِ قدسی', 'الأحاديث القدسية',
      hasUrdu: false),
  HadithBook(
      'dehlawi',
      'Forty Hadith of Shah Waliullah',
      'چہل حدیث شاہ ولی اللہ',
      'أربعون الشاه ولي الله الدهلوي',
      'Shah Waliullah Dehlawi (d. 1176 AH)',
      'شاہ ولی اللہ دہلوی (م 1176 ھ)',
      'الشاه ولي الله الدهلوي (ت 1176 هـ)',
      hasUrdu: false),
];

class HadithSection {
  final int no;
  final String name;
  final int first, last;
  const HadithSection(this.no, this.name, this.first, this.last);
}

class HadithItem {
  final String no;
  final String ar;
  final String tr;
  final List<String> grades; // "Grader|Grade"
  final int book, inBook;
  const HadithItem(
      this.no, this.ar, this.tr, this.grades, this.book, this.inBook);
}

class HadithPage {
  final List<HadithItem> items;
  final bool hasTr; // a translation edition was asked for
  final bool fallback; // Urdu asked, but only English exists
  final bool trFailed; // translation could not be loaded
  const HadithPage(this.items, this.hasTr, this.fallback, this.trFailed);
}

// runs in a background isolate (big sections)
List _parseSection(String body) {
  final j = jsonDecode(body);
  final out = <dynamic>[];
  final list =
      (j is Map && j['hadiths'] is List) ? j['hadiths'] as List : const [];
  for (final h in list) {
    if (h is! Map) continue;
    final Map ref =
        h['reference'] is Map ? h['reference'] as Map : <dynamic, dynamic>{};
    final grades = <String>[];
    if (h['grades'] is List) {
      for (final g in h['grades'] as List) {
        if (g is! Map) continue;
        final n = '${g['name'] ?? ''}'.trim();
        final v = '${g['grade'] ?? ''}'.trim();
        if (v.isNotEmpty) grades.add('$n|$v');
      }
    }
    out.add(<dynamic>[
      '${h['hadithnumber']}',
      '${h['text'] ?? ''}',
      grades,
      (ref['book'] as num?)?.toInt() ?? 0,
      (ref['hadith'] as num?)?.toInt() ?? 0
    ]);
  }
  return out;
}

class HadithApi {
  static const _bases = <String>[
    'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1',
    'https://raw.githubusercontent.com/fawazahmed0/hadith-api/1',
  ];
  static final Map<String, List<HadithSection>> _secMem = {};
  static final Map<String, List<List<dynamic>>> _hadMem = {};

  static Future<String> _body(String path) async {
    Object? last;
    for (final base in _bases) {
      for (final ext in const ['.min.json', '.json']) {
        try {
          final r = await http
              .get(Uri.parse('$base/$path$ext'))
              .timeout(const Duration(seconds: 40));
          if (r.statusCode == 200 && r.bodyBytes.isNotEmpty)
            return utf8.decode(r.bodyBytes);
          last = r.statusCode;
        } catch (e) {
          last = e is TimeoutException ? 'timeout' : 'offline';
        }
      }
    }
    throw Exception(
        '${tr('Could not load')} ($last). ${tr('Please check your internet connection.')}');
  }

  // ---- small disk cache (the app cache folder) ----
  static File? _file(String name) {
    try {
      final d = Directory('${Directory.systemTemp.path}/siraj_hadith');
      if (!d.existsSync()) d.createSync(recursive: true);
      return File('${d.path}/$name');
    } catch (_) {
      return null;
    }
  }

  static Future<String> _sectionBody(String edition, int n) async {
    final f = _file('${edition}_$n.json');
    try {
      if (f != null && f.existsSync()) {
        final s = await f.readAsString();
        if (s.length > 20) return s;
      }
    } catch (_) {}
    final s = await _body('editions/$edition/sections/$n');
    try {
      await f?.writeAsString(s);
    } catch (_) {}
    return s;
  }

  static Future<List<List<dynamic>>> _parsed(String edition, int n) async {
    final k = '$edition|$n';
    final m = _hadMem[k];
    if (m != null) return m;
    final body = await _sectionBody(edition, n);
    final raw = await compute(_parseSection, body);
    final list = <List<dynamic>>[
      for (final e in raw) List<dynamic>.from(e as List)
    ];
    return _hadMem[k] = list;
  }

  // ---- the list of sections of a book (only the first bytes of the edition file are read) ----
  static Future<Map<String, dynamic>> _metaOf(String edition) async {
    Object? last;
    for (final base in _bases) {
      for (final ext in const ['.min.json', '.json']) {
        final client = http.Client();
        try {
          final req =
              http.Request('GET', Uri.parse('$base/editions/$edition$ext'));
          req.headers['Range'] = 'bytes=0-150000';
          final res =
              await client.send(req).timeout(const Duration(seconds: 30));
          if (res.statusCode != 200 && res.statusCode != 206) {
            last = res.statusCode;
            continue;
          }
          var acc = '';
          var idx = -1;
          await for (final chunk in res.stream
              .transform(const Utf8Decoder(allowMalformed: true))
              .timeout(const Duration(seconds: 30))) {
            acc += chunk;
            idx = acc.indexOf('"hadiths"');
            if (idx >= 0) break; // stop downloading, the rest is the whole book
          }
          if (idx < 0) continue;
          var head = acc.substring(0, idx).trimRight();
          if (head.endsWith(',')) head = head.substring(0, head.length - 1);
          final j = jsonDecode('$head}');
          if (j is Map && j['metadata'] is Map)
            return Map<String, dynamic>.from(j['metadata'] as Map);
        } catch (e) {
          last = e is TimeoutException ? 'timeout' : 'offline';
        } finally {
          client.close();
        }
      }
    }
    throw Exception(
        '${tr('Could not load')} ($last). ${tr('Please check your internet connection.')}');
  }

  static List<HadithSection> _secsFromMeta(Map<String, dynamic> meta) {
    final names = meta['sections'] ?? meta['section'];
    final det = meta['section_details'] ?? meta['section_detail'];
    final nm = names is Map ? names : <dynamic, dynamic>{};
    final dt = det is Map ? det : <dynamic, dynamic>{};
    final keys = <int>{
      for (final k in nm.keys)
        if (int.tryParse('$k') != null) int.parse('$k'),
      for (final k in dt.keys)
        if (int.tryParse('$k') != null) int.parse('$k'),
    }.toList()
      ..sort();
    final out = <HadithSection>[];
    for (final no in keys) {
      final name = '${nm['$no'] ?? ''}'.trim();
      final d = dt['$no'];
      final first =
          d is Map ? (d['hadithnumber_first'] as num?)?.toInt() ?? 0 : 0;
      final last =
          d is Map ? (d['hadithnumber_last'] as num?)?.toInt() ?? 0 : 0;
      if (name.isEmpty && first == 0 && last == 0)
        continue; // empty "section 0"
      out.add(HadithSection(no, name, first, last));
    }
    return out;
  }

  static String _edForNames(HadithBook b, String lang) {
    if (lang == 'ur' && b.hasUrdu) return 'urd-${b.id}';
    if (lang == 'ar') return 'ara-${b.id}';
    return 'eng-${b.id}';
  }

  static Future<List<HadithSection>> sections(HadithBook b, String lang) async {
    final ed = _edForNames(b, lang);
    final mem = _secMem[ed];
    if (mem != null) return mem;
    List<HadithSection>? list;
    final saved = Prefs.getString('hds_$ed');
    if (saved != null) {
      try {
        list = [
          for (final e in jsonDecode(saved) as List)
            HadithSection((e[0] as num).toInt(), '${e[1]}',
                (e[2] as num).toInt(), (e[3] as num).toInt())
        ];
      } catch (_) {}
    }
    if (list == null || list.isEmpty) {
      list = _secsFromMeta(await _metaOf(ed));
      // blank names in this edition -> use the English names
      if (!ed.startsWith('eng-') && list.any((s) => s.name.isEmpty)) {
        try {
          final en = {
            for (final s in _secsFromMeta(await _metaOf('eng-${b.id}')))
              s.no: s.name
          };
          list = [
            for (final s in list)
              s.name.isEmpty
                  ? HadithSection(s.no, en[s.no] ?? '', s.first, s.last)
                  : s
          ];
        } catch (_) {}
      }
      if (list?.isNotEmpty == true) {
        await Prefs.setString(
          'hds_$ed',
          jsonEncode([
            for (final s in list ?? <HadithSection>[])
              [s.no, s.name, s.first, s.last]
          ]),
        );
      }
    }
    return _secMem[ed] = list!;
  }

  // ---- the hadith of one section: Arabic + the translation of the app language ----
  static Future<HadithPage> hadiths(
    HadithBook b,
    int section,
    String lang,
  ) async {
    final arabicHadiths = await _parsed('ara-${b.id}', section);

    String? translationEdition;
    var fallback = false;

    if (lang == 'en') {
      translationEdition = 'eng-${b.id}';
    } else if (lang == 'ur') {
      if (b.hasUrdu) {
        translationEdition = 'urd-${b.id}';
      } else {
        translationEdition = 'eng-${b.id}';
        fallback = true;
      }
    }

    final translationMap = <String, String>{};
    var failed = false;

    if (translationEdition != null) {
      try {
        final translatedHadiths = await _parsed(
          translationEdition,
          section,
        );

        for (final item in translatedHadiths) {
          if (item.length < 2) continue;
          final number = item[0]?.toString() ?? '';
          final translation = item[1]?.toString() ?? '';
          if (number.isNotEmpty) {
            translationMap[number] = translation;
          }
        }
      } catch (_) {
        failed = true;
      }
    }

    final items = <HadithItem>[];

    for (final item in arabicHadiths) {
      if (item.length < 5) continue;

      final number = item[0]?.toString() ?? '';
      final arabicText = item[1]?.toString() ?? '';
      final grades = item[2] is List
          ? (item[2] as List).map((value) => value.toString()).toList()
          : <String>[];
      final bookNumber = item[3] is num ? (item[3] as num).toInt() : 0;
      final hadithNumber = item[4] is num ? (item[4] as num).toInt() : 0;

      items.add(
        HadithItem(
          number,
          arabicText,
          translationMap[number] ?? '',
          grades,
          bookNumber,
          hadithNumber,
        ),
      );
    }

    return HadithPage(
      items,
      translationEdition != null,
      fallback,
      failed,
    );
  }
}
