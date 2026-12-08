import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================================
// 1. DATA MODELS & 51-TRACK GITHUB RELEASE CATALOG (NillBroun/Tasbih)
// ============================================================================

enum RuqyahSectionType { audio, ayat }

class RuqyahCatalogItem {
  final String id;
  final String fileName;
  final String titleBn;
  final String titleEn;
  final String subtitle;
  final String sizeLabel;
  final RuqyahSectionType section;

  const RuqyahCatalogItem({
    required this.id,
    required this.fileName,
    required this.titleBn,
    required this.titleEn,
    required this.subtitle,
    required this.sizeLabel,
    required this.section,
  });

  String get downloadUrl =>
      'https://github.com/NillBroun/Tasbih/releases/download/ruqyah_v1/$fileName';
}

class CustomImportedTrack {
  final String id;
  final String title;
  final String subtitle;
  final String localPath;
  final String sizeLabel;
  final RuqyahSectionType section;

  const CustomImportedTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.localPath,
    required this.sizeLabel,
    required this.section,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'localPath': localPath,
        'sizeLabel': sizeLabel,
        'section': section == RuqyahSectionType.audio ? 'audio' : 'ayat',
      };

  factory CustomImportedTrack.fromJson(Map<String, dynamic> j) =>
      CustomImportedTrack(
        id: j['id']?.toString() ?? '',
        title: j['title']?.toString() ?? 'Imported Audio',
        subtitle: j['subtitle']?.toString() ?? 'Local Audio File',
        localPath: j['localPath']?.toString() ?? '',
        sizeLabel: j['sizeLabel']?.toString() ?? '',
        section: j['section'] == 'ayat'
            ? RuqyahSectionType.ayat
            : RuqyahSectionType.audio,
      );
}

class PlayableRuqyahTrack {
  final String id;
  final String title;
  final String subtitle;
  final String localPath;
  final String sizeLabel;
  final bool isCustom;
  final RuqyahSectionType section;

  const PlayableRuqyahTrack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.localPath,
    required this.sizeLabel,
    required this.isCustom,
    required this.section,
  });
}

