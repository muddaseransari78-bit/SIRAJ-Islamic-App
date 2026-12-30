import 'dart:math';
import 'quiz_bank_i18n.dart';

class QuizQ {
  final String q;
  final List<String> options;
  final int answer;
  final String explanation;
  final String ref;
  const QuizQ(this.q, this.options, this.answer, this.explanation, this.ref);

  /// Same question with the options in a random order (the answer index is moved with its option).
  QuizQ shuffled(Random r) {
    final idx = [0, 1, 2, 3]..shuffle(r);
    return QuizQ(q, [for (final i in idx) options[i]], idx.indexOf(answer),
        explanation, ref);
  }
}

class QuizTopic {
  final String id, title;
  final String aiTopic;
  const QuizTopic(this.id, this.title, this.aiTopic);
}

const kQuizTopics = <QuizTopic>[
  QuizTopic('mixed', 'Mixed',
      'general Islamic knowledge (Quran, Seerah, worship, prophets, hadith)'),
  QuizTopic('quran', 'Quran', 'the Holy Quran (surahs, ayahs, revelation)'),
  QuizTopic(
      'seerah', 'Seerah', 'the life of Prophet Muhammad (peace be upon him)'),
  QuizTopic('fiqh', 'Salah and Pillars',
      'the five pillars of Islam, salah, wudu, zakat, fasting and hajj'),
  QuizTopic('hadith', 'Hadith and Manners',
      'famous authentic hadith and Islamic manners'),
  QuizTopic('prophets', 'Prophets',
      'the prophets mentioned in the Quran and the revealed books'),
];

