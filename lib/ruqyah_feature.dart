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
  final String title;
  final String subtitle;
  final String sizeLabel;
  final RuqyahSectionType section;

  const RuqyahCatalogItem({
    required this.id,
    required this.fileName,
    required this.title,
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
  // --- 1 to 29: Exact Sequence from PDF 1 ---
  RuqyahCatalogItem(
    id: 'r_1',
    fileName: '1.mp3',
    title: '1. Evil Eye Ruqyah (Badnazar)',
    subtitle: 'Protection & healing from Evil Eye • 55 mins',
    sizeLabel: '10 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_2',
    fileName: '2.mp3',
    title: '2. Evil Eye & Envy (Eye Hasad)',
    subtitle: 'Extended recitation for envy & Evil Eye • 1 hr 34 mins',
    sizeLabel: '16 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_3',
    fileName: '3.mp3',
    title: '3. Magic & Jinn Ruqyah (Sihr-Mass)',
    subtitle: 'Recitation against black magic & possession • 1 hr 16 mins',
    sizeLabel: '14 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_4',
    fileName: '4.mp3',
    title: '4. Black Magic, Sorcery & Jinn (Sihr-Hibshi)',
    subtitle: 'Intensive Ruqyah against severe magic & Jinn • 1 hr 34 mins',
    sizeLabel: '16 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_5',
    fileName: '5.mp3',
    title: '5. Ayatul Harq (Verses of Punishment & Fire)',
    subtitle: 'Strong warning verses against rebellious devils • 46 mins',
    sizeLabel: '14 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_6',
    fileName: '6.mp3',
    title: '6. Ruqyah for Jinn Affliction',
    subtitle: 'Beneficial Quranic verses for Jinn-related issues • 1 hr 48 mins',
    sizeLabel: '19 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_7',
    fileName: '7.mp3',
    title: '7. Three Quls Ruqyah (Repeated)',
    subtitle: 'Repeated recitation of Al-Ikhlas, Al-Falaq & An-Nas • 30 mins',
    sizeLabel: '7 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_8',
    fileName: '8.mp3',
    title: '8. Eight Surahs Ruqyah',
    subtitle:
        'Surah Yaseen, As-Saffat, Ad-Dukhan, Al-Jinn, Az-Zalzalah & 3 Quls • 51 mins',
    sizeLabel: '12 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_9',
    fileName: '9.mp3',
    title: '9. Ayatul Kursi Ruqyah (Repeated)',
    subtitle: 'Continuous recitation of Ayatul Kursi • 30 mins',
    sizeLabel: '7 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_10',
    fileName: '10.mp3',
    title: '10. Curse Upon the Sorcerers',
    subtitle: 'Verses against magicians & practitioners of Sihr • 13 mins',
    sizeLabel: '4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_11',
    fileName: '11.mp3',
    title: '11. General Ruqyah — Sheikh As-Sudais',
    subtitle: 'Common Ruqyah verses by Sheikh Abdur-Rahman As-Sudais • 43 mins',
    sizeLabel: '8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_12',
    fileName: '12.mp3',
    title: '12. General Ruqyah — Sheikh Al-Hudhaify',
    subtitle: 'Common Ruqyah verses by Sheikh Ali Al-Hudhaify • 1 hr 20 mins',
    sizeLabel: '9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_13',
    fileName: '13.mp3',
    title: '13. General Ruqyah — Sheikh Ash-Shuraim',
    subtitle: 'Common Ruqyah verses by Sheikh Saud Ash-Shuraim • 58 mins',
    sizeLabel: '14 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_14',
    fileName: '14.mp3',
    title: '14. General Ruqyah — Saad Al-Ghamdi',
    subtitle: 'Common Ruqyah verses by Sheikh Saad Al-Ghamdi • 32 mins',
    sizeLabel: '13 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_15',
    fileName: '15.mp3',
    title: '15. General Ruqyah — Mishary Rashid Alafasy',
    subtitle: 'Common Ruqyah verses by Sheikh Mishary Alafasy • 1 hr 14 mins',
    sizeLabel: '9 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_16',
    fileName: '16.mp3',
    title: '16. General Ruqyah — Sheikh Ahmad Al-Ajmi',
    subtitle: 'Common Ruqyah verses by Sheikh Ahmad Al-Ajmi • 1 hr 18 mins',
    sizeLabel: '14 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_17',
    fileName: '17.mp3',
    title: '17. General Ruqyah — Nasser Al-Qatami',
    subtitle: 'Common Ruqyah verses by Sheikh Nasser Al-Qatami • 52 mins',
    sizeLabel: '18 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_18',
    fileName: '18.mp3',
    title: '18. General Ruqyah — Sheikh Idris Abkar',
    subtitle: 'Common Ruqyah verses by Sheikh Idris Abkar • 1 hr 16 mins',
    sizeLabel: '18 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_19',
    fileName: '19.mp3',
    title: '19. General Ruqyah — Khalid Al-Hibshi',
    subtitle: 'Comprehensive Ruqyah by Sheikh Khalid Al-Hibshi • 1 hr 8 mins',
    sizeLabel: '19 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_20',
    fileName: '20.mp3',
    title: '20. General Ruqyah — Sheikh Al-Luhaidan',
    subtitle: 'Common Ruqyah verses by Sheikh Muhammad Al-Luhaidan • 44 mins',
    sizeLabel: '8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_21',
    fileName: '21.mp3',
    title: '21. Ruqyah from Mufti Junaid\'s CD',
    subtitle: 'Classic Ruqyah compilation • 23 mins',
    sizeLabel: '11 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_22',
    fileName: '22.mp3',
    title: '22. General Ruqyah — Majid Az-Zamil',
    subtitle: 'Recitation by Sheikh Majid Az-Zamil • 17 mins',
    sizeLabel: '5 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_23',
    fileName: '23.mp3',
    title: '23. Ruqyah Dua (Supplications)',
    subtitle: 'Authentic prophetic Ruqyah supplications • 10 mins',
    sizeLabel: '4 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_24',
    fileName: '24.mp3',
    title: '24. Azan Ruqyah (Repeated)',
    subtitle: 'Repeated call to prayer for spiritual protection • 16 mins',
    sizeLabel: '15 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_25',
    fileName: '25.mp3',
    title: '25. Surah Al-Baqarah — Sheikh Sudais',
    subtitle: 'Full Surah Al-Baqarah recitation • 1 hr 36 mins',
    sizeLabel: '23 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_26',
    fileName: '26.mp3',
    title: '26. Surah Al-Fatihah Ruqyah (Repeated)',
    subtitle: 'Repeated recitation of Surah Al-Fatihah • 1 hr',
    sizeLabel: '29 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_27',
    fileName: '27.mp3',
    title: '27. Ruqyah Against Immorality (Ruqyah Zina)',
    subtitle: 'Purification of heart & protection from temptations • 1 hr 5 mins',
    sizeLabel: '18 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_28',
    fileName: '28.mp3',
    title: '28. Shifa & Sakinah Ruqyah',
    subtitle: 'Verses of healing and tranquility • 47 mins',
    sizeLabel: '14 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_29',
    fileName: '29.mp3',
    title: '29. Ruqyah Khuruj (Expulsion)',
    subtitle: 'Verses for expelling Jinn & spiritual affliction • 45 mins',
    sizeLabel: '12 MB',
    section: RuqyahSectionType.audio,
  ),

  // --- 30 to 33: 4 Selected Audios ---
  RuqyahCatalogItem(
    id: 'r_30',
    fileName: '30.mp3',
    title: '30. General Ruqyah — Sheikh Muhaisany',
    subtitle: 'Sheikh Muhammad Al-Muhaisany • 45 mins',
    sizeLabel: '8 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_31',
    fileName: '31.mp3',
    title: '31. Khalid Hibshi Mukhtasar (Short)',
    subtitle: 'Concise & effective Ruqyah recitation • 23 mins',
    sizeLabel: '7 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_32',
    fileName: '32.mp3',
    title: '32. Recitation With Force (Dhamak)',
    subtitle: 'Firm & emphatic Ruqyah recitation • 39 mins',
    sizeLabel: '15 MB',
    section: RuqyahSectionType.audio,
  ),
  RuqyahCatalogItem(
    id: 'r_33',
    fileName: '33.mp3',
    title: '33. Dua for Destroying Black Magic',
    subtitle: 'Authentic supplications against Sihr • 5 mins',
    sizeLabel: '2.5 MB',
    section: RuqyahSectionType.audio,
  ),

  // --- 18 RUQYAH AYAT & SURAH TRACKS (Clean Names Without Numbers) ---
  RuqyahCatalogItem(
    id: 'a_1',
    fileName: 'al_fatihah.mp3',
    title: 'Surah Al-Fatihah',
    subtitle: 'The Opening & Ultimate Cure (1:1-7)',
    sizeLabel: '816 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_2',
    fileName: 'al_baqarah.mp3',
    title: 'Surah Al-Baqarah (Full)',
    subtitle: 'Complete Surah Al-Baqarah (2:1-286)',
    sizeLabel: '115.6 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_3',
    fileName: 'al_baqarah_ayat_255_to_257.mp3',
    title: 'Ayatul Kursi (Al-Baqarah 255-257)',
    subtitle: 'The Verse of the Throne & following two verses',
    sizeLabel: '3.7 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_4',
    fileName: 'al_baqarah_last_2_ayats.mp3',
    title: 'Last 2 Ayats of Surah Al-Baqarah',
    subtitle: 'Verses 285-286 (Amanar-Rasul)',
    sizeLabel: '2.3 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_5',
    fileName: 'al_araf_ayat_117_122.mp3',
    title: 'Surah Al-A\'raf (Ayat 117-122)',
    subtitle: 'Verses nullifying sorcery (Staff of Musa AS)',
    sizeLabel: '1.1 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_6',
    fileName: 'yunus_ayat_81_82.mp3',
    title: 'Surah Yunus (Ayat 81-82)',
    subtitle: 'Allah will surely render all magic void',
    sizeLabel: '771 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_7',
    fileName: 'al_kahf_ayat_1_10.mp3',
    title: 'Surah Al-Kahf (Ayat 1-10)',
    subtitle: 'First 10 verses for protection from trials & Dajjal',
    sizeLabel: '2.9 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_8',
    fileName: 'ta_ha_ayat_69.mp3',
    title: 'Surah Ta-Ha (Ayat 69)',
    subtitle: 'Magicians will never succeed wherever they come from',
    sizeLabel: '358 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_9',
    fileName: 'al_ahzab_31-35.m4a',
    title: 'Surah Al-Ahzab (Ayat 31-35)',
    subtitle: 'Verses of spiritual purity, devotion & steadfastness',
    sizeLabel: '3.0 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_10',
    fileName: 'al_waqiah.mp3',
    title: 'Surah Al-Waqiah',
    subtitle: 'Protection from poverty & seeking Barakah in sustenance',
    sizeLabel: '10.9 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_11',
    fileName: 'al_mulk.mp3',
    title: 'Surah Al-Mulk',
    subtitle: 'The Protector from the punishment of the grave',
    sizeLabel: '7.0 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_12',
    fileName: 'surah_zilzal_to_nas.mp3',
    title: 'Surah Az-Zalzalah to An-Nas',
    subtitle: 'Continuous recitation of the final 16 short Surahs',
    sizeLabel: '4.7 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_13',
    fileName: 'al_kafirun.mp3',
    title: 'Surah Al-Kafirun',
    subtitle: 'Declaration of pure Tawhid (4 Quls)',
    sizeLabel: '853 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_14',
    fileName: 'al_ikhlas.mp3',
    title: 'Surah Al-Ikhlas',
    subtitle: 'Equal to one-third of the Holy Quran (4 Quls)',
    sizeLabel: '344 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_15',
    fileName: 'al_falaq.mp3',
    title: 'Surah Al-Falaq',
    subtitle: 'Refuge from Evil Eye, darkness & sorcery (4 Quls)',
    sizeLabel: '521 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_16',
    fileName: 'an_nas.mp3',
    title: 'Surah An-Nas',
    subtitle: 'Refuge from whispers of Jinn & mankind (4 Quls)',
    sizeLabel: '787 KB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_17',
    fileName: 'ayat_shifa.mp3',
    title: 'Ayatush Shifa (Verses of Healing)',
    subtitle: 'Six Quranic verses of complete physical & spiritual cure',
    sizeLabel: '1.6 MB',
    section: RuqyahSectionType.ayat,
  ),
  RuqyahCatalogItem(
    id: 'a_18',
    fileName: 'ayatus_sakinah.mp3',
    title: 'Ayatus Sakinah (Verses of Tranquility)',
    subtitle: 'Six verses sending calm & peace into anxious hearts',
    sizeLabel: '4.1 MB',
    section: RuqyahSectionType.ayat,
  ),
];

// ============================================================================
// 2. SINGLETON BACKGROUND DOWNLOAD & MEDIA ENGINE
// ============================================================================

class RuqyahService extends ChangeNotifier {
  RuqyahService._();
  static final RuqyahService instance = RuqyahService._();

  static const MethodChannel _channel = MethodChannel('com.ahm.tasbih/ruqyah');

  bool _initialized = false;
  Directory? _ruqyahDir;

  final Set<String> _downloadedIds = {};
  final Map<String, double> _downloadProgress = {};
  final List<String> _downloadQueue = [];
  bool _isDownloadingWorkerRunning = false;

  List<CustomImportedTrack> _customTracks = [];
  List<PlayableRuqyahTrack> _activePlaylist = [];

  bool isActive = false;
  bool isPlaying = false;
  int currentIndex = 0;
  int totalTracks = 0;
  String currentPath = '';
  String currentTitle = '';
  String currentSubtitle = '';
  int positionMs = 0;
  int durationMs = 0;
  String repeatMode = 'sequence'; // sequence, loop_one, loop_all
  bool isShuffle = false;
  Timer? _pollTimer;

  Set<String> get downloadedIds => _downloadedIds;
  Map<String, double> get downloadProgress => _downloadProgress;
  List<String> get downloadQueue => _downloadQueue;
  List<CustomImportedTrack> get customTracks => _customTracks;
  List<PlayableRuqyahTrack> get activePlaylist => _activePlaylist;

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

    for (final item in kRuqyahCatalog.where((t) => t.section == section)) {
      if (_downloadedIds.contains(item.id)) {
        list.add(PlayableRuqyahTrack(
          id: item.id,
          title: item.title,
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

  Future<void> playPlaylist({
    required List<PlayableRuqyahTrack> tracks,
    int startIndex = 0,
    String mode = 'sequence',
  }) async {
    if (tracks.isEmpty) return;
    _activePlaylist = List.from(tracks);
    await _channel.invokeMethod('playPlaylist', {
      'paths': tracks.map((t) => t.localPath).toList(),
      'titles': tracks.map((t) => t.title).toList(),
      'subtitles': tracks.map((t) => t.subtitle).toList(),
      'startIndex': startIndex,
      'repeatMode': mode,
    });
    await _syncNativePlaybackState();
  }

  Future<void> toggleShuffle() async {
    if (_activePlaylist.length <= 1) return;
    isShuffle = !isShuffle;
    if (isShuffle) {
      final currentTrack = _activePlaylist[currentIndex.clamp(0, _activePlaylist.length - 1)];
      final others = List<PlayableRuqyahTrack>.from(_activePlaylist)
        ..removeAt(currentIndex.clamp(0, _activePlaylist.length - 1))
        ..shuffle();
      _activePlaylist = [currentTrack, ...others];
      await _channel.invokeMethod('updateQueue', {
        'paths': _activePlaylist.map((t) => t.localPath).toList(),
        'titles': _activePlaylist.map((t) => t.title).toList(),
        'subtitles': _activePlaylist.map((t) => t.subtitle).toList(),
        'newIndex': 0,
      });
    }
    notifyListeners();
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _activePlaylist.length ||
        newIndex < 0 ||
        newIndex >= _activePlaylist.length) return;
    final item = _activePlaylist.removeAt(oldIndex);
    _activePlaylist.insert(newIndex, item);

    int updatedCurIdx = currentIndex;
    if (oldIndex == currentIndex) {
      updatedCurIdx = newIndex;
    } else if (oldIndex < currentIndex && newIndex >= currentIndex) {
      updatedCurIdx--;
    } else if (oldIndex > currentIndex && newIndex <= currentIndex) {
      updatedCurIdx++;
    }

    await _channel.invokeMethod('updateQueue', {
      'paths': _activePlaylist.map((t) => t.localPath).toList(),
      'titles': _activePlaylist.map((t) => t.title).toList(),
      'subtitles': _activePlaylist.map((t) => t.subtitle).toList(),
      'newIndex': updatedCurIdx,
    });
    await _syncNativePlaybackState();
  }

  Future<void> jumpToQueueIndex(int idx) async {
    if (idx < 0 || idx >= _activePlaylist.length) return;
    await playPlaylist(
      tracks: _activePlaylist,
      startIndex: idx,
      mode: repeatMode,
    );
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
    _activePlaylist.clear();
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
// 3. CODE-GENERATED ISLAMIC GEOMETRIC COVER ART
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
// 4. MAIN RUQYAH HUB SCREEN (FULL-WIDTH DOWNLOAD BUTTON BELOW SECOND CARD)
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
    final downloadedCount = _service.downloadedIds.length;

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
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              children: [
                // Featured Islamic Art Banner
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
                              'Quran & Sunnah Ruqyah',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: widget.primaryText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Download or import authentic Ruqyah recitations and Surahs for offline background playback.',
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
                  subtitle:
                      'Full-length Ruqyah for Evil Eye, Sihr, Jinn & general protection (${audioTracks.length} offline)',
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
                  subtitle:
                      'Al-Fatihah, Al-Baqarah, Ayatul Kursi, 4 Quls & custom repeat sessions (${ayatTracks.length} offline)',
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

                const SizedBox(height: 22),

                // Full-Width Download Button placed cleanly in the open space below Card 2
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.accentEmerald,
                      foregroundColor: Colors.black,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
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
                    icon: Icon(
                      activeDownloads > 0
                          ? Icons.downloading_rounded
                          : Icons.cloud_download_rounded,
                      size: 24,
                    ),
                    label: Text(
                      activeDownloads > 0
                          ? 'Downloading ($activeDownloads in queue)...'
                          : 'Download Ruqyah List ($downloadedCount/${kRuqyahCatalog.length})',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Persistent Mini Player Bar (completely unobstructed now!)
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
    required String subtitle,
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
                    subtitle,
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
// 5. OFFLINE FOLDER SCREEN (IMPORT, CONFIRM DELETE, YOUR CHOICE WITH REORDER)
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
          'Delete Audio?',
          style: TextStyle(
              color: widget.primaryText, fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Are you sure you want to delete "${track.title}" from your device?',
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
    // Working ordered list so user can move items UP or DOWN AND set repeat counts
    final List<PlayableRuqyahTrack> workingOrder = List.from(availableTracks);
    final Map<String, int> repeatCounts = {};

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
            height: MediaQuery.of(sheetCtx).size.height * 0.85,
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
                        'Your Choice — Order & Repeat Session',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: widget.primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use ▲ / ▼ to set playback order (top plays first) and + / - to choose repeat counts.',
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
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: workingOrder.length,
                    itemBuilder: (_, idx) {
                      final t = workingOrder[idx];
                      final count = repeatCounts[t.id] ?? 0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 8),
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
                            // Up / Down Order Controls
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: idx > 0
                                      ? () {
                                          setSheetState(() {
                                            final moved =
                                                workingOrder.removeAt(idx);
                                            workingOrder.insert(idx - 1, moved);
                                          });
                                        }
                                      : null,
                                  child: Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    size: 22,
                                    color: idx > 0
                                        ? widget.primaryText
                                        : widget.secondaryText.withOpacity(0.25),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: idx < workingOrder.length - 1
                                      ? () {
                                          setSheetState(() {
                                            final moved =
                                                workingOrder.removeAt(idx);
                                            workingOrder.insert(idx + 1, moved);
                                          });
                                        }
                                      : null,
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 22,
                                    color: idx < workingOrder.length - 1
                                        ? widget.primaryText
                                        : widget.secondaryText.withOpacity(0.25),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 6),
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
                                      fontSize: 11,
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
                                  padding: const EdgeInsets.all(5),
                                  onPressed: count > 0
                                      ? () {
                                          setSheetState(() {
                                            if (count == 1) {
                                              repeatCounts.remove(t.id);
                                            } else {
                                              repeatCounts[t.id] = count - 1;
                                            }
                                          });
                                        }
                                      : null,
                                  icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    size: 22,
                                    color: count > 0
                                        ? const Color(0xFFFB7185)
                                        : widget.secondaryText.withOpacity(0.4),
                                  ),
                                ),
                                SizedBox(
                                  width: 26,
                                  child: Text(
                                    '${count}x',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      color: count > 0
                                          ? widget.accentEmerald
                                          : widget.secondaryText,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(5),
                                  onPressed: () {
                                    setSheetState(() {
                                      repeatCounts[t.id] = count + 1;
                                    });
                                  },
                                  icon: Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 22,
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
                              for (final track in workingOrder) {
                                final reps = repeatCounts[track.id] ?? 0;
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
                            'No offline audio files in this folder yet.\nTap "Import" above to add audio from your device, or go back and tap "Download Ruqyah List".',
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
// 6. DOWNLOAD RUQYAH LIST (ALL 51 FILES • STABLE SERIAL + DOWNLOADED ON TOP)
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
      return item.title.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q);
    }).toList();

    // Auto-sort: Downloaded & downloading items rise to top, keeping exact catalog order!
    filtered.sort((a, b) {
      final aDone = _service.isDownloaded(a.id) ? 0 : 1;
      final bDone = _service.isDownloaded(b.id) ? 0 : 1;
      if (aDone != bDone) return aDone.compareTo(bDone);

      final aProg = _service.isQueuedOrDownloading(a.id) ? 0 : 1;
      final bProg = _service.isQueuedOrDownloading(b.id) ? 0 : 1;
      if (aProg != bProg) return aProg.compareTo(bProg);

      return kRuqyahCatalog.indexOf(a).compareTo(kRuqyahCatalog.indexOf(b));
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
                                  item.title,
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
// 7. PROFESSIONAL MINI PLAYER BAR + FULL PLAYER + NOW PLAYING QUEUE REORDER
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

  void _openNowPlayingQueue(BuildContext context) {
    final service = RuqyahService.instance;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (qCtx) => AnimatedBuilder(
        animation: service,
        builder: (_, __) {
          final queue = service.activePlaylist;
          return SizedBox(
            height: MediaQuery.of(qCtx).size.height * 0.75,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondaryText.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Now Playing Queue (${queue.length})',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: primaryText,
                        ),
                      ),
                      Text(
                        '▲ / ▼ Reorder',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accentEmerald,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: queue.length,
                    itemBuilder: (_, idx) {
                      final item = queue[idx];
                      final isCurrent = idx == service.currentIndex;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? accentEmerald.withOpacity(0.14)
                              : bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            width: 1.5,
                            color: isCurrent
                                ? accentEmerald
                                : secondaryText.withOpacity(0.2),
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          leading: Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? accentEmerald
                                  : secondaryText.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${idx + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: isCurrent ? Colors.black : primaryText,
                              ),
                            ),
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isCurrent ? accentEmerald : primaryText,
                            ),
                          ),
                          subtitle: Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryText,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                onPressed: idx > 0
                                    ? () => service.moveQueueItem(idx, idx - 1)
                                    : null,
                                icon: Icon(
                                  Icons.keyboard_arrow_up_rounded,
                                  color: idx > 0
                                      ? primaryText
                                      : secondaryText.withOpacity(0.25),
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                onPressed: idx < queue.length - 1
                                    ? () => service.moveQueueItem(idx, idx + 1)
                                    : null,
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: idx < queue.length - 1
                                      ? primaryText
                                      : secondaryText.withOpacity(0.25),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => service.jumpToQueueIndex(idx),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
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
          final rem = (dur - pos).clamp(0, dur);

          String modeLabel;
          IconData modeIcon;
          String nextMode;
          switch (service.repeatMode) {
            case 'loop_one':
              modeLabel = 'Loop One';
              modeIcon = Icons.repeat_one_rounded;
              nextMode = 'loop_all';
              break;
            case 'loop_all':
              modeLabel = 'Loop All';
              modeIcon = Icons.repeat_rounded;
              nextMode = 'sequence';
              break;
            default:
              modeLabel = 'Sequence';
              modeIcon = Icons.playlist_play_rounded;
              nextMode = 'loop_one';
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Bar with Close Down & Queue List Icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      icon: Icon(Icons.keyboard_arrow_down_rounded,
                          size: 30, color: primaryText),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: accentEmerald.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        service.totalTracks > 0
                            ? '${service.currentIndex + 1} / ${service.totalTracks}'
                            : '1 / 1',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: accentEmerald,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Now Playing Queue',
                      onPressed: () => _openNowPlayingQueue(sheetCtx),
                      icon: Icon(Icons.queue_music_rounded,
                          size: 26, color: accentEmerald),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                RuqyahGeometricCover(
                  size: 195,
                  isPlaying: service.isPlaying,
                ),
                const SizedBox(height: 16),
                Text(
                  service.currentTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w900,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  service.currentSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 14),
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
                      Text('-${_fmtDuration(rem)}',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: secondaryText)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Main Transport Controls: Shuffle | Prev | Play/Pause | Next | Repeat
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Shuffle Queue',
                      onPressed: service.toggleShuffle,
                      icon: Icon(
                        Icons.shuffle_rounded,
                        size: 24,
                        color: service.isShuffle ? accentEmerald : secondaryText,
                      ),
                    ),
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
                        width: 66,
                        height: 66,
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
                    IconButton(
                      tooltip: modeLabel,
                      onPressed: () => service.setRepeatMode(nextMode),
                      icon: Icon(
                        modeIcon,
                        size: 25,
                        color: accentEmerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mode: $modeLabel',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accentEmerald,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        service.stop();
                        Navigator.pop(sheetCtx);
                      },
                      icon: const Icon(Icons.stop_circle_outlined,
                          size: 18, color: Color(0xFFFB7185)),
                      label: const Text(
                        'Stop Player',
                        style: TextStyle(
                            fontSize: 12.5,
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
              width: 38,
              height: 38,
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
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (service.totalTracks > 1)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: accentEmerald.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${service.currentIndex + 1}/${service.totalTracks}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: accentEmerald,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          'Tap for full player & queue',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(6),
              onPressed: service.previous,
              icon: Icon(Icons.skip_previous_rounded,
                  color: primaryText, size: 24),
            ),
            IconButton(
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(4),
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
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(6),
              onPressed: service.next,
              icon: Icon(Icons.skip_next_rounded,
                  color: primaryText, size: 24),
            ),
          ],
        ),
      ),
    );
  }
}