const List<RuqyahCatalogItem> kRuqyahCatalog = [
  // --- 33 RUQYAH AUDIO TRACKS (1.mp3 - 33.mp3) ---
  RuqyahCatalogItem(
    id: 'r_1',
    fileName: '1.mp3',
    titleBn: '১. সাধারণ রুকইয়াহ (বড়)',
    titleEn: 'General Ruqyah (Extended)',
    subtitle: 'সম্পূর্ণ সুরক্ষা ও আত্মিক প্রশান্তি • ৪২ মিনিট',
    sizeLabel: '9.6 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_2',
    fileName: '2.mp3',
    titleBn: '২. সাধারণ রুকইয়াহ (শাইখ সুদাইস ও শুরাইম)',
    titleEn: 'General Ruqyah (Sudais & Shuraim)',
    subtitle: 'হারামাইন ইমামদের তিলাওয়াত • ৭০ মিনিট',
    sizeLabel: '16.2 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_3',
    fileName: '3.mp3',
    titleBn: '৩. বদনজর ও হিংসার রুকইয়াহ (১)',
    titleEn: 'Evil Eye & Envy Ruqyah (Part 1)',
    subtitle: 'বদনজর ও হাসাদ থেকে মুক্তির তিলাওয়াত',
    sizeLabel: '11.4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_4',
    fileName: '4.mp3',
    titleBn: '৪. বদনজর ও হিংসার রুকইয়াহ (২)',
    titleEn: 'Evil Eye & Envy Ruqyah (Part 2)',
    subtitle: 'দীর্ঘমেয়াদী বদনজর নিরাময় তিলাওয়াত',
    sizeLabel: '14.8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_5',
    fileName: '5.mp3',
    titleBn: '৫. জাদু ধ্বংসের রুকইয়াহ (সিহর ১)',
    titleEn: 'Black Magic Destruction Ruqyah (1)',
    subtitle: 'সব ধরনের জাদু নষ্ট করার আয়াতসমূহ',
    sizeLabel: '13.5 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_6',
    fileName: '6.mp3',
    titleBn: '৬. জাদু ধ্বংসের রুকইয়াহ (সিহর ২)',
    titleEn: 'Black Magic Destruction Ruqyah (2)',
    subtitle: 'পুরনো ও কঠিন জাদু কাটার বিশেষ রুকইয়াহ',
    sizeLabel: '15.1 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_7',
    fileName: '7.mp3',
    titleBn: '৭. খাওয়ানো বা পান করানো জাদুর রুকইয়াহ',
    titleEn: 'Ingested Magic (Sihr Ma’kul) Ruqyah',
    subtitle: 'পেটের ভেতরের জাদুর প্রভাব নষ্ট করার তিলাওয়াত',
    sizeLabel: '12.0 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_8',
    fileName: '8.mp3',
    titleBn: '৮. জিন ও আছর দূরীকরণের রুকইয়াহ (১)',
    titleEn: 'Jinn & Possession Ruqyah (Part 1)',
    subtitle: 'জিনের আছর ও ভয়ভীতি দূর করার তিলাওয়াত',
    sizeLabel: '14.2 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_9',
    fileName: '9.mp3',
    titleBn: '৯. জিন ও আছর দূরীকরণের রুকইয়াহ (২)',
    titleEn: 'Jinn & Possession Ruqyah (Part 2)',
    subtitle: 'শক্তিশালী আছর ও অস্থিরতা প্রশমন',
    sizeLabel: '16.0 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_10',
    fileName: '10.mp3',
    titleBn: '১০. জ্বালিয়ে দেওয়ার আয়াত (আয়াতুল হারক)',
    titleEn: 'Ayatul Harq (Burning Verses)',
    subtitle: 'অবাধ্য শয়তান ও জিনের বিরুদ্ধে তীব্র তিলাওয়াত',
    sizeLabel: '18.4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_11',
    fileName: '11.mp3',
    titleBn: '১১. কঠিন শাস্তির আয়াতসমূহ (আয়াতুল আযাব)',
    titleEn: 'Ayatul Adhab (Verses of Warning)',
    subtitle: 'শয়তানের কুমন্ত্রণা ও প্রভাব দমনে কার্যকর',
    sizeLabel: '13.9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_12',
    fileName: '12.mp3',
    titleBn: '১২. শাইখ মিশারি রশিদ আল-আফাসি রুকইয়াহ',
    titleEn: 'Ruqyah by Mishary Rashid Alafasy',
    subtitle: 'সুমধুর কণ্ঠে পূর্ণাঙ্গ রুকইয়াহ শারইয়্যাহ',
    sizeLabel: '19.2 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_13',
    fileName: '13.mp3',
    titleBn: '১৩. শাইখ সাদ আল-গামিদি রুকইয়াহ',
    titleEn: 'Ruqyah by Saad Al-Ghamdi',
    subtitle: 'প্রশান্তিদায়ক পূর্ণাঙ্গ রুকইয়াহ তিলাওয়াত',
    sizeLabel: '17.5 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_14',
    fileName: '14.mp3',
    titleBn: '১৪. শাইখ মাহের আল-মুয়াইকলি রুকইয়াহ',
    titleEn: 'Ruqyah by Maher Al-Muaiqly',
    subtitle: 'মসজিদুল হারামের ইমামের কণ্ঠে রুকইয়াহ',
    sizeLabel: '15.8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_15',
    fileName: '15.mp3',
    titleBn: '১৫. শাইখ ইয়াসির আল-দোসারি রুকইয়াহ',
    titleEn: 'Ruqyah by Yasser Al-Dosari',
    subtitle: 'আবেগঘন ও প্রভাবশালী রুকইয়াহ তিলাওয়াত',
    sizeLabel: '16.7 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_16',
    fileName: '16.mp3',
    titleBn: '১৬. শাইখ নাসের আল-কাতামি রুকইয়াহ',
    titleEn: 'Ruqyah by Nasser Al-Qatami',
    subtitle: 'গভীর প্রভাবশালী কুরআনিক রুকইয়াহ',
    sizeLabel: '14.6 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_17',
    fileName: '17.mp3',
    titleBn: '১৭. শাইখ আহমদ আল-আজমি রুকইয়াহ',
    titleEn: 'Ruqyah by Ahmed Al-Ajmi',
    subtitle: 'পরিবার ও ঘরের সুরক্ষায় পূর্ণাঙ্গ রুকইয়াহ',
    sizeLabel: '15.3 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_18',
    fileName: '18.mp3',
    titleBn: '১৮. শাইখ খালিদ আল-জালিল রুকইয়াহ',
    titleEn: 'Ruqyah by Khalid Al-Jaleel',
    subtitle: 'হৃদয়স্পর্শী তিলাওয়াতে রুকইয়াহ',
    sizeLabel: '13.2 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_19',
    fileName: '19.mp3',
    titleBn: '১৯. শাইখ ইদ্রিস আবকার রুকইয়াহ',
    titleEn: 'Ruqyah by Idris Abkar',
    subtitle: 'শক্তিশালী কণ্ঠে জাদু ও বদনজরের রুকইয়াহ',
    sizeLabel: '17.1 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_20',
    fileName: '20.mp3',
    titleBn: '২০. শাইখ ফারেস আব্বাদ রুকইয়াহ',
    titleEn: 'Ruqyah by Fares Abbad',
    subtitle: 'স্পষ্ট ও ধীরস্থির তিলাওয়াতে রুকইয়াহ',
    sizeLabel: '14.9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_21',
    fileName: '21.mp3',
    titleBn: '২১. ঘর ও পরিবারের সুরক্ষার রুকইয়াহ',
    titleEn: 'Home & Family Protection Ruqyah',
    subtitle: 'ঘরের অশান্তি ও কুপ্রভাব দূর করার তিলাওয়াত',
    sizeLabel: '12.8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_22',
    fileName: '22.mp3',
    titleBn: '২২. শিশুদের সুরক্ষা ও কান্নার রুকইয়াহ',
    titleEn: 'Ruqyah for Children & Infants',
    subtitle: 'শিশুদের বদনজর ও ভয় থেকে সুরক্ষা',
    sizeLabel: '8.4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_23',
    fileName: '23.mp3',
    titleBn: '২৩. মানসিক প্রশান্তি ও দুশ্চিন্তা মুক্তির রুকইয়াহ',
    titleEn: 'Peace of Mind & Anxiety Relief Ruqyah',
    subtitle: 'অস্থিরতা, ভয় ও বিষণ্ণতা দূর করার আয়াত',
    sizeLabel: '11.2 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_24',
    fileName: '24.mp3',
    titleBn: '২৪. সুনিদ্রা ও দুঃস্বপ্ন প্রতিরোধের রুকইয়াহ',
    titleEn: 'Deep Sleep & Nightmare Protection',
    subtitle: 'ঘুমের আগে শোনার জন্য প্রশান্তিদায়ক রুকইয়াহ',
    sizeLabel: '10.5 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_25',
    fileName: '25.mp3',
    titleBn: '২৫. শারীরিক সুস্থতা ও শিফার রুকইয়াহ',
    titleEn: 'Physical Healing & Shifa Ruqyah',
    subtitle: 'রোগমুক্তি ও আরোগ্যের কুরআনিক আয়াত',
    sizeLabel: '12.4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_26',
    fileName: '26.mp3',
    titleBn: '২৬. রিজিক ও বরকতের রুকইয়াহ',
    titleEn: 'Rizq & Barakah Ruqyah',
    subtitle: 'ব্যবসা ও রিজিকের বাধা দূর করার তিলাওয়াত',
    sizeLabel: '11.9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_27',
    fileName: '27.mp3',
    titleBn: '২৭. বিবাহ ও পারিবারিক বন্ধনের রুকইয়াহ',
    titleEn: 'Marriage & Family Harmony Ruqyah',
    subtitle: 'বিবাহের বাধা ও দাম্পত্য অশান্তি দূরীকরণ',
    sizeLabel: '13.7 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_28',
    fileName: '28.mp3',
    titleBn: '২৮. ওয়াসওয়াসা ও কুমন্ত্রণা দূরীকরণের রুকইয়াহ',
    titleEn: 'Anti-Waswasa (Whispering) Ruqyah',
    subtitle: 'মনের সন্দেহ ও শয়তানের কুমন্ত্রণা থেকে মুক্তি',
    sizeLabel: '9.8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_29',
    fileName: '29.mp3',
    titleBn: '২৯. সংক্ষিপ্ত দৈনিক রুকইয়াহ (১৫ মিনিট)',
    titleEn: 'Daily Short Ruqyah (15 Mins)',
    subtitle: 'প্রতিদিন সকাল-সন্ধ্যা শোনার সংক্ষিপ্ত রুকইয়াহ',
    sizeLabel: '6.9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_30',
    fileName: '30.mp3',
    titleBn: '৩০. সাধারণ রুকইয়াহ — শাইখ মুহাইসিনী',
    titleEn: 'General Ruqyah — Sheikh Muhaisany',
    subtitle: 'শাইখ মুহাম্মদ আল-মুহাইসিনী • ৪৫ মিনিট',
    sizeLabel: '8.0 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_31',
    fileName: '31.mp3',
    titleBn: '৩১. খালিদ হিবশির মুখতাসার (Short)',
    titleEn: 'Khalid Hibshi Mukhtasar (Short)',
    subtitle: 'সংক্ষিপ্ত ও অত্যন্ত কার্যকর রুকইয়াহ • ২৩ মিনিট',
    sizeLabel: '7.0 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_32',
    fileName: '32.mp3',
    titleBn: '৩২. ধমকের সুরে তিলাওয়াত (With Force)',
    titleEn: 'Recitation With Force (Dhamak)',
    subtitle: 'কঠোর সতর্কতামূলক রুকইয়াহ তিলাওয়াত • ৩৯ মিনিট',
    sizeLabel: '15.0 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_33',
    fileName: '33.mp3',
    titleBn: '৩৩. জাদু ধ্বংসের দোয়া',
    titleEn: 'Dua for Destroying Black Magic',
    subtitle: 'জাদু নষ্ট করার মাসনূন দোয়া ও মুনাজাত • ৫ মিনিট',
    sizeLabel: '2.5 MB',
    section: RuqyahSectionType.audio,
  ),

  // --- 18 RUQYAH AYAT & SURAH TRACKS ---
  RuqyahCatalogItem(
    id: 'a_1',
    fileName: 'al_fatihah.mp3',
    titleBn: '১. সূরা আল-ফাতিহা (Surah Al-Fatihah)',
    titleEn: 'Surah Al-Fatihah (1:1-7)',
    subtitle: 'উম্মুল কুরআন ও সর্বরোগের শিফা',
    sizeLabel: '816 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_2',
    fileName: 'al_baqarah.mp3',
    titleBn: '২. সূরা আল-বাকারা পূর্ণাঙ্গ (Surah Al-Baqarah)',
    titleEn: 'Full Surah Al-Baqarah (2:1-286)',
    subtitle: 'ঘর থেকে শয়তান ও জাদু বিতাড়নের সর্বশ্রেষ্ঠ সূরা',
    sizeLabel: '115.6 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_3',
    fileName: 'al_baqarah_ayat_255_to_257.mp3',
    titleBn: '৩. আয়াতুল কুরসি ও পরবর্তী ২ আয়াত (২৫৫–২৫৭)',
    titleEn: 'Ayatul Kursi & Verses 255-257',
    subtitle: 'সর্বশ্রেষ্ঠ সুরক্ষা আয়াত (সূরা আল-বাকারা)',
    sizeLabel: '3.7 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_4',
    fileName: 'al_baqarah_last_2_ayats.mp3',
    titleBn: '৪. সূরা আল-বাকারার শেষ দুই আয়াত (২৮৫–২৮৬)',
    titleEn: 'Last 2 Ayats of Al-Baqarah (285-286)',
    subtitle: 'রাতের সুরক্ষায় যথেষ্ট হওয়া দুই আয়াত (আমানার রাসূলু)',
    sizeLabel: '2.3 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_5',
    fileName: 'al_araf_ayat_117_122.mp3',
    titleBn: '৫. সূরা আল-আ\'রাফ (১১৭–১২২ আয়াত)',
    titleEn: 'Surah Al-A\'raf (117-122)',
    subtitle: 'মূসা (আ.)-এর লাঠি ও জাদুকরদের পরাজয়ের আয়াত',
    sizeLabel: '1.1 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_6',
    fileName: 'yunus_ayat_81_82.mp3',
    titleBn: '৬. সূরা ইউনুস (৮১–৮২ আয়াত)',
    titleEn: 'Surah Yunus (81-82)',
    subtitle: 'আল্লাহ জাদুকে অবশ্যই অকার্যকর করে দেবেন',
    sizeLabel: '771 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_7',
    fileName: 'al_kahf_ayat_1_10.mp3',
    titleBn: '৭. সূরা আল-কাহফ (১–১০ আয়াত)',
    titleEn: 'Surah Al-Kahf (1-10)',
    subtitle: 'ফিতনা ও দাজ্জালের অনিষ্ট থেকে সুরক্ষার ১০ আয়াত',
    sizeLabel: '2.9 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_8',
    fileName: 'ta_ha_ayat_69.mp3',
    titleBn: '৮. সূরা ত্ব-হা (৬৯ আয়াত)',
    titleEn: 'Surah Ta-Ha (69)',
    subtitle: 'জাদুকর যেখানেই আসুক সফল হবে না',
    sizeLabel: '358 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_9',
    fileName: 'al_ahzab_31-35.m4a',
    titleBn: '৯. সূরা আল-আহযাব (৩১–৩৫ আয়াত)',
    titleEn: 'Surah Al-Ahzab (31-35)',
    subtitle: 'পবিত্রতা, তাকওয়া ও আত্মিক দৃঢ়তার আয়াতসমূহ',
    sizeLabel: '3.0 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_10',
    fileName: 'al_waqiah.mp3',
    titleBn: '১০. সূরা আল-ওয়াকিয়াহ (Surah Al-Waqiah)',
    titleEn: 'Full Surah Al-Waqiah (56)',
    subtitle: 'দারিদ্র্য মুক্তি ও রিজিকের বরকতের সূরা',
    sizeLabel: '10.9 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_11',
    fileName: 'al_mulk.mp3',
    titleBn: '১১. সূরা আল-মুলক (Surah Al-Mulk)',
    titleEn: 'Full Surah Al-Mulk (67)',
    subtitle: 'কবরের আযাব থেকে রক্ষাকারী সূরা',
    sizeLabel: '7.0 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_12',
    fileName: 'surah_zilzal_to_nas.mp3',
    titleBn: '১২. সূরা যিলযাল থেকে সূরা আন-নাস পর্যন্ত',
    titleEn: 'Surah Az-Zalzalah to An-Nas',
    subtitle: 'শেষ ১৬টি ছোট সূরার ধারাবাহিক তিলাওয়াত',
    sizeLabel: '4.7 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_13',
    fileName: 'al_kafirun.mp3',
    titleBn: '১৩. সূরা আল-কাফিরুন (Surah Al-Kafirun)',
    titleEn: 'Surah Al-Kafirun (109)',
    subtitle: 'শিরক থেকে মুক্ত থাকার ঘোষণা (৪ কুল)',
    sizeLabel: '853 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_14',
    fileName: 'al_ikhlas.mp3',
    titleBn: '১৪. সূরা আল-ইখলাস (Surah Al-Ikhlas)',
    titleEn: 'Surah Al-Ikhlas (112)',
    subtitle: 'তাওহীদের পূর্ণতা ও এক-তৃতীয়াংশ কুরআনের সমতুল্য',
    sizeLabel: '344 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_15',
    fileName: 'al_falaq.mp3',
    titleBn: '১৫. সূরা আল-ফালাক (Surah Al-Falaq)',
    titleEn: 'Surah Al-Falaq (113)',
    subtitle: 'বদনজর ও জাদুকরদের অনিষ্ট থেকে আশ্রয় প্রার্থনা',
    sizeLabel: '521 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_16',
    fileName: 'an_nas.mp3',
    titleBn: '১৬. সূরা আন-নাস (Surah An-Nas)',
    titleEn: 'Surah An-Nas (114)',
    subtitle: 'জিন ও মানুষের কুমন্ত্রণা থেকে আশ্রয় প্রার্থনা',
    sizeLabel: '787 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_17',
    fileName: 'ayat_shifa.mp3',
    titleBn: '১৭. আয়াতুশ শিফা (Ayatush Shifa)',
    titleEn: '6 Verses of Healing (Ayatush Shifa)',
    subtitle: 'কুরআনের ৬টি আরোগ্য দানকারী আয়াত',
    sizeLabel: '1.6 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_18',
    fileName: 'ayatus_sakinah.mp3',
    titleBn: '১৮. আয়াতুস সাকিনাহ (Ayatus Sakinah)',
    titleEn: '6 Verses of Tranquility',
    subtitle: 'হৃদয়ের অস্থিরতা ও ভয় দূর করে প্রশান্তি আনার ৬ আয়াত',
    sizeLabel: '4.1 MB',
    section: RuqyahSectionType.ayat,
  ),
];

