import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'i18n_extra.dart';
import 'i18n_new.dart';
import 'hadith_tr.dart';

/// 'en' | 'ur' | 'ar'
final ValueNotifier<String> langId = ValueNotifier<String>('en');

const kLangs = <String, String>{'en': 'EN', 'ur': 'اردو', 'ar': 'عربي'};
const kLangNames = <String, String>{
  'en': 'English',
  'ur': 'اردو',
  'ar': 'العربية'
};

// Web app translations (assets/i18n.json): key -> [en, ur, ar]
final Map<String, List<String>> _byKey = {};
final Map<String, List<String>> _byEn = {};

Future<void> loadTranslations() async {
  try {
    final raw = jsonDecode(await rootBundle.loadString('assets/i18n.json'))
        as Map<String, dynamic>;
    raw.forEach((k, v) {
      final l = (v as List).map((e) => '$e').toList();
      _byKey[k] = l;
      _byEn.putIfAbsent(l[0], () => l);
    });
  } catch (_) {}
}

// Words that only exist in this app (not in the web table): English -> [Urdu, Arabic]
const _own = <String, List<String>>{
  'Explore': ['مزید دیکھیں', 'استكشف'],
  'Progress': ['پیش رفت', 'التقدم'],
  'Admin panel': ['ایڈمن پینل', 'لوحة الإدارة'],
  'Holy Quran': ['القرآن الکریم', 'القرآن الكريم'],
  'Assalamu Alaikum': ['السلام علیکم', 'السلام عليكم'],
  'Continue reading': ['پڑھنا جاری رکھیں', 'تابع القراءة'],
  "Today's prayers": ['آج کی نمازیں', 'صلوات اليوم'],
  'Dua of the day': ['آج کی دعا', 'دعاء اليوم'],
  'Theme': ['تھیم', 'المظهر'],
  'Sign out': ['سائن آؤٹ', 'تسجيل الخروج'],
  'Edit name': ['نام تبدیل کریں', 'تعديل الاسم'],
  'Prayer notifications': ['نماز کی اطلاعات', 'إشعارات الصلاة'],
  'Change password (email link)': [
    'پاس ورڈ تبدیل کریں (ای میل لنک)',
    'تغيير كلمة المرور (رابط بريد)'
  ],
  'Hijri Calendar': ['ہجری کیلنڈر', 'التقويم الهجري'],
  'Cancel': ['منسوخ', 'إلغاء'],
  'Submit': ['جمع کروائیں', 'إرسال'],
  'Rounds': ['راؤنڈز', 'الجولات'],
  'Today (saved)': ['آج (محفوظ)', 'اليوم (محفوظ)'],
  'Daily reminder': ['روزانہ کی یاد دہانی', 'تذكير يومي'],
  'Allah Names': ['اسماءُ الحسنیٰ', 'أسماء الله'],
  'Khatam': ['ختمِ قرآن', 'ختم القرآن'],
  'Zakat': ['زکوٰۃ', 'الزكاة'],
  'Goals done': ['مکمل اہداف', 'الأهداف المنجزة'],
  'Dashboard': ['ڈیش بورڈ', 'لوحة التحكم'],
  'Audio': ['آڈیو', 'الصوتيات'],
  'About': ['تعارف', 'حول'],
  'Privacy': ['رازداری', 'الخصوصية'],
  'Terms': ['شرائط', 'الشروط'],
  'Contact': ['رابطہ', 'اتصل بنا'],
  'Lite mode (fewer animations)': [
    'لائٹ موڈ (کم اینیمیشن)',
    'الوضع الخفيف (حركات أقل)'
  ],
  'Delete account': ['اکاؤنٹ حذف کریں', 'حذف الحساب'],
  'Overview': ['خلاصہ', 'نظرة عامة'],
  'Saved': ['محفوظ', 'المحفوظات'],
  'Reading': ['مطالعہ', 'القراءة'],
};

/// Give an English text or a web translation key; returns it in the selected language.
String tr(String k) {
  final l = langId.value;
  final i = l == 'ur' ? 1 : (l == 'ar' ? 2 : 0);
  if (i == 0) return _byKey[k]?[0] ?? k;
  final own = _own[k] ?? kExtraTr[k] ?? kNewTr[k] ?? kHadithTr[k];
  if (own != null) return own[i - 1];
  return _byKey[k]?[i] ?? _byEn[k]?[i] ?? k;
}

bool get isRtlLang => langId.value != 'en';