const Map<String, List<QuizQ>> kQuizBank = {
  'quran': [
    QuizQ('How many surahs are in the Quran?', ['110', '114', '120', '99'], 1,
        'The Quran has 114 surahs.', 'Consensus of the Ummah'),
    QuizQ(
        'Which is the longest surah of the Quran?',
        ['Al-Imran', 'An-Nisa', 'Al-Baqarah', 'Al-Maidah'],
        2,
        'Al-Baqarah has 286 ayahs.',
        'Al-Baqarah 2'),
    QuizQ(
        'Which surah does not begin with Bismillah?',
        ['At-Tawbah', 'Al-Anfal', 'Yunus', 'Al-Hijr'],
        0,
        'Surah At-Tawbah (9) is the only surah without Bismillah at its start.',
        'At-Tawbah 9'),
    QuizQ(
        'Which is the shortest surah of the Quran?',
        ['Al-Ikhlas', 'Al-Asr', 'Al-Kawthar', 'An-Nasr'],
        2,
        'Al-Kawthar has only 3 ayahs.',
        'Al-Kawthar 108'),
    QuizQ(
        'How many ayahs does Surah Al-Fatihah have?',
        ['5', '6', '7', '8'],
        2,
        'Al-Fatihah has 7 ayahs and is recited in every rakah of salah.',
        'Al-Fatihah 1'),
    QuizQ(
        'In which surah is Ayat al-Kursi?',
        ['Al-Baqarah', 'Al-Imran', 'Ya-Sin', 'Al-Kahf'],
        0,
        'Ayat al-Kursi is ayah 255 of Al-Baqarah.',
        'Al-Baqarah 2:255'),
    QuizQ(
        'Which were the first words revealed to the Prophet (peace be upon him)?',
        [
          'Iqra (Read)',
          'Ya ayyuhal muddaththir',
          'Qul huwa Allahu ahad',
          'Alhamdu lillah'
        ],
        0,
        'The first revelation began with "Iqra" in the cave of Hira.',
        'Al-Alaq 96:1-5'),
    QuizQ(
        'In which night was the Quran first revealed?',
        [
          'Laylat al-Qadr',
          'Laylat al-Baraah',
          'Laylat al-Miraj',
          'Night of Arafah'
        ],
        0,
        'The Quran was sent down in Laylat al-Qadr, in Ramadan.',
        'Al-Qadr 97:1'),
    QuizQ(
        'Which surah tells the story of Prophet Yusuf (AS) in full?',
        ['Yusuf', 'Hud', 'Maryam', 'Al-Anbiya'],
        0,
        'Surah Yusuf (12) tells his story from the dream to the reunion.',
        'Yusuf 12'),
    QuizQ(
        'Which surah is named after an insect?',
        ['An-Naml (the Ant)', 'Al-Asr', 'Al-Fil', 'Al-Anam'],
        0,
        'An-Naml (27) means "the Ant"; Al-Ankabut (29) is the spider and An-Nahl (16) the bee.',
        'An-Naml 27'),
  ],
  'seerah': [
    QuizQ(
        'In which city was Prophet Muhammad (peace be upon him) born?',
        ['Madinah', 'Makkah', 'Taif', 'Jerusalem'],
        1,
        'He was born in Makkah, in the Year of the Elephant.',
        'Seerah of Ibn Hisham'),
    QuizQ(
        'At what age did the first revelation come to him?',
        ['25', '30', '40', '63'],
        2,
        'He was about 40 years old when Jibril (AS) came in the cave of Hira.',
        'Sahih al-Bukhari 3'),
    QuizQ(
        'Who was the first wife of the Prophet (peace be upon him)?',
        ['Aisha (RA)', 'Khadijah (RA)', 'Hafsa (RA)', 'Zaynab (RA)'],
        1,
        'Khadijah bint Khuwaylid (RA) was his first wife and the first to believe.',
        'Sahih al-Bukhari 3'),
    QuizQ(
        'To which city did the Prophet (peace be upon him) make Hijrah?',
        ['Taif', 'Habasha (Abyssinia)', 'Madinah', 'Damascus'],
        2,
        'He migrated from Makkah to Madinah (Yathrib). The Islamic calendar starts from this event.',
        'Sahih al-Bukhari 3906'),
    QuizQ(
        'Who was with him in the cave of Thawr during the Hijrah?',
        ['Umar (RA)', 'Abu Bakr (RA)', 'Ali (RA)', 'Uthman (RA)'],
        1,
        'Abu Bakr as-Siddiq (RA) is "the second of the two in the cave".',
        'At-Tawbah 9:40'),
    QuizQ(
        'Which was the first mosque built in Islam?',
        [
          'Masjid al-Aqsa',
          'Masjid Quba',
          'Masjid an-Nabawi',
          'Masjid al-Haram'
        ],
        1,
        'Masjid Quba was built when the Prophet (peace be upon him) arrived near Madinah.',
        'At-Tawbah 9:108'),
    QuizQ(
        'Which great battle took place in the 2nd year after Hijrah?',
        ['Uhud', 'Badr', 'Khandaq', 'Hunayn'],
        1,
        'The Battle of Badr (17 Ramadan, 2 AH) was the first major battle.',
        'Al-Imran 3:123'),
    QuizQ(
        'Who was the first muezzin of Islam?',
        [
          'Bilal ibn Rabah (RA)',
          'Abdullah ibn Umm Maktum (RA)',
          'Khalid ibn Walid (RA)',
          'Salman al-Farsi (RA)'
        ],
        0,
        'Bilal ibn Rabah (RA) gave the first adhan in Madinah.',
        'Sahih al-Bukhari 604'),
    QuizQ(
        'What was the name of the Prophet\'s (peace be upon him) mother?',
        ['Aminah', 'Halimah', 'Fatimah', 'Barakah'],
        0,
        'His mother was Aminah bint Wahb.',
        'Seerah of Ibn Hisham'),
  ],
  'fiqh': [
    QuizQ('How many pillars of Islam are there?', ['4', '5', '6', '7'], 1,
        'Shahadah, Salah, Zakah, Sawm and Hajj.', 'Sahih al-Bukhari 8'),
    QuizQ('How many fard rakahs are in Fajr prayer?', ['2', '3', '4', '1'], 0,
        'Fajr has 2 fard rakahs.', 'Sahih al-Bukhari 350'),
    QuizQ('How many fard rakahs are in Maghrib prayer?', ['2', '3', '4', '5'],
        1, 'Maghrib has 3 fard rakahs.', 'Standard Fiqh'),
    QuizQ(
        'What is the rate of Zakat on savings above the nisab?',
        ['1%', '2.5%', '5%', '10%'],
        1,
        'Zakat on wealth is one fortieth, which is 2.5%.',
        'Sahih al-Bukhari 1454'),
    QuizQ(
        'In which month do Muslims fast?',
        ['Rajab', 'Shaban', 'Ramadan', 'Shawwal'],
        2,
        'Fasting in Ramadan is obligatory on every adult Muslim who is able.',
        'Al-Baqarah 2:185'),
    QuizQ(
        'Which of these is a fard (obligatory) act in wudu?',
        [
          'Using miswak',
          'Washing the face',
          'Gargling',
          'Washing the hands three times'
        ],
        1,
        'The four fard acts are washing the face, the arms to the elbows, wiping the head and washing the feet.',
        'Al-Maidah 5:6'),
    QuizQ(
        'In which month is Hajj performed?',
        ['Ramadan', 'Muharram', 'Dhul Hijjah', 'Rabi al-Awwal'],
        2,
        'Hajj takes place from 8 to 13 Dhul Hijjah.',
        'Al-Baqarah 2:197'),
    QuizQ(
        'Which prayer is offered in congregation on Friday at noon?',
        ['Jumuah', 'Tarawih', 'Witr', 'Duha'],
        0,
        'Jumuah replaces Dhuhr on Friday and has two khutbahs.',
        'Al-Jumuah 62:9'),
    QuizQ(
        'What is the first pillar of Islam?',
        ['Salah', 'Shahadah', 'Zakah', 'Hajj'],
        1,
        'The declaration of faith comes first.',
        'Sahih al-Bukhari 8'),
    QuizQ(
        'Towards which place do Muslims face in prayer?',
        ['Masjid an-Nabawi', 'Al-Aqsa', 'The Kaaba', 'Mount Arafah'],
        2,
        'The Qibla is the Kaaba in Makkah.',
        'Al-Baqarah 2:144'),
  ],
  'hadith': [
    QuizQ(
        '"Actions are judged by ..." (the first hadith of Sahih al-Bukhari)',
        ['Results', 'Intentions', 'Time', 'People'],
        1,
        '"Actions are only by intentions."',
        'Sahih al-Bukhari 1'),
    QuizQ(
        '"Cleanliness is half of ..."',
        ['Faith (Iman)', 'Health', 'Prayer', 'Knowledge'],
        0,
        'Cleanliness is half of faith.',
        'Sahih Muslim 223'),
    QuizQ(
        '"The best of you are those who learn the Quran and ..."',
        ['Memorise it', 'Teach it', 'Write it', 'Recite it loudly'],
        1,
        '"... and teach it."',
        'Sahih al-Bukhari 5027'),
    QuizQ(
        'Which two books are called "the Sahihayn"?',
        [
          'Bukhari and Muslim',
          'Abu Dawud and Tirmidhi',
          'Nasai and Ibn Majah',
          'Muwatta and Musnad Ahmad'
        ],
        0,
        'The two most authentic collections of hadith.',
        'Standard Hadith sciences'),
    QuizQ(
        'Smiling in the face of your brother is ...',
        ['Not important', 'Sadaqah (charity)', 'Only for family', 'Makruh'],
        1,
        'The Prophet (peace be upon him) called it sadaqah.',
        'Jami at-Tirmidhi 1956'),
    QuizQ(
        'Which surah tells us not to say even "uff" to our parents?',
        ['Al-Isra', 'Luqman', 'Maryam', 'Al-Ankabut'],
        0,
        'Kindness to parents is commanded right after tawhid.',
        'Al-Isra 17:23'),
    QuizQ(
        'The Prophet (peace be upon him) said: "None of you truly believes until he loves for his brother ..."',
        ['What he loves for himself', 'A gift', 'A good name', 'Wealth'],
        0,
        '"... what he loves for himself."',
        'Sahih al-Bukhari 13'),
  ],
  'prophets': [
    QuizQ(
        'Who was the first prophet?',
        ['Nuh (AS)', 'Adam (AS)', 'Ibrahim (AS)', 'Idris (AS)'],
        1,
        'Adam (AS) was the first human and the first prophet.',
        'Al-Baqarah 2:31-37'),
    QuizQ(
        'Who is the last prophet?',
        ['Isa (AS)', 'Musa (AS)', 'Muhammad (peace be upon him)', 'Yahya (AS)'],
        2,
        'He is the Seal of the Prophets.',
        'Al-Ahzab 33:40'),
    QuizQ(
        'Which prophet built the Kaaba with his son Ismail (AS)?',
        ['Nuh (AS)', 'Ibrahim (AS)', 'Yaqub (AS)', 'Dawud (AS)'],
        1,
        'Ibrahim and Ismail (AS) raised the foundations of the House.',
        'Al-Baqarah 2:127'),
    QuizQ(
        'Which angel brought revelation to the prophets?',
        ['Mikail (AS)', 'Israfil (AS)', 'Jibril (AS)', 'Izrail (AS)'],
        2,
        'Jibril (AS) is the angel of revelation.',
        'Al-Baqarah 2:97'),
    QuizQ(
        'Which prophet was swallowed by a fish?',
        ['Yunus (AS)', 'Ayyub (AS)', 'Zakariyya (AS)', 'Ilyas (AS)'],
        0,
        'Yunus (AS) called upon Allah from the belly of the fish.',
        'Al-Anbiya 21:87'),
    QuizQ(
        'Which book was revealed to Prophet Dawud (AS)?',
        ['Tawrat', 'Zabur', 'Injil', 'Suhuf'],
        1,
        'The Zabur (Psalms) was given to Dawud (AS).',
        'An-Nisa 4:163'),
    QuizQ(
        'Which book was revealed to Prophet Musa (AS)?',
        ['Tawrat', 'Zabur', 'Injil', 'Quran'],
        0,
        'The Tawrat (Torah) was given to Musa (AS).',
        'Al-Maidah 5:44'),
    QuizQ(
        'Which prophet was born without a father?',
        ['Yahya (AS)', 'Isa (AS)', 'Yusuf (AS)', 'Ismail (AS)'],
        1,
        'Isa (AS) was created by the command of Allah, "Be".',
        'Al-Imran 3:59'),
    QuizQ('How many prophets are named in the Quran?', ['15', '25', '40', '99'],
        1, 'Twenty-five prophets are mentioned by name.', 'Scholarly count'),
  ],
};

/// Offline questions for a topic ("mixed" takes some from every topic).
List<QuizQ> offlineQuiz(String topic, int n, Random r) {
  final pool = topic == 'mixed' || !kQuizBank.containsKey(topic)
      ? [for (final l in kQuizBank.values) ...l]
      : List<QuizQ>.from(kQuizBank[topic]!);
  pool.shuffle(r);
  return [for (final q in pool.take(n)) localizeQuiz(q).shuffled(r)];
}