// ============================================================================
// 2. SINGLETON BACKGROUND DOWNLOAD & MEDIA ENGINE (PERSISTS ACROSS BACK NAV)
// ============================================================================

class RuqyahService extends ChangeNotifier {
  RuqyahService._();
  static final RuqyahService instance = RuqyahService._();

  static const MethodChannel _channel = MethodChannel('com.ahm.tasbih/ruqyah');

  bool _initialized = false;
  Directory? _ruqyahDir;

  final Set<String> _downloadedIds = {};
  final Map<String, double> _downloadProgress = {}; // 0.0 - 1.0
  final List<String> _downloadQueue = [];
  bool _isDownloadingWorkerRunning = false;

  List<CustomImportedTrack> _customTracks = [];

  // Playback snapshot polled from native foreground service
  bool isActive = false;
  bool isPlaying = false;
  int currentIndex = 0;
  int totalTracks = 0;
  String currentPath = '';
  String currentTitle = '';
  String currentSubtitle = '';
  int positionMs = 0;
  int durationMs = 0;
  String repeatMode = 'sequence'; // single, loop_one, sequence, loop_all
  Timer? _pollTimer;

  Set<String> get downloadedIds => _downloadedIds;
  Map<String, double> get downloadProgress => _downloadProgress;
  List<String> get downloadQueue => _downloadQueue;
  List<CustomImportedTrack> get customTracks => _customTracks;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final docDir = await getApplicationDocumentsDirectory();
    _ruqyahDir = Directory('${docDir.path}/ruqyah_audio');
    if (!await _ruqyahDir!.exists()) {
      await _ruqyahDir!.create(recursive: true);
    }

