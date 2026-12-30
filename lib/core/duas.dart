class Dua {
  final String cat, title, ar, en;
  const Dua(this.cat, this.title, this.ar, this.en);
}

class Duas {
  static const all = <Dua>[
    Dua(
        'Morning & Night',
        'On waking up',
        'ٱلْحَمْدُ لِلَّهِ ٱلَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ ٱلنُّشُورُ',
        'All praise is for Allah who gave us life after causing us to die, and to Him is the resurrection.'),
    Dua(
        'Morning & Night',
        'Before sleeping',
        'بِاسْمِكَ ٱللَّهُمَّ أَمُوتُ وَأَحْيَا',
        'In Your name, O Allah, I die and I live.'),
    Dua('Food', 'Before eating', 'بِسْمِ ٱللَّهِ', 'In the name of Allah.'),
    Dua(
        'Food',
        'After eating',
        'ٱلْحَمْدُ لِلَّهِ ٱلَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
        'All praise is for Allah who fed us, gave us drink, and made us Muslims.'),
    Dua(
        'Home',
        'Entering the home',
        'بِسْمِ ٱللَّهِ وَلَجْنَا، وَبِسْمِ ٱللَّهِ خَرَجْنَا، وَعَلَى رَبِّنَا تَوَكَّلْنَا',
        'In the name of Allah we enter, in the name of Allah we leave, and upon our Lord we rely.'),
    Dua(
        'Home',
        'Leaving the home',
        'بِسْمِ ٱللَّهِ تَوَكَّلْتُ عَلَى ٱللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّهِ',
        'In the name of Allah, I rely on Allah; there is no power nor might except with Allah.'),
    Dua(
        'Mosque',
        'Entering the mosque',
        'ٱللَّهُمَّ ٱفْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
        'O Allah, open for me the doors of Your mercy.'),
    Dua(
        'Mosque',
        'Leaving the mosque',
        'ٱللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ',
        'O Allah, I ask You of Your bounty.'),
    Dua(
        'Travel',
        'Travelling',
        'سُبْحَانَ ٱلَّذِي سَخَّرَ لَنَا هَٰذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَىٰ رَبِّنَا لَمُنقَلِبُونَ',
        'Glory to Him who subjected this to us, and we could never have it by our efforts. Indeed, to our Lord we will return. (Quran 43:13-14)'),
    Dua(
        'Hardship',
        'In distress',
        'لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ ٱلظَّالِمِينَ',
        'There is no god but You; glory be to You. Indeed, I have been of the wrongdoers. (Quran 21:87)'),
    Dua('Knowledge', 'For knowledge', 'رَّبِّ زِدْنِي عِلْمًا',
        'My Lord, increase me in knowledge. (Quran 20:114)'),
    Dua(
        'Family',
        'For parents',
        'رَّبِّ ٱرْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
        'My Lord, have mercy upon them as they brought me up when I was small. (Quran 17:24)'),
    Dua(
        'General',
        'Good in both worlds',
        'رَبَّنَا آتِنَا فِي ٱلدُّنْيَا حَسَنَةً وَفِي ٱلْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ ٱلنَّارِ',
        'Our Lord, give us good in this world and good in the Hereafter, and protect us from the punishment of the Fire. (Quran 2:201)'),
    Dua(
        'Ramadan',
        'Breaking the fast',
        'ذَهَبَ ٱلظَّمَأُ وَٱبْتَلَّتِ ٱلْعُرُوقُ وَثَبَتَ ٱلْأَجْرُ إِنْ شَاءَ ٱللَّهُ',
        'The thirst is gone, the veins are moist, and the reward is confirmed, if Allah wills.'),
  ];

  static Dua today() {
    final d = DateTime.now();
    return all[d.difference(DateTime(d.year, 1, 1)).inDays % all.length];
  }
}