    final prefs = await SharedPreferences.getInstance();
    final rawCustom = prefs.getString('ruqyah_custom_tracks_v1');
    if (rawCustom != null) {
      try {
        final decoded = jsonDecode(rawCustom) as List;
        _customTracks = decoded
            .map((e) => CustomImportedTrack.fromJson(e))
            .where((t) => File(t.localPath).existsSync())
            .toList();
      } catch (_) {}
    }

    await scanDownloadedFiles();

    _pollTimer = Timer.periodic(const Duration(milliseconds: 600), (_) {
      _syncNativePlaybackState();
    });
  }

  Future<void> scanDownloadedFiles() async {
    if (_ruqyahDir == null) return;
    _downloadedIds.clear();
    for (final item in kRuqyahCatalog) {
      final f = File('${_ruqyahDir!.path}/${item.fileName}');
      if (await f.exists() && await f.length() > 1024) {
        _downloadedIds.add(item.id);
      }
    }
    notifyListeners();
  }

  String localPathForCatalog(RuqyahCatalogItem item) {
    return '${_ruqyahDir!.path}/${item.fileName}';
  }

  bool isDownloaded(String id) => _downloadedIds.contains(id);
  bool isQueuedOrDownloading(String id) =>
      _downloadProgress.containsKey(id) || _downloadQueue.contains(id);

  // Enqueue item for sequential background download (continues even if user navigates back)
  void enqueueDownload(RuqyahCatalogItem item) {
    if (isDownloaded(item.id) || isQueuedOrDownloading(item.id)) return;
    _downloadQueue.add(item.id);
    _downloadProgress[item.id] = 0.0;
    notifyListeners();
    _processDownloadQueue();
  }

  void cancelDownload(String id) {
    _downloadQueue.remove(id);
    _downloadProgress.remove(id);
    notifyListeners();
  }

  Future<void> _processDownloadQueue() async {
    if (_isDownloadingWorkerRunning) return;
    _isDownloadingWorkerRunning = true;

    while (_downloadQueue.isNotEmpty) {
      final id = _downloadQueue.removeAt(0);
      if (!_downloadProgress.containsKey(id)) continue;

      final item = kRuqyahCatalog.firstWhere(
        (e) => e.id == id,
        orElse: () => kRuqyahCatalog.first,
      );
      if (item.id != id) {
        _downloadProgress.remove(id);
        notifyListeners();
        continue;
      }

      final tempFile = File('${_ruqyahDir!.path}/${item.fileName}.part');
      final finalFile = File('${_ruqyahDir!.path}/${item.fileName}');
      final client = HttpClient();

      try {
        final request = await client.getUrl(Uri.parse(item.downloadUrl));
        final response = await request.close();

        if (response.statusCode == 200) {
          final totalBytes = response.contentLength;
          int receivedBytes = 0;
          final sink = tempFile.openWrite();

          await for (final chunk in response) {
            if (!_downloadProgress.containsKey(id)) {
              // User cancelled mid-download
              await sink.close();
              if (await tempFile.exists()) await tempFile.delete();
              break;
            }
            sink.add(chunk);
            receivedBytes += chunk.length;
            if (totalBytes > 0) {
              _downloadProgress[id] =
                  (receivedBytes / totalBytes).clamp(0.01, 0.99);
            } else {
              _downloadProgress[id] = 0.5;
            }
            notifyListeners();
          }

          if (_downloadProgress.containsKey(id)) {
            await sink.flush();
            await sink.close();
            if (await finalFile.exists()) await finalFile.delete();
            await tempFile.rename(finalFile.path);
            _downloadedIds.add(id);
          }
        }
      } catch (_) {
        if (await tempFile.exists()) {
          try {
            await tempFile.delete();
          } catch (_) {}
        }
      } finally {
        client.close(force: true);
        _downloadProgress.remove(id);
        notifyListeners();
      }
    }

    _isDownloadingWorkerRunning = false;
  }

  // Import local audio file from device storage into Ruqyah Audio or Ruqyah Ayat
  Future<bool> importLocalAudio(RuqyahSectionType section) async {
    await init();
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'm4a', 'wav', 'ogg', 'aac'],
    );
    if (result == null || result.files.isEmpty) return false;

    final picked = result.files.first;
    final srcPath = picked.path;
    if (srcPath == null) return false;

    final srcFile = File(srcPath);
    if (!await srcFile.exists()) return false;

    final ts = DateTime.now().millisecondsSinceEpoch;
    final ext = picked.extension ?? 'mp3';
    final destFile = File('${_ruqyahDir!.path}/custom_$ts.$ext');
    await srcFile.copy(destFile.path);

    final bytes = await destFile.length();
    final sizeLabel = bytes >= 1024 * 1024
        ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
        : '${(bytes / 1024).round()} KB';

    final rawName = picked.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    final track = CustomImportedTrack(
      id: 'custom_$ts',
      title: rawName,
      subtitle: 'Imported Audio • $sizeLabel',
      localPath: destFile.path,
      sizeLabel: sizeLabel,
      section: section,
    );

    _customTracks.insert(0, track);
    await _saveCustomTracks();
    notifyListeners();
    return true;
  }

  Future<void> deleteTrack(PlayableRuqyahTrack track) async {
    if (currentPath == track.localPath && isActive) {
      await stop();
    }
    try {
      final f = File(track.localPath);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}

    if (track.isCustom) {
      _customTracks.removeWhere((c) => c.id == track.id);
      await _saveCustomTracks();
    } else {
      _downloadedIds.remove(track.id);
    }
    notifyListeners();
  }

  Future<void> _saveCustomTracks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'ruqyah_custom_tracks_v1',
      jsonEncode(_customTracks.map((e) => e.toJson()).toList()),
    );
  }

  List<PlayableRuqyahTrack> getOfflineTracksForSection(
      RuqyahSectionType section) {
    final List<PlayableRuqyahTrack> list = [];

    // Custom imported tracks appear first
    for (final c in _customTracks.where((t) => t.section == section)) {
      if (File(c.localPath).existsSync()) {
        list.add(PlayableRuqyahTrack(
          id: c.id,
          title: c.title,
          subtitle: c.subtitle,
          localPath: c.localPath,
          sizeLabel: c.sizeLabel,
          isCustom: true,
          section: section,
        ));
      }
    }

    // Downloaded catalog tracks
    for (final item in kRuqyahCatalog.where((t) => t.section == section)) {
      if (_downloadedIds.contains(item.id)) {
        list.add(PlayableRuqyahTrack(
          id: item.id,
          title: item.titleBn,
          subtitle: item.subtitle,
          localPath: localPathForCatalog(item),
          sizeLabel: item.sizeLabel,
          isCustom: false,
          section: section,
        ));
      }
    }
    return list;
  }

  // Native Foreground Media Service Controls
  Future<void> playPlaylist({
    required List<PlayableRuqyahTrack> tracks,
    int startIndex = 0,
    String mode = 'sequence',
  }) async {
    if (tracks.isEmpty) return;
    await _channel.invokeMethod('playPlaylist', {
      'paths': tracks.map((t) => t.localPath).toList(),
      'titles': tracks.map((t) => t.title).toList(),
      'subtitles': tracks.map((t) => t.subtitle).toList(),
      'startIndex': startIndex,
      'repeatMode': mode,
    });
    await _syncNativePlaybackState();
  }

  Future<void> togglePlayPause() async {
    await _channel.invokeMethod('togglePlayPause');
    await _syncNativePlaybackState();
  }

  Future<void> next() async {
    await _channel.invokeMethod('next');
    await _syncNativePlaybackState();
  }

  Future<void> previous() async {
    await _channel.invokeMethod('previous');
    await _syncNativePlaybackState();
  }

  Future<void> seekTo(int ms) async {
    await _channel.invokeMethod('seekTo', {'positionMs': ms});
    await _syncNativePlaybackState();
  }

  Future<void> setRepeatMode(String mode) async {
    repeatMode = mode;
    await _channel.invokeMethod('setRepeatMode', {'repeatMode': mode});
    notifyListeners();
  }

  Future<void> stop() async {
    await _channel.invokeMethod('stop');
    isActive = false;
    isPlaying = false;
    notifyListeners();
  }

  Future<void> _syncNativePlaybackState() async {
    try {
      final res = await _channel.invokeMethod('getPlaybackState');
      if (res is Map) {
        final newActive = res['isActive'] == true;
        final newPlaying = res['isPlaying'] == true;
        final newIdx = (res['currentIndex'] as num?)?.toInt() ?? 0;
        final newTotal = (res['totalTracks'] as num?)?.toInt() ?? 0;
        final newPath = res['currentPath']?.toString() ?? '';
        final newTitle = res['currentTitle']?.toString() ?? '';
        final newSub = res['currentSubtitle']?.toString() ?? '';
        final newPos = (res['positionMs'] as num?)?.toInt() ?? 0;
        final newDur = (res['durationMs'] as num?)?.toInt() ?? 0;
        final newMode = res['repeatMode']?.toString() ?? repeatMode;

        if (newActive != isActive ||
            newPlaying != isPlaying ||
            newIdx != currentIndex ||
            newPath != currentPath ||
            (newPos - positionMs).abs() >= 400 ||
            newMode != repeatMode) {
          isActive = newActive;
          isPlaying = newPlaying;
          currentIndex = newIdx;
          totalTracks = newTotal;
          currentPath = newPath;
          currentTitle = newTitle;
          currentSubtitle = newSub;
          positionMs = newPos;
          durationMs = newDur;
          repeatMode = newMode;
          notifyListeners();
        }
      }
    } catch (_) {}
  }
}

// ============================================================================
// 3. CODE-GENERATED ISLAMIC GEOMETRIC COVER ART (ZERO IMAGE ASSETS)
// ============================================================================

class RuqyahGeometricCover extends StatelessWidget {
  final double size;
  final bool isPlaying;

  const RuqyahGeometricCover({
    super.key,
    this.size = 190,
    this.isPlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF064E3B),
            Color(0xFF022C22),
            Color(0xFF0F172A),
          ],
        ),
        border: Border.all(
          width: 2.0,
          color: const Color(0xFFD97706).withOpacity(0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF059669).withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.15),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _IslamicStarPainter(),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'الرُّقْيَةُ الشَّرْعِيَّةُ',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: size * 0.145,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFFDE68A),
                      shadows: const [
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: size * 0.04),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706).withOpacity(0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        width: 1,
                        color: const Color(0xFFFBBF24).withOpacity(0.55),
                      ),
                    ),
                    child: Text(
                      isPlaying ? '● RECITING NOW' : 'RUQYAH SHARI\'AH',
                      style: TextStyle(
                        fontSize: size * 0.055,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: const Color(0xFFFDE68A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IslamicStarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintGold = Paint()
      ..color = const Color(0xFFFBBF24).withOpacity(0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final rOuter = size.width * 0.43;
    final rInner = size.width * 0.31;

    // 8-pointed Rub el Hizb geometric star
    for (int rot = 0; rot < 2; rot++) {
      final path = Path();
      final offsetAngle = rot * (math.pi / 4);
      for (int i = 0; i < 4; i++) {
        final angle = offsetAngle + i * (math.pi / 2);
        final x = center.dx + rOuter * math.cos(angle);
        final y = center.dy + rOuter * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, paintGold);
    }

    canvas.drawCircle(center, rInner, paintGold);
    canvas.drawCircle(center, rOuter * 0.96, paintGold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// 4. MAIN RUQYAH HUB SCREEN (2 SECTIONS + BOTTOM-RIGHT DOWNLOAD BUTTON)
// ============================================================================

class RuqyahMainScreen extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color primaryText;
  final Color secondaryText;
  final Color accentEmerald;

  const RuqyahMainScreen({
    super.key,
    required this.bgColor,
    required this.cardColor,
    required this.primaryText,
    required this.secondaryText,
    required this.accentEmerald,
  });

  @override
  State<RuqyahMainScreen> createState() => _RuqyahMainScreenState();
}

class _RuqyahMainScreenState extends State<RuqyahMainScreen> {
  final RuqyahService _service = RuqyahService.instance;

  @override
  void initState() {
    super.initState();
    _service.init();
    _service.addListener(_onServiceChanged);
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final audioTracks =
        _service.getOfflineTracksForSection(RuqyahSectionType.audio);
    final ayatTracks =
        _service.getOfflineTracksForSection(RuqyahSectionType.ayat);
    final activeDownloads = _service.downloadProgress.length;

    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: AppBar(
        backgroundColor: widget.bgColor,
        elevation: 0,
        title: Text(
          'Ruqyah Shari\'ah',
          style: TextStyle(
            color: widget.primaryText,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme: IconThemeData(color: widget.primaryText),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: widget.accentEmerald,
        foregroundColor: Colors.black,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RuqyahDownloadManagerScreen(
                bgColor: widget.bgColor,
                cardColor: widget.cardColor,
                primaryText: widget.primaryText,
                secondaryText: widget.secondaryText,
                accentEmerald: widget.accentEmerald,
              ),
            ),
          );
        },
        icon: Icon(activeDownloads > 0
            ? Icons.downloading_rounded
            : Icons.cloud_download_rounded),
        label: Text(
          activeDownloads > 0
              ? 'Downloading ($activeDownloads)...'
              : 'Download Ruqyah List',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 95),
              children: [
                // Featured Code-Generated Islamic Art Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      width: 1.5,
                      color: widget.accentEmerald.withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      RuqyahGeometricCover(
                        size: 92,
                        isPlaying: _service.isPlaying,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'কুরআন ও সুন্নাহ ভিত্তিক রুকইয়াহ',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: widget.primaryText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'প্রয়োজনীয় রুকইয়াহ অডিও ও সূরাসমূহ অফলাইনে ডাউনলোড বা ইমপোর্ট করে ব্যাকগ্রাউন্ডে শুনুন।',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                                color: widget.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Section 1: Ruqyah Audio
                _buildSectionCard(
                  icon: Icons.headphones_rounded,
                  title: 'Ruqyah Audio',
                  subtitleBn:
                      'বদনজর, জাদু, জিন ও সাধারণ রুকইয়াহ অডিও (${audioTracks.length}টি অফলাইনে আছে)',
                  badgeCount: '${audioTracks.length} Offline',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RuqyahFolderScreen(
                          section: RuqyahSectionType.audio,
                          pageTitle: 'Ruqyah Audio',
                          bgColor: widget.bgColor,
                          cardColor: widget.cardColor,
                          primaryText: widget.primaryText,
                          secondaryText: widget.secondaryText,
                          accentEmerald: widget.accentEmerald,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Section 2: Ruqyah Ayat & Surah
                _buildSectionCard(
                  icon: Icons.auto_stories_rounded,
                  title: 'Ruqyah Ayat & Surah',
                  subtitleBn:
                      'সূরা ফাতিহা, বাকারা, আয়াতুল কুরসি, ৪ কুল ও কাস্টম রিপিট সেশন (${ayatTracks.length}টি অফলাইনে আছে)',
                  badgeCount: '${ayatTracks.length} Offline',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RuqyahFolderScreen(
                          section: RuqyahSectionType.ayat,
                          pageTitle: 'Ruqyah Ayat & Surah',
                          bgColor: widget.bgColor,
                          cardColor: widget.cardColor,
                          primaryText: widget.primaryText,
                          secondaryText: widget.secondaryText,
                          accentEmerald: widget.accentEmerald,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Persistent Mini Player Bar when audio is active
          if (_service.isActive)
            RuqyahMiniPlayerBar(
              bgColor: widget.bgColor,
              cardColor: widget.cardColor,
              primaryText: widget.primaryText,
              secondaryText: widget.secondaryText,
              accentEmerald: widget.accentEmerald,
            ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String subtitleBn,
    required String badgeCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: widget.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            width: 1.5,
            color: widget.secondaryText.withOpacity(0.24),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: widget.accentEmerald.withOpacity(0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 30, color: widget.accentEmerald),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: widget.primaryText,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: widget.accentEmerald.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badgeCount,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: widget.accentEmerald,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitleBn,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: widget.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                color: widget.primaryText, size: 26),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 5. OFFLINE FOLDER SCREEN (IMPORT AUDIO, CONFIRM DELETE, YOUR CHOICE SESSION)
// ============================================================================

class RuqyahFolderScreen extends StatefulWidget {
  final RuqyahSectionType section;
  final String pageTitle;
  final Color bgColor;
  final Color cardColor;
  final Color primaryText;
  final Color secondaryText;
  final Color accentEmerald;

  const RuqyahFolderScreen({
    super.key,
    required this.section,
    required this.pageTitle,
    required this.bgColor,
    required this.cardColor,
    required this.primaryText,
    required this.secondaryText,
    required this.accentEmerald,
  });

  @override
  State<RuqyahFolderScreen> createState() => _RuqyahFolderScreenState();
}

class _RuqyahFolderScreenState extends State<RuqyahFolderScreen> {
  final RuqyahService _service = RuqyahService.instance;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onUpdate);
  }

  @override
  void dispose() {
    _service.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  void _confirmDelete(PlayableRuqyahTrack track) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: widget.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
              width: 1.5, color: widget.secondaryText.withOpacity(0.25)),
        ),
        title: Text(
          'অডিও ডিলিট করবেন?',
          style: TextStyle(
              color: widget.primaryText, fontWeight: FontWeight.w900),
        ),
        content: Text(
          'আপনি কি নিশ্চিতভাবে "${track.title}" ফাইলটি ডিভাইস থেকে ডিলিট করতে চান?',
          style: TextStyle(
              color: widget.secondaryText, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text('Cancel',
                style: TextStyle(
                    color: widget.secondaryText, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dCtx);
              await _service.deleteTrack(track);
            },
            child: const Text('Delete',
                style: TextStyle(
                    color: Color(0xFFFB7185), fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _openYourChoiceBuilder(List<PlayableRuqyahTrack> availableTracks) {
    final Map<String, int> repeatCounts = {};
    final List<String> orderedIds = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          int totalItems = 0;
          for (final c in repeatCounts.values) {
            totalItems += c;
          }

          return SizedBox(
            height: MediaQuery.of(sheetCtx).size.height * 0.82,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: widget.secondaryText.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    children: [
                      Text(
                        'Your Choice — Custom Ruqyah Session',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: widget.primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'কোন সূরা বা আয়াত কতবার করে বাজবে তা সিলেক্ট করুন (যেমন: ফাতিহা ৩ বার, ইখলাস ৩ বার, ফালাক ৩ বার, নাস ৩ বার)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: widget.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: availableTracks.length,
                    itemBuilder: (_, idx) {
                      final t = availableTracks[idx];
                      final count = repeatCounts[t.id] ?? 0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: widget.bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            width: 1.5,
                            color: count > 0
                                ? widget.accentEmerald
                                : widget.secondaryText.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: count > 0
                                          ? widget.accentEmerald
                                          : widget.primaryText,
                                    ),
                                  ),
                                  Text(
                                    t.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: widget.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  onPressed: count > 0
                                      ? () {
                                          setSheetState(() {
                                            if (count == 1) {
                                              repeatCounts.remove(t.id);
                                              orderedIds.remove(t.id);
                                            } else {
                                              repeatCounts[t.id] = count - 1;
                                            }
                                          });
                                        }
                                      : null,
                                  icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: count > 0
                                        ? const Color(0xFFFB7185)
                                        : widget.secondaryText.withOpacity(0.4),
                                  ),
                                ),
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '${count}x',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: count > 0
                                          ? widget.accentEmerald
                                          : widget.secondaryText,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  onPressed: () {
                                    setSheetState(() {
                                      if (!orderedIds.contains(t.id)) {
                                        orderedIds.add(t.id);
                                      }
                                      repeatCounts[t.id] = count + 1;
                                    });
                                  },
                                  icon: Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: widget.accentEmerald,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.accentEmerald,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: totalItems == 0
                          ? null
                          : () {
                              final List<PlayableRuqyahTrack> sequencePlaylist =
                                  [];
                              for (final id in orderedIds) {
                                final track = availableTracks
                                    .firstWhere((e) => e.id == id);
                                final reps = repeatCounts[id] ?? 1;
                                for (int r = 1; r <= reps; r++) {
                                  sequencePlaylist.add(PlayableRuqyahTrack(
                                    id: '${track.id}_$r',
                                    title: reps > 1
                                        ? '${track.title} ($r/$reps)'
                                        : track.title,
                                    subtitle: track.subtitle,
                                    localPath: track.localPath,
                                    sizeLabel: track.sizeLabel,
                                    isCustom: track.isCustom,
                                    section: track.section,
                                  ));
                                }
                              }
                              Navigator.pop(sheetCtx);
                              _service.playPlaylist(
                                tracks: sequencePlaylist,
                                startIndex: 0,
                                mode: 'sequence',
                              );
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        totalItems == 0
                            ? 'Select At Least 1 Surah / Ayat'
                            : 'Start Custom Session ($totalItems Tracks)',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracks = _service.getOfflineTracksForSection(widget.section);

    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: AppBar(
        backgroundColor: widget.bgColor,
        elevation: 0,
        title: Text(
          widget.pageTitle,
          style: TextStyle(
            color: widget.primaryText,
            fontSize: 19.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme: IconThemeData(color: widget.primaryText),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: widget.accentEmerald.withOpacity(0.15),
                foregroundColor: widget.accentEmerald,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final ok = await _service.importLocalAudio(widget.section);
                if (ok && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Audio imported successfully!'),
                      backgroundColor: widget.accentEmerald,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.audio_file_rounded, size: 19),
              label: const Text('Import',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Action Bar: Play All Sequence + Your Choice (for Ruqyah Ayat)
          if (tracks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.accentEmerald,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        _service.playPlaylist(
                          tracks: tracks,
                          startIndex: 0,
                          mode: 'sequence',
                        );
                      },
                      icon: const Icon(Icons.playlist_play_rounded),
                      label: const Text('Play All (Sequence)',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                  if (widget.section == RuqyahSectionType.ayat) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.accentEmerald,
                          side: BorderSide(
                              width: 1.5, color: widget.accentEmerald),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _openYourChoiceBuilder(tracks),
                        icon: const Icon(Icons.tune_rounded, size: 20),
                        label: const Text('Your Choice',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          Expanded(
            child: tracks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.library_music_outlined,
                              size: 54,
                              color: widget.secondaryText.withOpacity(0.5)),
                          const SizedBox(height: 12),
                          Text(
                            'এই ফোল্ডারে এখনো কোনো অডিও নেই।\nউপরের "Import" বাটনে চেপে ফোন থেকে অডিও যোগ করুন অথবা "Download Ruqyah List" থেকে ডাউনলোড করুন।',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                              color: widget.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: tracks.length,
                    itemBuilder: (_, idx) {
                      final track = tracks[idx];
                      final isThisPlaying =
                          _service.isActive &&
                          _service.currentPath == track.localPath;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: widget.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            width: 1.5,
                            color: isThisPlaying
                                ? widget.accentEmerald
                                : widget.secondaryText.withOpacity(0.22),
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          leading: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              if (isThisPlaying) {
                                _service.togglePlayPause();
                              } else {
                                _service.playPlaylist(
                                  tracks: tracks,
                                  startIndex: idx,
                                  mode: 'sequence',
                                );
                              }
                            },
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isThisPlaying
                                    ? widget.accentEmerald
                                    : widget.accentEmerald.withOpacity(0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                (isThisPlaying && _service.isPlaying)
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: isThisPlaying
                                    ? Colors.black
                                    : widget.accentEmerald,
                                size: 26,
                              ),
                            ),
                          ),
                          title: Text(
                            track.title,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: isThisPlaying
                                  ? widget.accentEmerald
                                  : widget.primaryText,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${track.subtitle} • ${track.sizeLabel}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: widget.secondaryText,
                              ),
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Delete Audio',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Color(0xFFFB7185),
                              size: 22,
                            ),
                            onPressed: () => _confirmDelete(track),
                          ),
                          onTap: () {
                            if (isThisPlaying) {
                              _service.togglePlayPause();
                            } else {
                              _service.playPlaylist(
                                tracks: tracks,
                                startIndex: idx,
                                mode: 'sequence',
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),

          if (_service.isActive)
            RuqyahMiniPlayerBar(
              bgColor: widget.bgColor,
              cardColor: widget.cardColor,
              primaryText: widget.primaryText,
              secondaryText: widget.secondaryText,
              accentEmerald: widget.accentEmerald,
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// 6. DOWNLOAD RUQYAH LIST (ALL 51 FILES • AUTO-SORT DOWNLOADED TO TOP)
// ============================================================================

class RuqyahDownloadManagerScreen extends StatefulWidget {
  final Color bgColor;
  final Color cardColor;
  final Color primaryText;
  final Color secondaryText;
  final Color accentEmerald;

  const RuqyahDownloadManagerScreen({
    super.key,
    required this.bgColor,
    required this.cardColor,
    required this.primaryText,
    required this.secondaryText,
    required this.accentEmerald,
  });

  @override
  State<RuqyahDownloadManagerScreen> createState() =>
      _RuqyahDownloadManagerScreenState();
}

class _RuqyahDownloadManagerScreenState
    extends State<RuqyahDownloadManagerScreen> {
  final RuqyahService _service = RuqyahService.instance;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _service.addListener(_onUpdate);
  }

  @override
  void dispose() {
    _service.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.toLowerCase();
    final filtered = kRuqyahCatalog.where((item) {
      if (q.isEmpty) return true;
      return item.titleBn.toLowerCase().contains(q) ||
          item.titleEn.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q);
    }).toList();

    // Auto-sort: Downloaded & currently downloading items rise to the top!
    filtered.sort((a, b) {
      final aDone = _service.isDownloaded(a.id) ? 0 : 1;
      final bDone = _service.isDownloaded(b.id) ? 0 : 1;
      if (aDone != bDone) return aDone.compareTo(bDone);
      final aProg = _service.isQueuedOrDownloading(a.id) ? 0 : 1;
      final bProg = _service.isQueuedOrDownloading(b.id) ? 0 : 1;
      return aProg.compareTo(bProg);
    });

    final downloadedTotal = _service.downloadedIds.length;

    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: AppBar(
        backgroundColor: widget.bgColor,
        elevation: 0,
        title: Text(
          'Download Ruqyah ($downloadedTotal/${kRuqyahCatalog.length})',
          style: TextStyle(
            color: widget.primaryText,
            fontSize: 18.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme: IconThemeData(color: widget.primaryText),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              style: TextStyle(
                  color: widget.primaryText, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Search 51 Ruqyah Audios & Surahs...',
                hintStyle: TextStyle(
                    color: widget.secondaryText, fontWeight: FontWeight.w600),
                prefixIcon:
                    Icon(Icons.search_rounded, color: widget.accentEmerald),
                filled: true,
                fillColor: widget.cardColor,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                      width: 1.5, color: widget.secondaryText.withOpacity(0.22)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      BorderSide(width: 1.5, color: widget.accentEmerald),
                ),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final item = filtered[idx];
                final isDone = _service.isDownloaded(item.id);
                final progress = _service.downloadProgress[item.id];
                final isQueued = _service.downloadQueue.contains(item.id);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      width: 1.5,
                      color: isDone
                          ? widget.accentEmerald.withOpacity(0.55)
                          : widget.secondaryText.withOpacity(0.22),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: widget.accentEmerald.withOpacity(0.13),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.section == RuqyahSectionType.audio
                                        ? 'Ruqyah Audio • ${item.sizeLabel}'
                                        : 'Ruqyah Ayat & Surah • ${item.sizeLabel}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: widget.accentEmerald,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  item.titleBn,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: widget.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: widget.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (isDone)
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: widget.accentEmerald.withOpacity(0.16),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_circle_rounded,
                                color: widget.accentEmerald,
                                size: 24,
                              ),
                            )
                          else if (progress != null)
                            IconButton(
                              tooltip: 'Cancel Download',
                              icon: const Icon(Icons.close_rounded,
                                  color: Color(0xFFFB7185)),
                              onPressed: () => _service.cancelDownload(item.id),
                            )
                          else
                            IconButton(
                              tooltip: 'Download Offline',
                              icon: Icon(
                                Icons.download_for_offline_rounded,
                                color: widget.accentEmerald,
                                size: 30,
                              ),
                              onPressed: () => _service.enqueueDownload(item),
                            ),
                        ],
                      ),
                      if (progress != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: isQueued ? null : progress,
                            minHeight: 5,
                            backgroundColor:
                                widget.secondaryText.withOpacity(0.18),
                            valueColor: AlwaysStoppedAnimation<Color>(
                                widget.accentEmerald),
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
    );
  }
}

// ============================================================================
// 7. PERSISTENT MINI PLAYER BAR + FULL PLAYER SHEET (LOOP / SEQUENCE / SEEK)
// ============================================================================

class RuqyahMiniPlayerBar extends StatelessWidget {
  final Color bgColor;
  final Color cardColor;
  final Color primaryText;
  final Color secondaryText;
  final Color accentEmerald;

  const RuqyahMiniPlayerBar({
    super.key,
    required this.bgColor,
    required this.cardColor,
    required this.primaryText,
    required this.secondaryText,
    required this.accentEmerald,
  });

  String _fmtDuration(int ms) {
    final totalSec = (ms ~/ 1000).clamp(0, 359999);
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _openFullPlayer(BuildContext context) {
    final service = RuqyahService.instance;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => AnimatedBuilder(
        animation: service,
        builder: (_, __) {
          if (!service.isActive) {
            Navigator.pop(sheetCtx);
            return const SizedBox.shrink();
          }

          final dur = service.durationMs > 0 ? service.durationMs : 1;
          final pos = service.positionMs.clamp(0, dur);

          String modeLabel;
          IconData modeIcon;
          String nextMode;
          switch (service.repeatMode) {
            case 'loop_one':
              modeLabel = 'Loop One (1x∞)';
              modeIcon = Icons.repeat_one_rounded;
              nextMode = 'loop_all';
              break;
            case 'loop_all':
              modeLabel = 'Loop All';
              modeIcon = Icons.repeat_rounded;
              nextMode = 'sequence';
              break;
            default:
              modeLabel = 'Sequence Play';
              modeIcon = Icons.playlist_play_rounded;
              nextMode = 'loop_one';
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondaryText.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 20),
                RuqyahGeometricCover(
                  size: 200,
                  isPlaying: service.isPlaying,
                ),
                const SizedBox(height: 18),
                Text(
                  service.currentTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  service.currentSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                Slider(
                  value: pos.toDouble(),
                  min: 0,
                  max: dur.toDouble(),
                  activeColor: accentEmerald,
                  onChanged: (v) => service.seekTo(v.round()),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmtDuration(pos),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: secondaryText)),
                      Text(_fmtDuration(dur),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: secondaryText)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      iconSize: 34,
                      color: primaryText,
                      onPressed: service.previous,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(36),
                      onTap: service.togglePlayPause,
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: accentEmerald,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          service.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 38,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    IconButton(
                      iconSize: 34,
                      color: primaryText,
                      onPressed: service.next,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () => service.setRepeatMode(nextMode),
                      icon: Icon(modeIcon, color: accentEmerald),
                      label: Text(
                        modeLabel,
                        style: TextStyle(
                            color: accentEmerald, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        service.stop();
                        Navigator.pop(sheetCtx);
                      },
                      icon: const Icon(Icons.stop_circle_outlined,
                          color: Color(0xFFFB7185)),
                      label: const Text(
                        'Stop Player',
                        style: TextStyle(
                            color: Color(0xFFFB7185),
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = RuqyahService.instance;
    return InkWell(
      onTap: () => _openFullPlayer(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cardColor,
          border: Border(
            top: BorderSide(
                width: 1.5, color: accentEmerald.withOpacity(0.45)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentEmerald.withOpacity(0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.graphic_eq_rounded,
                  color: accentEmerald, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    service.currentTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                  Text(
                    service.totalTracks > 1
                        ? 'Track ${service.currentIndex + 1}/${service.totalTracks} • Tap for full player'
                        : 'Tap for loop & seek controls',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accentEmerald,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: service.togglePlayPause,
              icon: Icon(
                service.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                color: accentEmerald,
                size: 34,
              ),
            ),
            IconButton(
              onPressed: service.stop,
              icon: const Icon(Icons.close_rounded,
                  color: Color(0xFFFB7185), size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
