import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';
import 'ruqyah_feature.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz_data.initializeTimeZones();
  await NotificationService.instance.init();
  await RuqyahService.instance.init();
  runApp(const TasbihApp());
}

// ============================================================================
// 1. DATA MODELS & 12-LANGUAGE CONFIGURATION
// ============================================================================

class LanguageOption {
  final String code;
  final String nativeName;
  final bool isRtl;

  const LanguageOption({
    required this.code,
    required this.nativeName,
    required this.isRtl,
  });
}

const List<LanguageOption> kSupportedLanguages = [
  LanguageOption(code: 'ar', nativeName: 'العربية', isRtl: true),
  LanguageOption(code: 'en', nativeName: 'English', isRtl: false),
  LanguageOption(code: 'bn', nativeName: 'বাংলা', isRtl: false),
  LanguageOption(code: 'ur', nativeName: 'اردو', isRtl: true),
  LanguageOption(code: 'id', nativeName: 'Bahasa Indonesia', isRtl: false),
  LanguageOption(code: 'ms', nativeName: 'Bahasa Melayu', isRtl: false),
  LanguageOption(code: 'ha', nativeName: 'Hausa', isRtl: false),
  LanguageOption(code: 'uz', nativeName: 'Oʻzbekcha', isRtl: false),
  LanguageOption(code: 'kk', nativeName: 'Қазақша', isRtl: false),
  LanguageOption(code: 'tk', nativeName: 'Türkmençe', isRtl: false),
  LanguageOption(code: 'ug', nativeName: 'ئۇيغۇرچە', isRtl: true),
  LanguageOption(code: 'dv', nativeName: 'ދިވެހި', isRtl: true),
];

class DuaItem {
  final String uid;
  final int displayNumber;
  final String category;
  final String title;
  final String arabic;
  final String transliteration;
  final String translation;
  final String reference;
  final bool isCustom;

  const DuaItem({
    required this.uid,
    required this.displayNumber,
    required this.category,
    required this.title,
    required this.arabic,
    this.transliteration = '',
    required this.translation,
    required this.reference,
    this.isCustom = false,
  });

  factory DuaItem.fromJson(Map<String, dynamic> json) {
    final int numId = (json['id'] is int)
        ? json['id']
        : int.tryParse(json['id'].toString()) ?? 0;
    return DuaItem(
      uid: 'builtin_$numId',
      displayNumber: numId,
      category: json['category']?.toString() ?? 'General',
      title: json['title']?.toString() ?? '',
      arabic: json['arabic']?.toString() ?? '',
      transliteration: json['transliteration']?.toString() ?? '',
      translation: json['translation']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      isCustom: false,
    );
  }

  Map<String, dynamic> toCustomJson() => {
        'uid': uid,
        'displayNumber': displayNumber,
        'category': category,
        'title': title,
        'arabic': arabic,
        'transliteration': transliteration,
        'translation': translation,
        'reference': reference,
      };

  factory DuaItem.fromCustomJson(Map<String, dynamic> json) => DuaItem(
        uid: json['uid']?.toString() ??
            'custom_${DateTime.now().millisecondsSinceEpoch}',
        displayNumber: (json['displayNumber'] is int)
            ? json['displayNumber']
            : int.tryParse(json['displayNumber'].toString()) ?? 116,
        category: json['category']?.toString() ?? 'My Duas',
        title: json['title']?.toString() ?? '',
        arabic: json['arabic']?.toString() ?? '',
        transliteration: json['transliteration']?.toString() ?? '',
        translation: json['translation']?.toString() ?? '',
        reference: json['reference']?.toString() ?? 'Personal Dua',
        isCustom: true,
      );
}

class DhikrItem {
  final String id;
  final String title;
  final String arabic;
  final String meaning;
  final int target;
  final bool isEnabledOnHome;

  const DhikrItem({
    required this.id,
    required this.title,
    required this.arabic,
    required this.meaning,
    required this.target,
    this.isEnabledOnHome = true,
  });

  DhikrItem copyWith({
    String? id,
    String? title,
    String? arabic,
    String? meaning,
    int? target,
    bool? isEnabledOnHome,
  }) {
    return DhikrItem(
      id: id ?? this.id,
      title: title ?? this.title,
      arabic: arabic ?? this.arabic,
      meaning: meaning ?? this.meaning,
      target: target ?? this.target,
      isEnabledOnHome: isEnabledOnHome ?? this.isEnabledOnHome,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'arabic': arabic,
        'meaning': meaning,
        'target': target,
        'isEnabledOnHome': isEnabledOnHome,
      };

  factory DhikrItem.fromJson(Map<String, dynamic> json) => DhikrItem(
        id: json['id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: json['title']?.toString() ?? 'Dhikr',
        arabic: json['arabic']?.toString() ?? '',
        meaning: json['meaning']?.toString() ?? '',
        target: (json['target'] is int)
            ? json['target']
            : int.tryParse(json['target'].toString()) ?? 33,
        isEnabledOnHome: json['isEnabledOnHome'] is bool
            ? json['isEnabledOnHome']
            : true,
      );
}

class RegionInfo {
  final String name;
  final String timezone;
  final String utcLabel;
  final double lat;
  final double lng;

  const RegionInfo(
      this.name, this.timezone, this.utcLabel, this.lat, this.lng);
}

const List<RegionInfo> kGlobalRegions = [
  // South Asia
  RegionInfo('Bangladesh - Dhaka', 'Asia/Dhaka', 'UTC+6', 23.8103, 90.4125),
  RegionInfo(
      'Bangladesh - Chattogram', 'Asia/Dhaka', 'UTC+6', 22.3569, 91.7832),
  RegionInfo('Bangladesh - Sylhet', 'Asia/Dhaka', 'UTC+6', 24.8949, 91.8687),
  RegionInfo('Bangladesh - Rajshahi', 'Asia/Dhaka', 'UTC+6', 24.3745, 88.6042),
  RegionInfo('Bangladesh - Khulna', 'Asia/Dhaka', 'UTC+6', 22.8456, 89.5403),
  RegionInfo('Bangladesh - Barishal', 'Asia/Dhaka', 'UTC+6', 22.7010, 90.3535),
  RegionInfo('Bangladesh - Rangpur', 'Asia/Dhaka', 'UTC+6', 25.7439, 89.2752),
  RegionInfo(
      'Bangladesh - Mymensingh', 'Asia/Dhaka', 'UTC+6', 24.7471, 90.4203),
  RegionInfo(
      'India - Kolkata (East)', 'Asia/Kolkata', 'UTC+5:30', 22.5726, 88.3639),
  RegionInfo('India - New Delhi (North)', 'Asia/Kolkata', 'UTC+5:30', 28.6139,
      77.2090),
  RegionInfo(
      'India - Mumbai (West)', 'Asia/Kolkata', 'UTC+5:30', 19.0760, 72.8777),
  RegionInfo('India - Hyderabad (South)', 'Asia/Kolkata', 'UTC+5:30', 17.3850,
      78.4867),
  RegionInfo(
      'Pakistan - Islamabad', 'Asia/Karachi', 'UTC+5', 33.6844, 73.0479),
  RegionInfo('Pakistan - Karachi', 'Asia/Karachi', 'UTC+5', 24.8607, 67.0011),
  RegionInfo('Pakistan - Lahore', 'Asia/Karachi', 'UTC+5', 31.5204, 74.3587),
  RegionInfo('Maldives - Male', 'Indian/Maldives', 'UTC+5', 4.1755, 73.5093),
  RegionInfo(
      'Afghanistan - Kabul', 'Asia/Kabul', 'UTC+4:30', 34.5553, 69.2075),
  RegionInfo(
      'Sri Lanka - Colombo', 'Asia/Colombo', 'UTC+5:30', 6.9271, 79.8612),
  RegionInfo(
      'Nepal - Kathmandu', 'Asia/Kathmandu', 'UTC+5:45', 27.7172, 85.3240),

  // Middle East
  RegionInfo(
      'Saudi Arabia - Makkah', 'Asia/Riyadh', 'UTC+3', 21.4225, 39.8262),
  RegionInfo(
      'Saudi Arabia - Madinah', 'Asia/Riyadh', 'UTC+3', 24.4672, 39.6111),
  RegionInfo(
      'Saudi Arabia - Riyadh', 'Asia/Riyadh', 'UTC+3', 24.7136, 46.6753),
  RegionInfo(
      'Saudi Arabia - Jeddah', 'Asia/Riyadh', 'UTC+3', 21.4858, 39.1925),
  RegionInfo('UAE - Dubai', 'Asia/Dubai', 'UTC+4', 25.2048, 55.2708),
  RegionInfo('UAE - Abu Dhabi', 'Asia/Dubai', 'UTC+4', 24.4539, 54.3773),
  RegionInfo('Qatar - Doha', 'Asia/Qatar', 'UTC+3', 25.2854, 51.5310),
  RegionInfo('Kuwait - Kuwait City', 'Asia/Kuwait', 'UTC+3', 29.3759, 47.9774),
  RegionInfo('Oman - Muscat', 'Asia/Muscat', 'UTC+4', 23.5880, 58.3829),
  RegionInfo('Bahrain - Manama', 'Asia/Bahrain', 'UTC+3', 26.2285, 50.5860),
  RegionInfo('Turkey - Istanbul', 'Europe/Istanbul', 'UTC+3', 41.0082, 28.9784),
  RegionInfo('Turkey - Ankara', 'Europe/Istanbul', 'UTC+3', 39.9334, 32.8597),
  RegionInfo('Palestine - Jerusalem (Al-Quds)', 'Asia/Jerusalem', 'UTC+2',
      31.7683, 35.2137),
  RegionInfo('Jordan - Amman', 'Asia/Amman', 'UTC+3', 31.9454, 35.9284),
  RegionInfo('Lebanon - Beirut', 'Asia/Beirut', 'UTC+2', 33.8938, 35.5018),
  RegionInfo('Iraq - Baghdad', 'Asia/Baghdad', 'UTC+3', 33.3152, 44.3661),
  RegionInfo('Iran - Tehran', 'Asia/Tehran', 'UTC+3:30', 35.6892, 51.3890),
  RegionInfo('Syria - Damascus', 'Asia/Damascus', 'UTC+3', 33.5138, 36.2765),
  RegionInfo('Yemen - Sanaa', 'Asia/Aden', 'UTC+3', 15.3694, 44.1910),

  // Southeast & East Asia
  RegionInfo('Indonesia - Jakarta', 'Asia/Jakarta', 'UTC+7', -6.2088, 106.8456),
  RegionInfo(
      'Indonesia - Makassar', 'Asia/Makassar', 'UTC+8', -5.1477, 119.4327),
  RegionInfo('Malaysia - Kuala Lumpur', 'Asia/Kuala_Lumpur', 'UTC+8', 3.1390,
      101.6869),
  RegionInfo('Brunei - Bandar Seri Begawan', 'Asia/Brunei', 'UTC+8', 4.9031,
      114.9398),
  RegionInfo('Singapore', 'Asia/Singapore', 'UTC+8', 1.3521, 103.8198),
  RegionInfo(
      'China - Beijing / Shanghai', 'Asia/Shanghai', 'UTC+8', 31.2304, 121.4737),
  RegionInfo('China - Guangzhou', 'Asia/Shanghai', 'UTC+8', 23.1291, 113.2644),
  RegionInfo(
      'China - Urumqi (Xinjiang)', 'Asia/Urumqi', 'UTC+6', 43.8256, 87.6168),
  RegionInfo('Japan - Tokyo', 'Asia/Tokyo', 'UTC+9', 35.6762, 139.6503),
  RegionInfo('South Korea - Seoul', 'Asia/Seoul', 'UTC+9', 37.5665, 126.9780),
  RegionInfo('Thailand - Bangkok', 'Asia/Bangkok', 'UTC+7', 13.7563, 100.5018),
  RegionInfo(
      'Philippines - Manila', 'Asia/Manila', 'UTC+8', 14.5995, 120.9842),
  RegionInfo('Myanmar - Yangon', 'Asia/Yangon', 'UTC+6:30', 16.8409, 96.1735),
  RegionInfo('Hong Kong', 'Asia/Hong_Kong', 'UTC+8', 22.3193, 114.1694),
  RegionInfo('Taiwan - Taipei', 'Asia/Taipei', 'UTC+8', 25.0330, 121.5654),

  // Central Asia
  RegionInfo(
      'Uzbekistan - Tashkent', 'Asia/Tashkent', 'UTC+5', 41.2995, 69.2401),
  RegionInfo('Kazakhstan - Astana', 'Asia/Almaty', 'UTC+5', 51.1694, 71.4491),
  RegionInfo('Kazakhstan - Almaty', 'Asia/Almaty', 'UTC+5', 43.2220, 76.8512),
  RegionInfo(
      'Kyrgyzstan - Bishkek', 'Asia/Bishkek', 'UTC+6', 42.8746, 74.5698),
  RegionInfo(
      'Tajikistan - Dushanbe', 'Asia/Dushanbe', 'UTC+5', 38.5598, 68.7870),
  RegionInfo(
      'Turkmenistan - Ashgabat', 'Asia/Ashgabat', 'UTC+5', 37.9601, 58.3261),
  RegionInfo('Azerbaijan - Baku', 'Asia/Baku', 'UTC+4', 40.4093, 49.8671),

  // Europe
  RegionInfo(
      'United Kingdom - London', 'Europe/London', 'UTC+0', 51.5074, -0.1278),
  RegionInfo('United Kingdom - Birmingham', 'Europe/London', 'UTC+0', 52.4862,
      -1.8904),
  RegionInfo('Germany - Berlin', 'Europe/Berlin', 'UTC+1', 52.5200, 13.4050),
  RegionInfo('Germany - Frankfurt', 'Europe/Berlin', 'UTC+1', 50.1109, 8.6821),
  RegionInfo('France - Paris', 'Europe/Paris', 'UTC+1', 48.8566, 2.3522),
  RegionInfo('Italy - Rome', 'Europe/Rome', 'UTC+1', 41.9028, 12.4964),
  RegionInfo('Spain - Madrid', 'Europe/Madrid', 'UTC+1', 40.4168, -3.7038),
  RegionInfo(
      'Netherlands - Amsterdam', 'Europe/Amsterdam', 'UTC+1', 52.3676, 4.9041),
  RegionInfo(
      'Belgium - Brussels', 'Europe/Brussels', 'UTC+1', 50.8503, 4.3517),
  RegionInfo(
      'Sweden - Stockholm', 'Europe/Stockholm', 'UTC+1', 59.3293, 18.0686),
  RegionInfo('Norway - Oslo', 'Europe/Oslo', 'UTC+1', 59.9139, 10.7522),
  RegionInfo(
      'Denmark - Copenhagen', 'Europe/Copenhagen', 'UTC+1', 55.6761, 12.5683),
  RegionInfo(
      'Switzerland - Zurich', 'Europe/Zurich', 'UTC+1', 47.3769, 8.5417),
  RegionInfo('Austria - Vienna', 'Europe/Vienna', 'UTC+1', 48.2082, 16.3738),
  RegionInfo('Ireland - Dublin', 'Europe/Dublin', 'UTC+0', 53.3498, -6.2603),
  RegionInfo('Bosnia & Herzegovina - Sarajevo', 'Europe/Sarajevo', 'UTC+1',
      43.8563, 18.4131),
  RegionInfo('Albania - Tirana', 'Europe/Tirane', 'UTC+1', 41.3275, 19.8187),
  RegionInfo('Kosovo - Pristina', 'Europe/Belgrade', 'UTC+1', 42.6629, 21.1655),
  RegionInfo('Russia - Moscow', 'Europe/Moscow', 'UTC+3', 55.7558, 37.6173),
  RegionInfo('Greece - Athens', 'Europe/Athens', 'UTC+2', 37.9838, 23.7275),
  RegionInfo('Portugal - Lisbon', 'Europe/Lisbon', 'UTC+0', 38.7223, -9.1393),

  // Africa
  RegionInfo('Egypt - Cairo', 'Africa/Cairo', 'UTC+2', 30.0444, 31.2357),
  RegionInfo(
      'Morocco - Casablanca', 'Africa/Casablanca', 'UTC+1', 33.5731, -7.5898),
  RegionInfo('Algeria - Algiers', 'Africa/Algiers', 'UTC+1', 36.7538, 3.0588),
  RegionInfo('Tunisia - Tunis', 'Africa/Tunis', 'UTC+1', 36.8065, 10.1815),
  RegionInfo('Libya - Tripoli', 'Africa/Tripoli', 'UTC+2', 32.8872, 13.1913),
  RegionInfo('Sudan - Khartoum', 'Africa/Khartoum', 'UTC+2', 15.5007, 32.5599),
  RegionInfo('Nigeria - Abuja', 'Africa/Lagos', 'UTC+1', 9.0765, 7.3986),
  RegionInfo('Nigeria - Lagos', 'Africa/Lagos', 'UTC+1', 6.5244, 3.3792),
  RegionInfo('South Africa - Johannesburg', 'Africa/Johannesburg', 'UTC+2',
      -26.2041, 28.0473),
  RegionInfo('South Africa - Cape Town', 'Africa/Johannesburg', 'UTC+2',
      -33.9249, 18.4241),
  RegionInfo('Kenya - Nairobi', 'Africa/Nairobi', 'UTC+3', -1.2921, 36.8219),
  RegionInfo(
      'Somalia - Mogadishu', 'Africa/Mogadishu', 'UTC+3', 2.0469, 45.3182),
  RegionInfo('Ethiopia - Addis Ababa', 'Africa/Addis_Ababa', 'UTC+3', 9.0320,
      38.7469),
  RegionInfo('Senegal - Dakar', 'Africa/Dakar', 'UTC+0', 14.7167, -17.4677),

  // Americas & Oceania
  RegionInfo(
      'USA - New York (EST)', 'America/New_York', 'UTC-5', 40.7128, -74.0060),
  RegionInfo(
      'USA - Chicago (CST)', 'America/Chicago', 'UTC-6', 41.8781, -87.6298),
  RegionInfo(
      'USA - Houston (CST)', 'America/Chicago', 'UTC-6', 29.7604, -95.3698),
  RegionInfo('USA - Los Angeles (PST)', 'America/Los_Angeles', 'UTC-8', 34.0522,
      -118.2437),
  RegionInfo('Canada - Toronto', 'America/Toronto', 'UTC-5', 43.6532, -79.3832),
  RegionInfo(
      'Canada - Vancouver', 'America/Vancouver', 'UTC-8', 49.2827, -123.1207),
  RegionInfo(
      'Brazil - Sao Paulo', 'America/Sao_Paulo', 'UTC-3', -23.5505, -46.6333),
  RegionInfo(
      'Australia - Sydney', 'Australia/Sydney', 'UTC+10', -33.8688, 151.2093),
  RegionInfo('Australia - Melbourne', 'Australia/Melbourne', 'UTC+10', -37.8136,
      144.9631),
  RegionInfo(
      'Australia - Perth', 'Australia/Perth', 'UTC+8', -31.9505, 115.8605),
  RegionInfo('New Zealand - Auckland', 'Pacific/Auckland', 'UTC+12', -36.8485,
      174.7633),
];

// ============================================================================
// 2. OFFLINE SOLAR, HIJRI & SUNNAH FASTING ENGINE (100% SYNCED WITH WIDGET)
// ============================================================================

class DailySolarTimes {
  final int sehriEndMin;
  final int fajrStartMin;
  final int sunriseMin;
  final int zawwalStartMin;
  final int solarNoonMin;
  final int sunsetMin;

  const DailySolarTimes({
    required this.sehriEndMin,
    required this.fajrStartMin,
    required this.sunriseMin,
    required this.zawwalStartMin,
    required this.solarNoonMin,
    required this.sunsetMin,
  });
}

class LiveTimingStatus {
  final String icon;
  final String label;
  final String countdownMmSs;
  final String colorHex;
  final bool isForbidden;
  final String dayPhase;
  final String hijriFormatted;
  final String gregFormatted;

  const LiveTimingStatus({
    required this.icon,
    required this.label,
    required this.countdownMmSs,
    required this.colorHex,
    required this.isForbidden,
    required this.dayPhase,
    required this.hijriFormatted,
    required this.gregFormatted,
  });
}

class SolarEngine {
  static const List<String> kHijriMonthNames = [
    '',
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  static List<int> gregorianToHijri(int gy, int gm, int gd) {
    final int m = gm > 2 ? gm : gm + 12;
    final int y = gm > 2 ? gy : gy - 1;
    final int a = y ~/ 100;
    final int b = 2 - a + (a ~/ 4);
    final int jd = (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        gd +
        b -
        1524;
    final int l = jd - 1948440 + 10632;
    final int n = (l - 1) ~/ 10631;
    final int l2 = l - 10631 * n + 354;
    final int j = ((10985 - l2) ~/ 5316) * ((50 * l2) ~/ 17719) +
        (l2 ~/ 5670) * ((43 * l2) ~/ 15238);
    final int l3 = l2 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final int hMonth = ((24 * l3) ~/ 709).clamp(1, 12);
    final int hDay = (l3 - (709 * hMonth) ~/ 24).clamp(1, 30);
    final int hYear = 30 * n + j - 30;
    return [hDay, hMonth, hYear];
  }

  static tz.TZDateTime nowInRegion(RegionInfo region) {
    try {
      final location = tz.getLocation(region.timezone);
      return tz.TZDateTime.now(location);
    } catch (_) {
      final now = DateTime.now();
      return tz.TZDateTime.from(now, tz.local);
    }
  }

  static DailySolarTimes calculate(
    DateTime localDate,
    RegionInfo region,
    int manualOffsetMinutes,
  ) {
    double tzOffsetHours = 6.0;
    try {
      final loc = tz.getLocation(region.timezone);
      final tzDate = tz.TZDateTime(
          loc, localDate.year, localDate.month, localDate.day, 12, 0);
      tzOffsetHours = tzDate.timeZoneOffset.inMinutes / 60.0;
    } catch (_) {
      tzOffsetHours = DateTime.now().timeZoneOffset.inMinutes / 60.0;
    }

    final int dayOfYear = int.parse(DateFormat('D').format(localDate));
    final double gamma = (2.0 * math.pi / 365.0) * (dayOfYear - 1);

    final double eqTime = 229.18 *
        (0.000075 +
            0.001868 * math.cos(gamma) -
            0.032077 * math.sin(gamma) -
            0.014615 * math.cos(2 * gamma) -
            0.040849 * math.sin(2 * gamma));

    final double decl = 0.006918 -
        0.399912 * math.cos(gamma) +
        0.070257 * math.sin(gamma) -
        0.006758 * math.cos(2 * gamma) +
        0.000907 * math.sin(2 * gamma) -
        0.002697 * math.cos(3 * gamma) +
        0.00148 * math.sin(3 * gamma);

    final double latRad = region.lat * math.pi / 180.0;
    final double noonMinutes =
        720.0 - 4.0 * region.lng - eqTime + (tzOffsetHours * 60.0);

    double hourAngleForZenith(double zenithDeg) {
      final double zenithRad = zenithDeg * math.pi / 180.0;
      double cosH = (math.cos(zenithRad) - math.sin(latRad) * math.sin(decl)) /
          (math.cos(latRad) * math.cos(decl));
      cosH = cosH.clamp(-0.999, 0.999);
      return math.acos(cosH) * 180.0 / math.pi;
    }

    final double haSunrise = hourAngleForZenith(90.833);
    final double haFajr = hourAngleForZenith(108.0);

    final int sunrise =
        (noonMinutes - 4.0 * haSunrise).round() + manualOffsetMinutes;
    final int sunset =
        (noonMinutes + 4.0 * haSunrise).round() + manualOffsetMinutes;
    final int fajrStart =
        (noonMinutes - 4.0 * haFajr).round() + manualOffsetMinutes;
    final int sehriEnd = fajrStart - 3;
    final int noon = noonMinutes.round() + manualOffsetMinutes;
    final int zawwalStart = noon - 8;

    return DailySolarTimes(
      sehriEndMin: sehriEnd,
      fajrStartMin: fajrStart,
      sunriseMin: sunrise,
      zawwalStartMin: zawwalStart,
      solarNoonMin: noon,
      sunsetMin: sunset,
    );
  }

  static String formatMinutes12h(int totalMinutes) {
    int normalized = totalMinutes % 1440;
    if (normalized < 0) normalized += 1440;
    final int h24 = normalized ~/ 60;
    final int m = normalized % 60;
    final String period = h24 >= 12 ? 'PM' : 'AM';
    int h12 = h24 % 12;
    if (h12 == 0) h12 = 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  static String formatCountdownMmSs(int currentSecOfDay, int targetMinOfDay) {
    final int targetSecOfDay = targetMinOfDay * 60;
    final int rem = (targetSecOfDay - currentSecOfDay).clamp(0, 86400);
    final int m = rem ~/ 60;
    final int s = rem % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String? getSunnahFastReasonFromParts(int hDay, int hMonth) {
    if (hMonth == 9) return null;
    if (hMonth == 1 && (hDay == 9 || hDay == 10)) {
      return 'Ashura Fast ($hDay Muharram)';
    }
    if (hMonth == 12 && hDay == 9) {
      return 'Day of Arafah Fast (9 Dhul Hijjah)';
    }
    if (hMonth == 10 && (hDay >= 2 && hDay <= 7)) {
      return 'Shawwal Sunnah Fast ($hDay Shawwal)';
    }
    if (hDay >= 13 && hDay <= 15) {
      return 'Ayyam al-Beed Fast ($hDay ${kHijriMonthNames[hMonth]})';
    }
    return null;
  }

  static LiveTimingStatus getLiveStatus({
    required RegionInfo region,
    required int manualOffsetMinutes,
    required int hijriDayAdjustment,
    required bool sunnahFastingEnabled,
  }) {
    final now = nowInRegion(region);
    final int currentMin = now.hour * 60 + now.minute;
    final int currentSec = currentMin * 60 + now.second;
    final times = calculate(now, region, manualOffsetMinutes);

    DateTime hijriBaseDate = DateTime(now.year, now.month, now.day);
    if (currentMin >= times.sunsetMin) {
      hijriBaseDate = hijriBaseDate.add(const Duration(days: 1));
    }
    hijriBaseDate = hijriBaseDate.add(Duration(days: hijriDayAdjustment));
    final hParts = gregorianToHijri(
        hijriBaseDate.year, hijriBaseDate.month, hijriBaseDate.day);
    final int hDay = hParts[0];
    final int hMonth = hParts[1];
    final int hYear = hParts[2];
    final String hijriStr = '$hDay ${kHijriMonthNames[hMonth]} $hYear';
    final String gregStr = DateFormat('EEE, d MMM').format(now);
    final bool isRamadan = (hMonth == 9);
    final bool isSunnahFast = sunnahFastingEnabled &&
        getSunnahFastReasonFromParts(hDay, hMonth) != null;

    String phase = 'night';
    if (currentMin >= times.fajrStartMin &&
        currentMin < times.sunriseMin + 150) {
      phase = 'sunrise';
    } else if (currentMin >= times.sunriseMin + 150 &&
        currentMin < times.sunsetMin - 60) {
      phase = 'midday';
    } else if (currentMin >= times.sunsetMin - 60 &&
        currentMin < times.sunsetMin + 30) {
      phase = 'sunset';
    } else {
      phase = 'night';
    }

    if (currentMin >= times.sunriseMin && currentMin < times.sunriseMin + 15) {
      return LiveTimingStatus(
        icon: '⛔',
        label: 'Sunrise (No Salah)',
        countdownMmSs: formatCountdownMmSs(currentSec, times.sunriseMin + 15),
        colorHex: '#FB7185',
        isForbidden: true,
        dayPhase: 'sunrise',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if (currentMin >= times.zawwalStartMin &&
        currentMin < times.solarNoonMin + 8) {
      return LiveTimingStatus(
        icon: '⛔',
        label: 'Zawwal (No Salah)',
        countdownMmSs: formatCountdownMmSs(currentSec, times.solarNoonMin + 8),
        colorHex: '#FB7185',
        isForbidden: true,
        dayPhase: 'midday',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if (currentMin >= times.sunsetMin - 15 && currentMin < times.sunsetMin) {
      return LiveTimingStatus(
        icon: '⛔',
        label: 'Sunset (No Salah)',
        countdownMmSs: formatCountdownMmSs(currentSec, times.sunsetMin),
        colorHex: '#FB7185',
        isForbidden: true,
        dayPhase: 'sunset',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if (currentMin >= times.sehriEndMin && currentMin < times.fajrStartMin) {
      return LiveTimingStatus(
        icon: '⏳',
        label: 'Fajr Pause',
        countdownMmSs: formatCountdownMmSs(currentSec, times.fajrStartMin),
        colorHex: '#FBBF24',
        isForbidden: false,
        dayPhase: 'sunrise',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if ((isRamadan || isSunnahFast) &&
        currentMin >= times.sehriEndMin - 30 &&
        currentMin < times.sehriEndMin) {
      return LiveTimingStatus(
        icon: '🥣',
        label: 'Sehri Left',
        countdownMmSs: formatCountdownMmSs(currentSec, times.sehriEndMin),
        colorHex: '#38BDF8',
        isForbidden: false,
        dayPhase: 'night',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if (currentMin >= times.sunsetMin && currentMin < times.sunsetMin + 30) {
      return LiveTimingStatus(
        icon: '🍽️',
        label: 'Iftar Now (${formatMinutes12h(times.sunsetMin)})',
        countdownMmSs: '',
        colorHex: '#34D399',
        isForbidden: false,
        dayPhase: 'sunset',
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    if (currentMin >= times.fajrStartMin && currentMin < times.sunsetMin) {
      if (isSunnahFast) {
        return LiveTimingStatus(
          icon: '✨',
          label: 'Sunnah Fast • Salah Open',
          countdownMmSs: '',
          colorHex: '#34D399',
          isForbidden: false,
          dayPhase: phase,
          hijriFormatted: hijriStr,
          gregFormatted: gregStr,
        );
      }
      final String openIcon = phase == 'sunrise'
          ? '🌅'
          : phase == 'midday'
              ? '☀️'
              : '🌇';

      return LiveTimingStatus(
        icon: openIcon,
        label: 'Salah Open',
        countdownMmSs: '',
        colorHex: '#F8FAFC',
        isForbidden: false,
        dayPhase: phase,
        hijriFormatted: hijriStr,
        gregFormatted: gregStr,
      );
    }

    return LiveTimingStatus(
      icon: '',
      label: '',
      countdownMmSs: '',
      colorHex: '#F8FAFC',
      isForbidden: false,
      dayPhase: 'night',
      hijriFormatted: hijriStr,
      gregFormatted: gregStr,
    );
  }
}

// ============================================================================
// 3. NATIVE AUDIO & BACKGROUND ALARM ENGINE (9 ALERTS + IN-APP VOLUME)
// ============================================================================

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const MethodChannel _audioChannel =
      MethodChannel('com.ahm.tasbih/audio');

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(initSettings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
      _initialized = true;
    } catch (_) {}
  }

  Future<void> setAlertVolume(double volume) async {
    try {
      await _audioChannel.invokeMethod('setAlertVolume', {'volume': volume});
    } catch (_) {}
  }

  Future<void> playRawTone(String rawNameWithoutExt,
      {double volume = 0.6}) async {
    try {
      await _audioChannel.invokeMethod('playRaw', {
        'name': rawNameWithoutExt,
        'volume': volume,
      });
    } catch (_) {}
  }

  Future<void> rescheduleAll({
    required RegionInfo region,
    required int manualOffsetMinutes,
    required int hijriDayAdjustment,
    required double alertVolume,
    required bool alertTahajjud,
    required int tahajjudMinutesBeforeFajr,
    required bool alertSehriStart,
    required bool alertSehriWarning,
    required bool alertSehriStop,
    required bool alertFajrAzan,
    required bool alertIftarTakbir,
    required bool alertForbiddenTimes,
    required bool alertSunnahFasting,
  }) async {
    try {
      await init();
      await setAlertVolume(alertVolume);
      await _plugin.cancelAll();
      await _audioChannel.invokeMethod('cancelAllNativeAlarms', {'maxId': 350});

      tz.Location location;
      try {
        location = tz.getLocation(region.timezone);
      } catch (_) {
        location = tz.local;
      }

      final now = tz.TZDateTime.now(location);
      int idCounter = 100;

      for (int dayOffset = 0; dayOffset <= 2; dayOffset++) {
        final targetDate = now.add(Duration(days: dayOffset));
        final solar =
            SolarEngine.calculate(targetDate, region, manualOffsetMinutes);

        final hijriDayDate = DateTime(
                targetDate.year, targetDate.month, targetDate.day)
            .add(Duration(days: hijriDayAdjustment));
        final hParts = SolarEngine.gregorianToHijri(
            hijriDayDate.year, hijriDayDate.month, hijriDayDate.day);
        final sunnahReason =
            SolarEngine.getSunnahFastReasonFromParts(hParts[0], hParts[1]);
        final bool isSunnahDay =
            alertSunnahFasting && sunnahReason != null;

        Future<void> scheduleNativeBackgroundAlert({
          required int minuteOfDay,
          required String rawSoundName,
          required String title,
          required String body,
          DateTime? customBaseDate,
        }) async {
          final base = customBaseDate ?? targetDate;
          final int h = (minuteOfDay ~/ 60).clamp(0, 23);
          final int m = (minuteOfDay % 60).clamp(0, 59);
          final scheduled = tz.TZDateTime(
            location,
            base.year,
            base.month,
            base.day,
            h,
            m,
          );

          if (scheduled.isAfter(now)) {
            final int alarmId = idCounter++;
            await _audioChannel.invokeMethod('scheduleNativeAlarm', {
              'id': alarmId,
              'triggerMillis': scheduled.millisecondsSinceEpoch,
              'rawName': rawSoundName,
              'title': title,
              'body': body,
            });
          }
        }

        if (alertTahajjud) {
          final tahajjudMin = solar.fajrStartMin - tahajjudMinutesBeforeFajr;
          await scheduleNativeBackgroundAlert(
            minuteOfDay: tahajjudMin,
            rawSoundName: 'sehri_start',
            title: '🌌 Tahajjud Prayer Time',
            body:
                '$tahajjudMinutesBeforeFajr mins left before Fajr (${SolarEngine.formatMinutes12h(solar.fajrStartMin)}).',
          );
        }

        if (isSunnahDay && dayOffset > 0) {
          final prevDate = now.add(Duration(days: dayOffset - 1));
          final prevSolar =
              SolarEngine.calculate(prevDate, region, manualOffsetMinutes);
          await scheduleNativeBackgroundAlert(
            minuteOfDay: prevSolar.sunsetMin + 25,
            rawSoundName: 'sehri_start',
            title: '🌙 Sunnah Fast Tomorrow: $sunnahReason',
            body:
                'Prepare for Sehri tonight. Sehri ends at ${SolarEngine.formatMinutes12h(solar.sehriEndMin)}.',
            customBaseDate: prevDate,
          );
        }

        if (alertSehriStart || isSunnahDay) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sehriEndMin - 60,
            rawSoundName: 'sehri_start',
            title: isSunnahDay
                ? '🥣 Sehri for $sunnahReason'
                : '🥣 Sehri Time Started',
            body:
                'Sehri ends at ${SolarEngine.formatMinutes12h(solar.sehriEndMin)} (${region.name})',
          );
        }

        if (alertSehriWarning || isSunnahDay) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sehriEndMin - 20,
            rawSoundName: 'sehri_warning',
            title: '⏳ 20 Minutes Left for Sehri',
            body:
                'Wrap up Sehri before ${SolarEngine.formatMinutes12h(solar.sehriEndMin)}.',
          );
        }

        if (alertSehriStop || isSunnahDay) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sehriEndMin,
            rawSoundName: 'urgent_alert',
            title: '🛑 Sehri Time Ended — Stop Eating',
            body:
                '3-minute pause window active. Fajr begins at ${SolarEngine.formatMinutes12h(solar.fajrStartMin)}.',
          );
        }

        if (alertFajrAzan) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.fajrStartMin,
            rawSoundName: 'fajr_azan',
            title: '🕌 Fajr Time Started',
            body:
                'Fajr begins at ${SolarEngine.formatMinutes12h(solar.fajrStartMin)} (${region.name})',
          );
        }

        if (alertIftarTakbir || isSunnahDay) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sunsetMin,
            rawSoundName: 'iftar_takbir',
            title: isSunnahDay
                ? '🍽️ Iftar Time ($sunnahReason)'
                : '🍽️ Iftar & Maghrib Time Now',
            body:
                'Sunset reached at ${SolarEngine.formatMinutes12h(solar.sunsetMin)} (${region.name})',
          );
        }

        if (alertForbiddenTimes) {
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sunriseMin,
            rawSoundName: 'urgent_alert',
            title: '⛔ Forbidden Time: Sunrise',
            body: 'Avoid voluntary Salah for 15 minutes during sunrise.',
          );
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.zawwalStartMin,
            rawSoundName: 'urgent_alert',
            title: '⛔ Forbidden Time: Zawwal (Midday)',
            body: 'Solar zenith window (~16 mins). Pause Salah until Dhuhr.',
          );
          await scheduleNativeBackgroundAlert(
            minuteOfDay: solar.sunsetMin - 15,
            rawSoundName: 'urgent_alert',
            title: '⛔ Forbidden Time: Sunset',
            body: 'Avoid Salah during the last 15 minutes before sunset.',
          );
        }
      }
    } catch (_) {}
  }
}

// ============================================================================
// 4. HOME WIDGET SYNC HELPER
// ============================================================================

class WidgetSyncService {
  static Future<void> sync({
    required int totalTodayAllDhikrs,
    required RegionInfo region,
    required int manualOffset,
    required int hijriOffset,
    required bool sunnahFastingEnabled,
  }) async {
    try {
      final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await HomeWidget.saveWidgetData<String>('today_date_key', dateKey);
      await HomeWidget.saveWidgetData<String>(
          'today_count_only', '📿 $totalTodayAllDhikrs');
      await HomeWidget.saveWidgetData<String>('region_tz', region.timezone);
      await HomeWidget.saveWidgetData<String>(
          'region_lat', region.lat.toString());
      await HomeWidget.saveWidgetData<String>(
          'region_lng', region.lng.toString());
      await HomeWidget.saveWidgetData<int>('manual_offset', manualOffset);
      await HomeWidget.saveWidgetData<int>('hijri_offset', hijriOffset);
      await HomeWidget.saveWidgetData<bool>(
          'sunnah_fasting_enabled', sunnahFastingEnabled);

      await HomeWidget.updateWidget(
        name: 'TasbihWidgetProvider',
        qualifiedAndroidName: 'com.ahm.tasbih.TasbihWidgetProvider',
      );
    } catch (_) {}
  }
}

// ============================================================================
// 5. MAIN APPLICATION
// ============================================================================

enum AppThemeMode { dark, light, amoled }

class TasbihApp extends StatefulWidget {
  const TasbihApp({super.key});

  @override
  State<TasbihApp> createState() => _TasbihAppState();
}

class _TasbihAppState extends State<TasbihApp> with WidgetsBindingObserver {
  bool _isInitializing = true;
  bool _showOnboarding = false;

  List<DhikrItem> _dhikrList = [];
  int _selectedDhikrIndex = 0;

  Map<String, int> _dhikrSessionCounts = {};
  Map<String, int> _dhikrTodayCounts = {};
  Map<String, int> _dhikrLifetimeCounts = {};
  String _lastActiveDate = '';

  Map<String, int> _weeklyHistory = {};

  String _selectedLangCode = 'en';
  List<DuaItem> _loadedDuas = [];
  List<DuaItem> _customDuas = [];
  Set<String> _favoriteDuaUids = {};
  bool _duasLoading = false;

  AppThemeMode _themeMode = AppThemeMode.dark;
  double _fontScale = 1.0;
  int _regionIndex = 0;
  int _manualTimeOffset = 0;
  int _hijriDayOffset = 0;

  double _alertVolume = 0.60;
  bool _alertTahajjud = false;
  int _tahajjudMinutesBeforeFajr = 45;
  bool _alertSehriStart = true;
  bool _alertSehriWarning = true;
  bool _alertSehriStop = true;
  bool _alertFajrAzan = true;
  bool _alertIftarTakbir = true;
  bool _alertForbiddenTimes = true;
  bool _alertTargetChime = true;
  bool _alertSunnahFasting = true;

  Timer? _clockTimer;
  int _lastWidgetSyncMinute = -1;
  late LiveTimingStatus _liveStatus;

  static const List<DhikrItem> _defaultDhikrs = [
    DhikrItem(
      id: '1',
      title: 'SubhanAllah',
      arabic: 'سُبْحَانَ اللَّهِ',
      meaning: 'Glory be to Allah',
      target: 33,
      isEnabledOnHome: true,
    ),
    DhikrItem(
      id: '2',
      title: 'Alhamdulillah',
      arabic: 'ٱلْحَمْدُ لِلَّٰهِ',
      meaning: 'Praise be to Allah',
      target: 33,
      isEnabledOnHome: true,
    ),
    DhikrItem(
      id: '3',
      title: 'Allahu Akbar',
      arabic: 'اللَّهُ أَكْبَرُ',
      meaning: 'Allah is the Greatest',
      target: 34,
      isEnabledOnHome: true,
    ),
    DhikrItem(
      id: '4',
      title: 'Astaghfirullah',
      arabic: 'أَسْتَغْفِرُ اللَّهَ',
      meaning: 'I seek forgiveness from Allah',
      target: 100,
      isEnabledOnHome: true,
    ),
    DhikrItem(
      id: '5',
      title: 'La ilaha illallah',
      arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
      meaning: 'There is no deity worthy of worship except Allah',
      target: 100,
      isEnabledOnHome: true,
    ),
    DhikrItem(
      id: '6',
      title: 'SubhanAllahi wa bihamdihi',
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      meaning: 'Glory and praise be to Allah',
      target: 100,
      isEnabledOnHome: true,
    ),
  ];

  List<DhikrItem> get _activeHomeDhikrs {
    final enabled = _dhikrList.where((d) => d.isEnabledOnHome).toList();
    return enabled.isNotEmpty ? enabled : _dhikrList;
  }

  List<DuaItem> get _allCombinedDuas => [..._customDuas, ..._loadedDuas];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dhikrList = List.from(_defaultDhikrs);
    _lastActiveDate = _todayKey();
    _liveStatus = SolarEngine.getLiveStatus(
      region: kGlobalRegions[_regionIndex],
      manualOffsetMinutes: _manualTimeOffset,
      hijriDayAdjustment: _hijriDayOffset,
      sunnahFastingEnabled: _alertSunnahFasting,
    );
    _loadData();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _refreshLiveStatus(syncWidgetAlso: false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshLiveStatus(syncWidgetAlso: true);
    }
  }

  String _todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  void _ensureDateRollover() {
    final today = _todayKey();
    if (_lastActiveDate != today) {
      _dhikrTodayCounts.clear();
      _lastActiveDate = today;
    }
  }

  int get _totalTodayAcrossAllDhikrs {
    _ensureDateRollover();
    int sum = 0;
    for (final v in _dhikrTodayCounts.values) {
      sum += v;
    }
    return sum;
  }

  Future<void> _loadDuasForLanguage(String langCode) async {
    if (mounted) {
      setState(() => _duasLoading = true);
    }
    try {
      final raw = await rootBundle.loadString('assets/duas/$langCode.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['duas'] as List? ?? [])
          .map((e) => DuaItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) {
        setState(() {
          _loadedDuas = list;
          _duasLoading = false;
        });
      }
    } catch (_) {
      if (langCode != 'en') {
        await _loadDuasForLanguage('en');
      } else if (mounted) {
        setState(() => _duasLoading = false);
      }
    }
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final hasSeenIntro = prefs.getBool('has_seen_onboarding_v1') ?? false;

    final rawList = prefs.getString('dhikr_list');
    if (rawList != null) {
      try {
        final decoded = jsonDecode(rawList) as List;
        if (decoded.isNotEmpty) {
          _dhikrList = decoded.map((e) => DhikrItem.fromJson(e)).toList();
        }
      } catch (_) {}
    }
    if (!_dhikrList.any((d) => d.isEnabledOnHome) && _dhikrList.isNotEmpty) {
      _dhikrList[0] = _dhikrList[0].copyWith(isEnabledOnHome: true);
    }

    _selectedDhikrIndex = (prefs.getInt('selected_dhikr_index') ?? 0)
        .clamp(0, _activeHomeDhikrs.length - 1);

    _lastActiveDate = prefs.getString('last_active_date') ?? _todayKey();

    final rawSessionMap = prefs.getString('dhikr_session_map');
    if (rawSessionMap != null) {
      try {
        final Map<String, dynamic> m = jsonDecode(rawSessionMap);
        _dhikrSessionCounts =
            m.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }

    final rawTodayMap = prefs.getString('dhikr_today_map');
    if (rawTodayMap != null) {
      try {
        final Map<String, dynamic> m = jsonDecode(rawTodayMap);
        _dhikrTodayCounts = m.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }

    final rawLifetimeMap = prefs.getString('dhikr_lifetime_map');
    if (rawLifetimeMap != null) {
      try {
        final Map<String, dynamic> m = jsonDecode(rawLifetimeMap);
        _dhikrLifetimeCounts =
            m.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }

    final rawHistory = prefs.getString('weekly_history');
    if (rawHistory != null) {
      try {
        final Map<String, dynamic> map = jsonDecode(rawHistory);
        _weeklyHistory = map.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }

    final rawCustomDuas = prefs.getString('custom_duas_list');
    if (rawCustomDuas != null) {
      try {
        final decoded = jsonDecode(rawCustomDuas) as List;
        _customDuas =
            decoded.map((e) => DuaItem.fromCustomJson(e)).toList();
      } catch (_) {}
    }

    final savedFavs = prefs.getStringList('favorite_dua_uids');
    if (savedFavs != null) {
      _favoriteDuaUids = savedFavs.toSet();
    }

    _ensureDateRollover();
    _weeklyHistory[_todayKey()] = _totalTodayAcrossAllDhikrs;

    _selectedLangCode = prefs.getString('selected_lang_code') ?? 'en';
    final themeIdx = prefs.getInt('theme_mode') ?? 0;
    _themeMode =
        AppThemeMode.values[themeIdx.clamp(0, AppThemeMode.values.length - 1)];
    _fontScale = prefs.getDouble('font_scale') ?? 1.0;
    _regionIndex =
        (prefs.getInt('region_index') ?? 0).clamp(0, kGlobalRegions.length - 1);
    _manualTimeOffset =
        (prefs.getInt('manual_time_offset') ?? 0).clamp(-30, 30);
    _hijriDayOffset = (prefs.getInt('hijri_day_offset') ?? 0).clamp(-2, 2);

    _alertVolume = (prefs.getDouble('alert_volume') ?? 0.60).clamp(0.10, 1.0);
    _alertTahajjud = prefs.getBool('alert_tahajjud') ?? false;
    _tahajjudMinutesBeforeFajr =
        (prefs.getInt('tahajjud_minutes_before_fajr') ?? 45).clamp(30, 120);
    _alertSehriStart = prefs.getBool('alert_sehri_start') ?? true;
    _alertSehriWarning = prefs.getBool('alert_sehri_warning') ?? true;
    _alertSehriStop = prefs.getBool('alert_sehri_stop') ?? true;
    _alertFajrAzan = prefs.getBool('alert_fajr_azan') ?? true;
    _alertIftarTakbir = prefs.getBool('alert_iftar_takbir') ?? true;
    _alertForbiddenTimes = prefs.getBool('alert_forbidden_times') ?? true;
    _alertTargetChime = prefs.getBool('alert_target_chime') ?? true;
    _alertSunnahFasting = prefs.getBool('alert_sunnah_fasting') ?? true;

    await _loadDuasForLanguage(_selectedLangCode);

    if (mounted) {
      setState(() {
        _showOnboarding = !hasSeenIntro;
        _isInitializing = false;
      });
      _refreshLiveStatus(syncWidgetAlso: true);
      _rescheduleNotifications();
    }
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding_v1', true);
    if (mounted) {
      setState(() {
        _showOnboarding = false;
      });
    }
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'dhikr_list', jsonEncode(_dhikrList.map((e) => e.toJson()).toList()));
    await prefs.setInt('selected_dhikr_index', _selectedDhikrIndex);
    await prefs.setString('last_active_date', _lastActiveDate);
    await prefs.setString(
        'dhikr_session_map', jsonEncode(_dhikrSessionCounts));
    await prefs.setString('dhikr_today_map', jsonEncode(_dhikrTodayCounts));
    await prefs.setString(
        'dhikr_lifetime_map', jsonEncode(_dhikrLifetimeCounts));
    await prefs.setString('weekly_history', jsonEncode(_weeklyHistory));

    await prefs.setString('custom_duas_list',
        jsonEncode(_customDuas.map((e) => e.toCustomJson()).toList()));
    await prefs.setStringList('favorite_dua_uids', _favoriteDuaUids.toList());

    await prefs.setString('selected_lang_code', _selectedLangCode);
    await prefs.setInt('theme_mode', _themeMode.index);
    await prefs.setDouble('font_scale', _fontScale);
    await prefs.setInt('region_index', _regionIndex);
    await prefs.setInt('manual_time_offset', _manualTimeOffset);
    await prefs.setInt('hijri_day_offset', _hijriDayOffset);

    await prefs.setDouble('alert_volume', _alertVolume);
    await prefs.setBool('alert_tahajjud', _alertTahajjud);
    await prefs.setInt(
        'tahajjud_minutes_before_fajr', _tahajjudMinutesBeforeFajr);
    await prefs.setBool('alert_sehri_start', _alertSehriStart);
    await prefs.setBool('alert_sehri_warning', _alertSehriWarning);
    await prefs.setBool('alert_sehri_stop', _alertSehriStop);
    await prefs.setBool('alert_fajr_azan', _alertFajrAzan);
    await prefs.setBool('alert_iftar_takbir', _alertIftarTakbir);
    await prefs.setBool('alert_forbidden_times', _alertForbiddenTimes);
    await prefs.setBool('alert_target_chime', _alertTargetChime);
    await prefs.setBool('alert_sunnah_fasting', _alertSunnahFasting);
  }

  void _refreshLiveStatus({bool syncWidgetAlso = false}) {
    _ensureDateRollover();
    final combinedToday = _totalTodayAcrossAllDhikrs;
    _weeklyHistory[_todayKey()] = combinedToday;
    final region = kGlobalRegions[_regionIndex];

    final status = SolarEngine.getLiveStatus(
      region: region,
      manualOffsetMinutes: _manualTimeOffset,
      hijriDayAdjustment: _hijriDayOffset,
      sunnahFastingEnabled: _alertSunnahFasting,
    );
    if (mounted) {
      setState(() {
        _liveStatus = status;
      });
    }

    final nowMin = DateTime.now().minute;
    if (syncWidgetAlso || nowMin != _lastWidgetSyncMinute) {
      _lastWidgetSyncMinute = nowMin;
      WidgetSyncService.sync(
        totalTodayAllDhikrs: combinedToday,
        region: region,
        manualOffset: _manualTimeOffset,
        hijriOffset: _hijriDayOffset,
        sunnahFastingEnabled: _alertSunnahFasting,
      );
    }
  }

  void _rescheduleNotifications() {
    NotificationService.instance.rescheduleAll(
      region: kGlobalRegions[_regionIndex],
      manualOffsetMinutes: _manualTimeOffset,
      hijriDayAdjustment: _hijriDayOffset,
      alertVolume: _alertVolume,
      alertTahajjud: _alertTahajjud,
      tahajjudMinutesBeforeFajr: _tahajjudMinutesBeforeFajr,
      alertSehriStart: _alertSehriStart,
      alertSehriWarning: _alertSehriWarning,
      alertSehriStop: _alertSehriStop,
      alertFajrAzan: _alertFajrAzan,
      alertIftarTakbir: _alertIftarTakbir,
      alertForbiddenTimes: _alertForbiddenTimes,
      alertSunnahFasting: _alertSunnahFasting,
    );
  }

  void _incrementCounter() {
    _ensureDateRollover();
    final visibleList = _activeHomeDhikrs;
    final safeIdx = _selectedDhikrIndex.clamp(0, visibleList.length - 1);
    final currentDhikr = visibleList[safeIdx];
    final String dId = currentDhikr.id;

    setState(() {
      final int prevSession = _dhikrSessionCounts[dId] ?? 0;
      final int nextSession =
          prevSession >= currentDhikr.target ? 1 : prevSession + 1;
      _dhikrSessionCounts[dId] = nextSession;

      if (nextSession == currentDhikr.target) {
        HapticFeedback.heavyImpact();
        if (_alertTargetChime) {
          NotificationService.instance
              .playRawTone('target_chime', volume: _alertVolume);
        }
      } else {
        HapticFeedback.lightImpact();
      }

      _dhikrTodayCounts[dId] = (_dhikrTodayCounts[dId] ?? 0) + 1;
      _dhikrLifetimeCounts[dId] = (_dhikrLifetimeCounts[dId] ?? 0) + 1;
      _weeklyHistory[_todayKey()] = _totalTodayAcrossAllDhikrs;
    });

    _saveAll();
    final region = kGlobalRegions[_regionIndex];
    WidgetSyncService.sync(
      totalTodayAllDhikrs: _totalTodayAcrossAllDhikrs,
      region: region,
      manualOffset: _manualTimeOffset,
      hijriOffset: _hijriDayOffset,
      sunnahFastingEnabled: _alertSunnahFasting,
    );
  }

  void _resetCurrentSession() {
    HapticFeedback.mediumImpact();
    final visibleList = _activeHomeDhikrs;
    final safeIdx = _selectedDhikrIndex.clamp(0, visibleList.length - 1);
    final dId = visibleList[safeIdx].id;
    setState(() {
      _dhikrSessionCounts[dId] = 0;
    });
    _saveAll();
  }

  void _resetCurrentDhikrLifetime() {
    HapticFeedback.heavyImpact();
    final visibleList = _activeHomeDhikrs;
    final safeIdx = _selectedDhikrIndex.clamp(0, visibleList.length - 1);
    final dId = visibleList[safeIdx].id;
    setState(() {
      _dhikrLifetimeCounts[dId] = 0;
    });
    _saveAll();
  }

  void _switchDhikr(int delta) {
    HapticFeedback.selectionClick();
    final visibleList = _activeHomeDhikrs;
    setState(() {
      _selectedDhikrIndex =
          (_selectedDhikrIndex + delta + visibleList.length) %
              visibleList.length;
    });
    _saveAll();
  }

  Color get _bgColor {
    switch (_themeMode) {
      case AppThemeMode.light:
        return const Color(0xFFF8F9FA);
      case AppThemeMode.amoled:
        return const Color(0xFF000000);
      case AppThemeMode.dark:
        return const Color(0xFF0F131A);
    }
  }

  Color get _cardColor {
    switch (_themeMode) {
      case AppThemeMode.light:
        return const Color(0xFFFFFFFF);
      case AppThemeMode.amoled:
        return const Color(0xFF0D0F12);
      case AppThemeMode.dark:
        return const Color(0xFF171D26);
    }
  }

  Color get _primaryText => _themeMode == AppThemeMode.light
      ? const Color(0xFF111827)
      : const Color(0xFFF8FAFC);

  Color get _secondaryText => _themeMode == AppThemeMode.light
      ? const Color(0xFF6B7280)
      : const Color(0xFF94A3B8);

  Color get _accentEmerald => _themeMode == AppThemeMode.light
      ? const Color(0xFF059669)
      : const Color(0xFF34D399);

  @override
  Widget build(BuildContext context) {
    final isLight = _themeMode == AppThemeMode.light;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tasbih',
      theme: ThemeData(
        brightness: isLight ? Brightness.light : Brightness.dark,
        scaffoldBackgroundColor: _bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accentEmerald,
          brightness: isLight ? Brightness.light : Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: _isInitializing
          ? Scaffold(
              backgroundColor: _bgColor,
              body: Center(
                child: CircularProgressIndicator(color: _accentEmerald),
              ),
            )
          : (_showOnboarding ? _buildSingleWelcomeGuide() : _buildHomeScreen()),
    );
  }

  // ==========================================================================
  // SINGLE-CARD ONE-TIME WELCOME & FEATURE GUIDE
  // ==========================================================================

  Widget _buildSingleWelcomeGuide() {
    Widget featureRow(IconData icon, String title, String desc) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: _accentEmerald.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: _accentEmerald),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: _primaryText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: _secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 6),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _accentEmerald.withOpacity(0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                      width: 2, color: _accentEmerald.withOpacity(0.45)),
                ),
                child: Icon(Icons.mosque_rounded,
                    size: 34, color: _accentEmerald),
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome to Tasbih',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _primaryText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Quick Guide to All Features',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _accentEmerald,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      width: 1.5,
                      color: _secondaryText.withOpacity(0.24),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        featureRow(
                          Icons.touch_app_rounded,
                          'Smart Dhikr Counter',
                          'Tap anywhere on the screen to count. Switch Dhikr using ▲ / ▼ arrows, tick your preferred Dhikr in Manage Dhikr List, and hear a chime when your target completes.',
                        ),
                        featureRow(
                          Icons.headphones_rounded,
                          'Offline Ruqyah Shari\'ah Player',
                          'Download or import Ruqyah Audios and Surahs, build custom repeat sequences with Your Choice, and listen in the background with lock-screen controls.',
                        ),
                        featureRow(
                          Icons.menu_book_rounded,
                          '115 Duas in 12 Languages',
                          'Read authentic daily Duas with Arabic text, pronunciation (transliteration), and translation in 12 languages.',
                        ),
                        featureRow(
                          Icons.notifications_active_rounded,
                          '9 Islamic Background Alerts',
                          'Automatic audio alerts for Tahajjud, Sehri, Fajr, Iftar, Sunnah fasting & forbidden Salah times—with in-app volume slider and instant stop via Volume or Power keys.',
                        ),
                        featureRow(
                          Icons.widgets_rounded,
                          'Live 4×1 Scenic Home Widget',
                          'Add the 4×1 widget to your home screen for Hijri dates, daily Dhikr counts, 8 time-of-day themes, and live MM:SS countdowns during forbidden Salah times.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentEmerald,
                    foregroundColor: Colors.black,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _completeOnboarding,
                  child: const Text(
                    'Get Started',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // HOME SCREEN
  // ==========================================================================

  Widget _buildHomeScreen() {
    _ensureDateRollover();
    final visibleList = _activeHomeDhikrs;
    final int safeIdx = _selectedDhikrIndex.clamp(0, visibleList.length - 1);
    final currentDhikr = visibleList[safeIdx];
    final String dId = currentDhikr.id;
    final int currentSession = _dhikrSessionCounts[dId] ?? 0;
    final int currentDhikrToday = _dhikrTodayCounts[dId] ?? 0;
    final int currentDhikrTotal = _dhikrLifetimeCounts[dId] ?? 0;

    final double progress = currentDhikr.target > 0
        ? (currentSession / currentDhikr.target).clamp(0.0, 1.0)
        : 0.0;
    final bool isTargetHit = currentSession >= currentDhikr.target;

    final String statusDisplay = _liveStatus.countdownMmSs.isNotEmpty
        ? '${_liveStatus.icon} ${_liveStatus.label} (${_liveStatus.countdownMmSs})'
        : '${_liveStatus.icon} ${_liveStatus.label}';

    return Builder(
      builder: (navContext) => Scaffold(
        backgroundColor: _bgColor,
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _incrementCounter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Tasbih',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: _primaryText,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              width: 1.5,
                              color: _liveStatus.isForbidden
                                  ? const Color(0xFFFB7185).withOpacity(0.6)
                                  : _secondaryText.withOpacity(0.25),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_liveStatus.label.isNotEmpty) ...[
                                Text(
                                  statusDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: _liveStatus.isForbidden
                                        ? const Color(0xFFFB7185)
                                        : _accentEmerald,
                                  ),
                                ),
                                const SizedBox(height: 1),
                              ],
                              Text(
                                _liveStatus.hijriFormatted,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize:
                                      _liveStatus.label.isEmpty ? 11.5 : 10,
                                  fontWeight: FontWeight.w700,
                                  color: _liveStatus.label.isEmpty
                                      ? _primaryText
                                      : _secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () {
                          Navigator.of(navContext).push(
                            MaterialPageRoute(
                              builder: (_) => _buildMenuPage(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              width: 1.5,
                              color: _secondaryText.withOpacity(0.25),
                            ),
                          ),
                          child: Icon(Icons.menu_rounded,
                              color: _primaryText, size: 24),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        width: 1.5,
                        color: _secondaryText.withOpacity(0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                currentDhikr.title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13 * _fontScale,
                                  fontWeight: FontWeight.w800,
                                  color: _accentEmerald,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                currentDhikr.arabic,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  fontSize: 22 * _fontScale,
                                  fontWeight: FontWeight.w800,
                                  height: 1.3,
                                  color: _primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentDhikr.meaning,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5 * _fontScale,
                                  fontWeight: FontWeight.w600,
                                  color: _secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _switchDhikr(-1),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(Icons.keyboard_arrow_up_rounded,
                                    color: _primaryText, size: 24),
                              ),
                            ),
                            Text(
                              '${safeIdx + 1}/${visibleList.length}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: _secondaryText,
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _switchDhikr(1),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(Icons.keyboard_arrow_down_rounded,
                                    color: _primaryText, size: 24),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 225,
                            height: 225,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 10,
                              backgroundColor: _secondaryText.withOpacity(0.15),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isTargetHit
                                    ? const Color(0xFFFBBF24)
                                    : _accentEmerald,
                              ),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$currentSession',
                                style: TextStyle(
                                  fontSize: 64,
                                  fontWeight: FontWeight.w900,
                                  color: _primaryText,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isTargetHit
                                    ? 'Target Reached • Tap for 1'
                                    : 'Target: ${currentDhikr.target}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isTargetHit
                                      ? const Color(0xFFFBBF24)
                                      : _secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: _resetCurrentSession,
                        child: Container(
                          padding: const EdgeInsets.all(8.5),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              width: 1.3,
                              color: _secondaryText.withOpacity(0.28),
                            ),
                          ),
                          child: Icon(Icons.refresh_rounded,
                              size: 18, color: _primaryText),
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _confirmResetDhikrTotal(
                            navContext, currentDhikr.title, currentDhikrTotal),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7.5),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              width: 1.3,
                              color: _accentEmerald.withOpacity(0.45),
                            ),
                          ),
                          child: Text(
                            'Today: $currentDhikrToday  •  Total: $currentDhikrTotal',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _accentEmerald,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmResetDhikrTotal(
      BuildContext ctx, String dhikrTitle, int currentTotal) {
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(width: 1.5, color: _secondaryText.withOpacity(0.25)),
        ),
        title: Text('Reset "$dhikrTitle" Total?',
            style: TextStyle(color: _primaryText, fontWeight: FontWeight.w800)),
        content: Text(
          'This will reset the permanent total for "$dhikrTitle" ($currentTotal) back to 0. Other Dhikr totals will remain unchanged.',
          style: TextStyle(color: _secondaryText, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text('Cancel',
                style: TextStyle(
                    color: _secondaryText, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dCtx);
              _resetCurrentDhikrLifetime();
            },
            child: const Text('Reset',
                style: TextStyle(
                    color: Color(0xFFFB7185), fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // 3-LINE MENU PAGE
  // ==========================================================================

  Widget _buildMenuPage() {
    return StatefulBuilder(
      builder: (ctx, setModalState) {
        final region = kGlobalRegions[_regionIndex];
        final todaySolar = SolarEngine.calculate(
            SolarEngine.nowInRegion(region), region, _manualTimeOffset);
        final activeLang = kSupportedLanguages.firstWhere(
          (l) => l.code == _selectedLangCode,
          orElse: () => kSupportedLanguages[1],
        );

        final int activeAlertCount = [
          _alertTahajjud,
          _alertSehriStart,
          _alertSehriWarning,
          _alertSehriStop,
          _alertFajrAzan,
          _alertIftarTakbir,
          _alertForbiddenTimes,
          _alertTargetChime,
          _alertSunnahFasting,
        ].where((b) => b).length;

        final int activeHomeDhikrCount = _activeHomeDhikrs.length;
        final int offlineRuqyahCount =
            RuqyahService.instance.downloadedIds.length +
                RuqyahService.instance.customTracks.length;

        void updateSetting(VoidCallback fn) {
          setState(fn);
          setModalState(() {});
          _saveAll();
          _refreshLiveStatus(syncWidgetAlso: true);
        }

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: _bgColor,
            elevation: 0,
            title: Text('Menu',
                style: TextStyle(
                    color: _primaryText,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
            iconTheme: IconThemeData(color: _primaryText),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionHeader('Ruqyah Shari\'ah & Audio'),
              _settingsCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(Icons.headphones_rounded,
                      color: _accentEmerald, size: 28),
                  title: Text('Ruqyah Shari\'ah',
                      style: TextStyle(
                          color: _primaryText,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      'Ruqyah Audio, Ayat & Surah ($offlineRuqyahCount offline)',
                      style: TextStyle(
                          color: _accentEmerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: _primaryText, size: 26),
                  onTap: () async {
                    await Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => RuqyahMainScreen(
                          bgColor: _bgColor,
                          cardColor: _cardColor,
                          primaryText: _primaryText,
                          secondaryText: _secondaryText,
                          accentEmerald: _accentEmerald,
                        ),
                      ),
                    );
                    setModalState(() {});
                  },
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Daily Duas & Language'),
              _settingsCard(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      leading: Icon(Icons.menu_book_rounded,
                          color: _accentEmerald, size: 28),
                      title: Text('Daily Duas (${_allCombinedDuas.length})',
                          style: TextStyle(
                              color: _primaryText,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800)),
                      subtitle: Text(
                          'Read authentic Duas in ${activeLang.nativeName}',
                          style: TextStyle(
                              color: _secondaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      trailing: Icon(Icons.chevron_right_rounded,
                          color: _primaryText, size: 26),
                      onTap: () async {
                        await Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) => _buildDailyDuasPage(),
                          ),
                        );
                        setModalState(() {});
                      },
                    ),
                    Divider(
                        height: 1,
                        thickness: 1.5,
                        color: _secondaryText.withOpacity(0.15)),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      leading: Icon(Icons.translate_rounded,
                          color: _accentEmerald, size: 26),
                      title: Text('Dua Language',
                          style: TextStyle(
                              color: _primaryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      subtitle: Text(activeLang.nativeName,
                          style: TextStyle(
                              color: _accentEmerald,
                              fontSize: 14,
                              fontWeight: FontWeight.w800)),
                      trailing: Icon(Icons.expand_more_rounded,
                          color: _primaryText, size: 26),
                      onTap: () => _openLanguagePicker(ctx, () {
                        setModalState(() {});
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Audio Alerts & Notifications'),
              _settingsCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(Icons.notifications_active_rounded,
                      color: _accentEmerald, size: 28),
                  title: Text('Audio Alerts & Notifications',
                      style: TextStyle(
                          color: _primaryText,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      '$activeAlertCount of 9 Islamic alerts active',
                      style: TextStyle(
                          color: _accentEmerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: _primaryText, size: 26),
                  onTap: () async {
                    await Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => _buildAudioAlertsPage(),
                      ),
                    );
                    setModalState(() {});
                  },
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Dhikr Collection'),
              _settingsCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(Icons.format_list_bulleted_rounded,
                      color: _accentEmerald, size: 26),
                  title: Text(
                      'Manage Dhikr List ($activeHomeDhikrCount/${_dhikrList.length} active)',
                      style: TextStyle(
                          color: _primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      'Tick Dhikr items to show on Home, or add custom ones',
                      style: TextStyle(
                          color: _secondaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: _primaryText, size: 26),
                  onTap: () async {
                    await Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => _buildDhikrManagerPage(),
                      ),
                    );
                    setModalState(() {});
                  },
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Location, Timezone & Solar Sync'),
              _settingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => _openRegionPicker(ctx, () {
                          setModalState(() {});
                          _rescheduleNotifications();
                        }),
                        child: Row(
                          children: [
                            Icon(Icons.public_rounded,
                                color: _accentEmerald, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(region.name,
                                      style: TextStyle(
                                          color: _primaryText,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5)),
                                  Text(
                                      '${region.timezone} (${region.utcLabel})',
                                      style: TextStyle(
                                          color: _secondaryText,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5)),
                                ],
                              ),
                            ),
                            Icon(Icons.search_rounded,
                                color: _accentEmerald, size: 24),
                          ],
                        ),
                      ),
                      const Divider(height: 24, thickness: 1.5),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _accentEmerald.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              width: 1.5,
                              color: _accentEmerald.withOpacity(0.35)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Sehri Ends: ${SolarEngine.formatMinutes12h(todaySolar.sehriEndMin)}  •  Fajr: ${SolarEngine.formatMinutes12h(todaySolar.fajrStartMin)}',
                              style: TextStyle(
                                  color: _primaryText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sunrise: ${SolarEngine.formatMinutes12h(todaySolar.sunriseMin)}  •  Sunset: ${SolarEngine.formatMinutes12h(todaySolar.sunsetMin)}',
                              style: TextStyle(
                                  color: _accentEmerald,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('Local Mosque Offset',
                                style: TextStyle(
                                    color: _primaryText,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700)),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _manualTimeOffset > -30
                                    ? () {
                                        updateSetting(
                                            () => _manualTimeOffset--);
                                        _rescheduleNotifications();
                                      }
                                    : null,
                                icon: const Icon(
                                    Icons.remove_circle_outline_rounded),
                              ),
                              Text(
                                '${_manualTimeOffset >= 0 ? '+' : ''}$_manualTimeOffset min',
                                style: TextStyle(
                                    color: _accentEmerald,
                                    fontWeight: FontWeight.w800),
                              ),
                              IconButton(
                                onPressed: _manualTimeOffset < 30
                                    ? () {
                                        updateSetting(
                                            () => _manualTimeOffset++);
                                        _rescheduleNotifications();
                                      }
                                    : null,
                                icon:
                                    const Icon(Icons.add_circle_outline_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('Hijri Moon Sighting',
                                style: TextStyle(
                                    color: _primaryText,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700)),
                          ),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _hijriDayOffset > -2
                                    ? () {
                                        updateSetting(
                                            () => _hijriDayOffset--);
                                        _rescheduleNotifications();
                                      }
                                    : null,
                                icon: const Icon(
                                    Icons.remove_circle_outline_rounded),
                              ),
                              Text(
                                '${_hijriDayOffset >= 0 ? '+' : ''}$_hijriDayOffset d',
                                style: TextStyle(
                                    color: _accentEmerald,
                                    fontWeight: FontWeight.w800),
                              ),
                              IconButton(
                                onPressed: _hijriDayOffset < 2
                                    ? () {
                                        updateSetting(
                                            () => _hijriDayOffset++);
                                        _rescheduleNotifications();
                                      }
                                    : null,
                                icon:
                                    const Icon(Icons.add_circle_outline_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Appearance & Font Scaling'),
              _settingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('App Theme',
                          style: TextStyle(
                              color: _primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _themeChip('Dark', AppThemeMode.dark, updateSetting),
                          const SizedBox(width: 8),
                          _themeChip(
                              'Light', AppThemeMode.light, updateSetting),
                          const SizedBox(width: 8),
                          _themeChip(
                              'AMOLED', AppThemeMode.amoled, updateSetting),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Arabic & Text Size',
                              style: TextStyle(
                                  color: _primaryText,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800)),
                          Text('${(_fontScale * 100).round()}%',
                              style: TextStyle(
                                  color: _accentEmerald,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                      Slider(
                        value: _fontScale,
                        min: 0.8,
                        max: 1.4,
                        divisions: 6,
                        activeColor: _accentEmerald,
                        onChanged: (v) => updateSetting(() => _fontScale = v),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('Last 7 Days Progress (All Dhikrs)'),
              _settingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _build7DayChart(),
                ),
              ),

              const SizedBox(height: 18),

              _sectionHeader('About Tasbih'),
              _settingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _accentEmerald.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              width: 1.5,
                              color: _accentEmerald.withOpacity(0.35)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _primaryText,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '"Verily, in the remembrance of Allah do hearts find rest." (Surah Ar-Ra\'d 13:28)',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                                color: _secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Developed by AHM',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Please remember the developer in your sincere Duas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _secondaryText),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF2D88FF),
                              Color(0xFF1877F2),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0D47A1).withOpacity(0.55),
                              offset: const Offset(0, 4),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              final uri = Uri.parse(
                                  'https://www.facebook.com/Officialahm');
                              await launchUrl(uri,
                                  mode: LaunchMode.externalApplication);
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.facebook_rounded,
                                      size: 20, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Connect on Facebook',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 28, thickness: 1.5),
                      Text(
                        'Share App via QR Code',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _primaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            width: 2,
                            color: _accentEmerald.withOpacity(0.6),
                          ),
                        ),
                        child: Image.asset(
                          'assets/qr_code.png',
                          width: 170,
                          height: 170,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan to open GitHub Releases & download APK',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _secondaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(const ClipboardData(
                              text:
                                  'https://github.com/NillBroun/Tasbih/releases'));
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content:
                                  const Text('Release link copied to clipboard'),
                              backgroundColor: _accentEmerald,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: Icon(Icons.copy_rounded,
                            size: 17, color: _accentEmerald),
                        label: Text(
                          'Copy Release Link',
                          style: TextStyle(
                            color: _accentEmerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // CLEAN AUDIO ALERTS & NOTIFICATIONS SCREEN
  // ==========================================================================

  Widget _buildAudioAlertsPage() {
    return StatefulBuilder(
      builder: (ctx, setAlertState) {
        final region = kGlobalRegions[_regionIndex];
        final solar = SolarEngine.calculate(
            SolarEngine.nowInRegion(region), region, _manualTimeOffset);

        void toggleAlert(VoidCallback fn, {bool reschedule = true}) {
          setState(fn);
          setAlertState(() {});
          _saveAll();
          _refreshLiveStatus(syncWidgetAlso: true);
          if (reschedule) {
            _rescheduleNotifications();
          }
        }

        Widget buildCleanAlertCard({
          required String title,
          required String description,
          required bool isEnabled,
          required ValueChanged<bool> onChanged,
          Color? accentOverride,
          Widget? extraBottomWidget,
        }) {
          final badgeColor = accentOverride ?? _accentEmerald;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                width: 1.5,
                color: isEnabled
                    ? badgeColor.withOpacity(0.45)
                    : _secondaryText.withOpacity(0.22),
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
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: _primaryText,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            description,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              color: _secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      activeColor: badgeColor,
                      value: isEnabled,
                      onChanged: onChanged,
                    ),
                  ],
                ),
                if (extraBottomWidget != null) ...[
                  const SizedBox(height: 10),
                  extraBottomWidget,
                ],
              ],
            ),
          );
        }

        final tahajjudTimeStr = SolarEngine.formatMinutes12h(
            solar.fajrStartMin - _tahajjudMinutesBeforeFajr);

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: _bgColor,
            elevation: 0,
            title: Text('Audio Alerts & Notifications',
                style: TextStyle(
                    color: _primaryText,
                    fontSize: 19,
                    fontWeight: FontWeight.w900)),
            iconTheme: IconThemeData(color: _primaryText),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      width: 1.5, color: _accentEmerald.withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Schedule (${region.name})',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _accentEmerald,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sehri Stop: ${SolarEngine.formatMinutes12h(solar.sehriEndMin)}  •  Fajr Azan: ${SolarEngine.formatMinutes12h(solar.fajrStartMin)}\nIftar / Maghrib: ${SolarEngine.formatMinutes12h(solar.sunsetMin)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                        color: _primaryText,
                      ),
                    ),
                    const Divider(height: 22, thickness: 1.5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.volume_up_rounded,
                                size: 20, color: _accentEmerald),
                            const SizedBox(width: 8),
                            Text(
                              'Alert Sound Volume',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: _primaryText,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${(_alertVolume * 100).round()}%',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: _accentEmerald,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _alertVolume,
                      min: 0.10,
                      max: 1.0,
                      divisions: 9,
                      activeColor: _accentEmerald,
                      onChanged: (v) {
                        setState(() => _alertVolume = v);
                        setAlertState(() {});
                      },
                      onChangeEnd: (v) {
                        HapticFeedback.selectionClick();
                        _saveAll();
                        NotificationService.instance.setAlertVolume(v);
                        NotificationService.instance
                            .playRawTone('target_chime', volume: v);
                      },
                    ),
                    Text(
                      'Pressing Volume or Power buttons stops any active alert immediately.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              buildCleanAlertCard(
                title: 'Tahajjud Prayer Reminder',
                description:
                    '$_tahajjudMinutesBeforeFajr mins before Fajr ($tahajjudTimeStr) for late-night prayer.',
                isEnabled: _alertTahajjud,
                onChanged: (v) => toggleAlert(() => _alertTahajjud = v),
                extraBottomWidget: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        width: 1.2, color: _secondaryText.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Wake before Fajr:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _primaryText,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            onPressed: _tahajjudMinutesBeforeFajr > 30
                                ? () {
                                    toggleAlert(() =>
                                        _tahajjudMinutesBeforeFajr -= 5);
                                  }
                                : null,
                            icon: Icon(Icons.remove_circle_outline_rounded,
                                size: 22, color: _accentEmerald),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$_tahajjudMinutesBeforeFajr min',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _accentEmerald,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            onPressed: _tahajjudMinutesBeforeFajr < 120
                                ? () {
                                    toggleAlert(() =>
                                        _tahajjudMinutesBeforeFajr += 5);
                                  }
                                : null,
                            icon: Icon(Icons.add_circle_outline_rounded,
                                size: 22, color: _accentEmerald),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              buildCleanAlertCard(
                title: 'Sunnah Fasting Reminders',
                description:
                    'Auto-alerts for Ayyam al-Beed (13th, 14th, 15th Hijri), Ashura (9th & 10th Muharram), Arafah (9th Dhul Hijjah) & 6 days of Shawwal — includes evening preparation notice & automatic Sehri alarm.',
                isEnabled: _alertSunnahFasting,
                onChanged: (v) =>
                    toggleAlert(() => _alertSunnahFasting = v),
              ),

              buildCleanAlertCard(
                title: 'Sehri Start Reminder',
                description:
                    '60 mins before Sehri stops (${SolarEngine.formatMinutes12h(solar.sehriEndMin - 60)}) to wake up for Suhoor.',
                isEnabled: _alertSehriStart,
                onChanged: (v) => toggleAlert(() => _alertSehriStart = v),
              ),

              buildCleanAlertCard(
                title: 'Sehri Ending Warning',
                description:
                    '20 mins before Sehri stops (${SolarEngine.formatMinutes12h(solar.sehriEndMin - 20)}) to finish eating on time.',
                isEnabled: _alertSehriWarning,
                onChanged: (v) => toggleAlert(() => _alertSehriWarning = v),
              ),

              buildCleanAlertCard(
                title: 'Sehri Stop Alert (3m Pause)',
                description:
                    'Exact Sehri cutoff (${SolarEngine.formatMinutes12h(solar.sehriEndMin)}) — 3-minute safety pause before Fajr.',
                isEnabled: _alertSehriStop,
                accentOverride: const Color(0xFFFB7185),
                onChanged: (v) => toggleAlert(() => _alertSehriStop = v),
              ),

              buildCleanAlertCard(
                title: 'Fajr Start / Azan Alert',
                description:
                    '3 mins after Sehri stops (${SolarEngine.formatMinutes12h(solar.fajrStartMin)}) when Fajr prayer window opens.',
                isEnabled: _alertFajrAzan,
                onChanged: (v) => toggleAlert(() => _alertFajrAzan = v),
              ),

              buildCleanAlertCard(
                title: 'Iftar / Sunset Takbir Alert',
                description:
                    'Exact Sunset & Maghrib start (${SolarEngine.formatMinutes12h(solar.sunsetMin)}) for breaking fast.',
                isEnabled: _alertIftarTakbir,
                onChanged: (v) => toggleAlert(() => _alertIftarTakbir = v),
              ),

              buildCleanAlertCard(
                title: 'Forbidden Salah Times (3 Windows)',
                description:
                    'Alerts at Sunrise (${SolarEngine.formatMinutes12h(solar.sunriseMin)}), Zawwal (${SolarEngine.formatMinutes12h(solar.zawwalStartMin)}) & Sunset (${SolarEngine.formatMinutes12h(solar.sunsetMin - 15)}).',
                isEnabled: _alertForbiddenTimes,
                accentOverride: const Color(0xFFFB7185),
                onChanged: (v) =>
                    toggleAlert(() => _alertForbiddenTimes = v),
              ),

              buildCleanAlertCard(
                title: 'Tasbih Target Reached Chime',
                description:
                    'Plays a gentle chime whenever a Dhikr target (33 / 100) completes.',
                isEnabled: _alertTargetChime,
                accentOverride: const Color(0xFFFBBF24),
                onChanged: (v) => toggleAlert(
                  () => _alertTargetChime = v,
                  reschedule: false,
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  // ==========================================================================
  // 12-LANGUAGE PICKER & DAILY DUAS READER (ARABIC + TRANSLITERATION + MEANING)
  // ==========================================================================

  void _openLanguagePicker(BuildContext ctx, VoidCallback onChanged) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SizedBox(
        height: MediaQuery.of(sheetCtx).size.height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: _secondaryText.withOpacity(0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Dua Language (12 Languages)',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: _primaryText,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: kSupportedLanguages.length,
                separatorBuilder: (_, __) => Divider(
                    height: 1,
                    thickness: 1.5,
                    color: _secondaryText.withOpacity(0.12)),
                itemBuilder: (_, idx) {
                  final lang = kSupportedLanguages[idx];
                  final isSelected = lang.code == _selectedLangCode;
                  return ListTile(
                    title: Text(
                      lang.nativeName,
                      textDirection:
                          lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? _accentEmerald : _primaryText,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded,
                            color: _accentEmerald, size: 24)
                        : null,
                    onTap: () async {
                      Navigator.pop(sheetCtx);
                      setState(() {
                        _selectedLangCode = lang.code;
                      });
                      await _saveAll();
                      await _loadDuasForLanguage(lang.code);
                      onChanged();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyDuasPage() {
    String selectedCategory = 'All';
    String searchQuery = '';
    bool showFavoritesOnly = false;

    return StatefulBuilder(
      builder: (ctx, setDuaState) {
        final activeLang = kSupportedLanguages.firstWhere(
          (l) => l.code == _selectedLangCode,
          orElse: () => kSupportedLanguages[1],
        );

        final combinedDuas = _allCombinedDuas;
        final List<String> categories = [
          'All',
          if (_customDuas.isNotEmpty) 'My Duas',
          ...{for (final d in _loadedDuas) d.category}
        ];
        if (!categories.contains(selectedCategory)) {
          selectedCategory = 'All';
        }

        final filteredDuas = combinedDuas.where((d) {
          if (showFavoritesOnly && !_favoriteDuaUids.contains(d.uid)) {
            return false;
          }
          final matchesCat =
              selectedCategory == 'All' || d.category == selectedCategory;
          final q = searchQuery.toLowerCase();
          final matchesSearch = q.isEmpty ||
              d.title.toLowerCase().contains(q) ||
              d.transliteration.toLowerCase().contains(q) ||
              d.translation.toLowerCase().contains(q) ||
              d.arabic.contains(searchQuery);
          return matchesCat && matchesSearch;
        }).toList();

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: _bgColor,
            elevation: 0,
            title: Text('Daily Duas',
                style: TextStyle(
                    color: _primaryText,
                    fontSize: 20,
                    fontWeight: FontWeight.w900)),
            iconTheme: IconThemeData(color: _primaryText),
            actions: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setDuaState(() {
                    showFavoritesOnly = !showFavoritesOnly;
                  });
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: showFavoritesOnly
                        ? const Color(0xFFFB7185)
                        : _cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 1.5,
                      color: showFavoritesOnly
                          ? const Color(0xFFFB7185)
                          : _secondaryText.withOpacity(0.3),
                    ),
                  ),
                  child: Icon(
                    showFavoritesOnly
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 19,
                    color: showFavoritesOnly
                        ? Colors.white
                        : const Color(0xFFFB7185),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () =>
                      _openDuaEditor(ctx, null, () => setDuaState(() {})),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _accentEmerald,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 22,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _duasLoading
              ? Center(
                  child: CircularProgressIndicator(color: _accentEmerald),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                      child: TextField(
                        style: TextStyle(
                            color: _primaryText, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText:
                              'Search ${combinedDuas.length} Duas...',
                          hintStyle: TextStyle(
                              color: _secondaryText,
                              fontWeight: FontWeight.w600),
                          prefixIcon:
                              Icon(Icons.search_rounded, color: _accentEmerald),
                          filled: true,
                          fillColor: _cardColor,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                                width: 1.5,
                                color: _secondaryText.withOpacity(0.22)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                BorderSide(width: 1.5, color: _accentEmerald),
                          ),
                        ),
                        onChanged: (v) => setDuaState(() => searchQuery = v),
                      ),
                    ),
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final cat = categories[idx];
                          final isSel = cat == selectedCategory;
                          return ChoiceChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: isSel ? Colors.black : _primaryText,
                              ),
                            ),
                            selected: isSel,
                            selectedColor: _accentEmerald,
                            backgroundColor: _cardColor,
                            side: BorderSide(
                              width: 1.5,
                              color: isSel
                                  ? _accentEmerald
                                  : _secondaryText.withOpacity(0.25),
                            ),
                            onSelected: (_) =>
                                setDuaState(() => selectedCategory = cat),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filteredDuas.isEmpty
                          ? Center(
                              child: Text(
                                showFavoritesOnly
                                    ? 'No favorite Duas yet. Tap ♥ on any Dua to save it here.'
                                    : 'No matching Duas found.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _secondaryText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: filteredDuas.length,
                              itemBuilder: (_, idx) {
                                final dua = filteredDuas[idx];
                                final isFav =
                                    _favoriteDuaUids.contains(dua.uid);
                                final bool rtlCard =
                                    !dua.isCustom && activeLang.isRtl;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: _cardColor,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      width: 1.5,
                                      color: isFav
                                          ? const Color(0xFFFB7185)
                                              .withOpacity(0.45)
                                          : _secondaryText.withOpacity(0.22),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: rtlCard
                                        ? CrossAxisAlignment.end
                                        : CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _accentEmerald
                                                  .withOpacity(0.14),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              dua.isCustom
                                                  ? '★ ${dua.category}'
                                                  : '#${dua.displayNumber} • ${dua.category}',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: _accentEmerald,
                                              ),
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (dua.isCustom) ...[
                                                IconButton(
                                                  tooltip: 'Edit Dua',
                                                  icon: Icon(
                                                      Icons.edit_rounded,
                                                      size: 19,
                                                      color: _secondaryText),
                                                  onPressed: () =>
                                                      _openDuaEditor(
                                                          ctx,
                                                          dua,
                                                          () => setDuaState(
                                                              () {})),
                                                ),
                                                IconButton(
                                                  tooltip: 'Delete Dua',
                                                  icon: const Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      size: 19,
                                                      color:
                                                          Color(0xFFFB7185)),
                                                  onPressed: () {
                                                    setState(() {
                                                      _customDuas.removeWhere(
                                                          (c) =>
                                                              c.uid == dua.uid);
                                                      _favoriteDuaUids
                                                          .remove(dua.uid);
                                                    });
                                                    _saveAll();
                                                    setDuaState(() {});
                                                  },
                                                ),
                                              ],
                                              IconButton(
                                                tooltip: 'Favorite',
                                                icon: Icon(
                                                  isFav
                                                      ? Icons.favorite_rounded
                                                      : Icons
                                                          .favorite_border_rounded,
                                                  size: 20,
                                                  color: isFav
                                                      ? const Color(0xFFFB7185)
                                                      : _secondaryText,
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    if (isFav) {
                                                      _favoriteDuaUids
                                                          .remove(dua.uid);
                                                    } else {
                                                      _favoriteDuaUids
                                                          .add(dua.uid);
                                                    }
                                                  });
                                                  _saveAll();
                                                  setDuaState(() {});
                                                },
                                              ),
                                              IconButton(
                                                tooltip: 'Copy Dua',
                                                icon: Icon(Icons.copy_rounded,
                                                    size: 19,
                                                    color: _secondaryText),
                                                onPressed: () {
                                                  final buffer = StringBuffer();
                                                  buffer.writeln(dua.title);
                                                  if (dua.arabic.isNotEmpty) {
                                                    buffer.writeln(dua.arabic);
                                                  }
                                                  if (dua.transliteration
                                                      .isNotEmpty) {
                                                    buffer.writeln(
                                                        dua.transliteration);
                                                  }
                                                  if (dua.translation
                                                      .isNotEmpty) {
                                                    buffer.writeln(
                                                        '${dua.translation} (${dua.reference})');
                                                  }
                                                  Clipboard.setData(
                                                      ClipboardData(
                                                          text: buffer
                                                              .toString()
                                                              .trim()));
                                                  ScaffoldMessenger.of(ctx)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: const Text(
                                                          'Dua copied to clipboard'),
                                                      backgroundColor:
                                                          _accentEmerald,
                                                      duration: const Duration(
                                                          seconds: 1),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          dua.title,
                                          textDirection: rtlCard
                                              ? TextDirection.rtl
                                              : TextDirection.ltr,
                                          style: TextStyle(
                                            fontSize: 16 * _fontScale,
                                            fontWeight: FontWeight.w800,
                                            color: _primaryText,
                                          ),
                                        ),
                                      ),
                                      if (dua.arabic.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _bgColor,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                                width: 1.5,
                                                color: _secondaryText
                                                    .withOpacity(0.15)),
                                          ),
                                          child: Text(
                                            dua.arabic,
                                            textAlign: TextAlign.right,
                                            textDirection: TextDirection.rtl,
                                            style: TextStyle(
                                              fontSize: 22 * _fontScale,
                                              fontWeight: FontWeight.w800,
                                              height: 1.65,
                                              color: _primaryText,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (dua.transliteration.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: _accentEmerald
                                                .withOpacity(0.08),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              width: 1.2,
                                              color: _accentEmerald
                                                  .withOpacity(0.28),
                                            ),
                                          ),
                                          child: Text(
                                            dua.transliteration,
                                            textDirection: rtlCard
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: 14 * _fontScale,
                                              fontWeight: FontWeight.w700,
                                              fontStyle: FontStyle.italic,
                                              height: 1.48,
                                              color: _accentEmerald,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (dua.translation.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        SizedBox(
                                          width: double.infinity,
                                          child: Text(
                                            dua.translation,
                                            textDirection: rtlCard
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: 14.5 * _fontScale,
                                              fontWeight: FontWeight.w600,
                                              height: 1.5,
                                              color: _primaryText
                                                  .withOpacity(0.9),
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (dua.reference.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          child: Text(
                                            dua.reference,
                                            textDirection: rtlCard
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: _accentEmerald,
                                            ),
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
      },
    );
  }

  void _openDuaEditor(
      BuildContext ctx, DuaItem? existing, VoidCallback onSaved) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final arabicCtrl = TextEditingController(text: existing?.arabic ?? '');
    final translitCtrl =
        TextEditingController(text: existing?.transliteration ?? '');
    final transCtrl = TextEditingController(text: existing?.translation ?? '');
    final refCtrl = TextEditingController(text: existing?.reference ?? '');

    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(width: 1.5, color: _secondaryText.withOpacity(0.25)),
        ),
        title: Text(existing == null ? 'Add Custom Dua' : 'Edit Custom Dua',
            style: TextStyle(color: _primaryText, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(
                    labelText: 'Dua Title (e.g., Dua for Parents)'),
              ),
              TextField(
                controller: arabicCtrl,
                textDirection: TextDirection.rtl,
                maxLines: 3,
                style: TextStyle(color: _primaryText, fontSize: 20),
                decoration:
                    const InputDecoration(labelText: 'Arabic Text (Optional)'),
              ),
              TextField(
                controller: translitCtrl,
                maxLines: 3,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(
                    labelText: 'Pronunciation / Transliteration (Optional)'),
              ),
              TextField(
                controller: transCtrl,
                maxLines: 3,
                style: TextStyle(color: _primaryText),
                decoration:
                    const InputDecoration(labelText: 'Meaning / Translation'),
              ),
              TextField(
                controller: refCtrl,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(
                    labelText: 'Reference / Note (Optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text('Cancel', style: TextStyle(color: _secondaryText)),
          ),
          TextButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final arabic = arabicCtrl.text.trim();
              final translit = translitCtrl.text.trim();
              final trans = transCtrl.text.trim();
              if (title.isEmpty && arabic.isEmpty) return;

              setState(() {
                if (existing == null) {
                  final newUid =
                      'custom_${DateTime.now().millisecondsSinceEpoch}';
                  _customDuas.insert(
                    0,
                    DuaItem(
                      uid: newUid,
                      displayNumber: 115 + _customDuas.length + 1,
                      category: 'My Duas',
                      title: title.isEmpty ? 'My Personal Dua' : title,
                      arabic: arabic,
                      transliteration: translit,
                      translation: trans,
                      reference: refCtrl.text.trim().isEmpty
                          ? 'Personal Dua'
                          : refCtrl.text.trim(),
                      isCustom: true,
                    ),
                  );
                } else {
                  final idx =
                      _customDuas.indexWhere((c) => c.uid == existing.uid);
                  if (idx != -1) {
                    _customDuas[idx] = DuaItem(
                      uid: existing.uid,
                      displayNumber: existing.displayNumber,
                      category: 'My Duas',
                      title: title.isEmpty ? 'My Personal Dua' : title,
                      arabic: arabic,
                      transliteration: translit,
                      translation: trans,
                      reference: refCtrl.text.trim().isEmpty
                          ? 'Personal Dua'
                          : refCtrl.text.trim(),
                      isCustom: true,
                    );
                  }
                }
              });
              _saveAll();
              Navigator.pop(dCtx);
              onSaved();
            },
            child: Text('Save',
                style: TextStyle(
                    color: _accentEmerald, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.0,
          color: _secondaryText,
        ),
      ),
    );
  }

  Widget _settingsCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          width: 1.5,
          color: _secondaryText.withOpacity(0.22),
        ),
      ),
      child: child,
    );
  }

  Widget _themeChip(String label, AppThemeMode mode,
      void Function(VoidCallback) updateSetting) {
    final selected = _themeMode == mode;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => updateSetting(() => _themeMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _accentEmerald : _bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              width: 1.5,
              color:
                  selected ? _accentEmerald : _secondaryText.withOpacity(0.28),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.black : _primaryText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _build7DayChart() {
    final now = DateTime.now();
    final List<DateTime> days =
        List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    int maxVal = 10;
    for (final d in days) {
      final count = _weeklyHistory[DateFormat('yyyy-MM-dd').format(d)] ?? 0;
      if (count > maxVal) maxVal = count;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: days.map((d) {
        final key = DateFormat('yyyy-MM-dd').format(d);
        final count = _weeklyHistory[key] ?? 0;
        final double barHeight = (count / maxVal * 70).clamp(6.0, 70.0);
        final bool isToday = key == _todayKey();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: isToday ? _accentEmerald : _secondaryText,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 24,
              height: barHeight,
              decoration: BoxDecoration(
                color:
                    isToday ? _accentEmerald : _accentEmerald.withOpacity(0.35),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              DateFormat('E').format(d),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: isToday ? _primaryText : _secondaryText,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // ==========================================================================
  // SEARCHABLE COUNTRY / CITY / TIMEZONE PICKER
  // ==========================================================================

  void _openRegionPicker(BuildContext ctx, VoidCallback onSelected) {
    String query = '';
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final filtered = kGlobalRegions
              .asMap()
              .entries
              .where((entry) =>
                  entry.value.name
                      .toLowerCase()
                      .contains(query.toLowerCase()) ||
                  entry.value.timezone
                      .toLowerCase()
                      .contains(query.toLowerCase()))
              .toList();

          return SizedBox(
            height: MediaQuery.of(sheetCtx).size.height * 0.78,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _secondaryText.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    autofocus: true,
                    style: TextStyle(
                        color: _primaryText, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText:
                          'Search Makkah, Madinah, Dhaka, Kolkata, London...',
                      hintStyle: TextStyle(color: _secondaryText, fontSize: 13.5),
                      prefixIcon:
                          Icon(Icons.search_rounded, color: _accentEmerald),
                      filled: true,
                      fillColor: _bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) => setSheetState(() => query = val),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => Divider(
                        height: 1,
                        thickness: 1.5,
                        color: _secondaryText.withOpacity(0.1)),
                    itemBuilder: (_, idx) {
                      final entry = filtered[idx];
                      final isSelected = entry.key == _regionIndex;
                      return ListTile(
                        title: Text(
                          entry.value.name,
                          style: TextStyle(
                            color: isSelected ? _accentEmerald : _primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${entry.value.timezone} • ${entry.value.utcLabel}',
                          style: TextStyle(
                              color: _secondaryText,
                              fontWeight: FontWeight.w600,
                              fontSize: 12),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle_rounded,
                                color: _accentEmerald)
                            : null,
                        onTap: () {
                          setState(() {
                            _regionIndex = entry.key;
                          });
                          _saveAll();
                          _refreshLiveStatus(syncWidgetAlso: true);
                          Navigator.pop(sheetCtx);
                          onSelected();
                        },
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

  // ==========================================================================
  // DHIKR COLLECTION MANAGER
  // ==========================================================================

  Widget _buildDhikrManagerPage() {
    return StatefulBuilder(
      builder: (ctx, setMgrState) {
        final visibleHomeList = _activeHomeDhikrs;
        final activeId = visibleHomeList[
                _selectedDhikrIndex.clamp(0, visibleHomeList.length - 1)]
            .id;

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: _bgColor,
            elevation: 0,
            title: Text('Dhikr Collection',
                style: TextStyle(
                    color: _primaryText, fontWeight: FontWeight.w900)),
            iconTheme: IconThemeData(color: _primaryText),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: _accentEmerald,
            foregroundColor: Colors.black,
            onPressed: () =>
                _openDhikrEditor(ctx, null, () => setMgrState(() {})),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Dhikr',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: _dhikrList.length,
            itemBuilder: (_, idx) {
              final item = _dhikrList[idx];
              final isSelected = item.id == activeId;
              final itemToday = _dhikrTodayCounts[item.id] ?? 0;
              final itemTotal = _dhikrLifetimeCounts[item.id] ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    width: 1.5,
                    color: isSelected
                        ? _accentEmerald
                        : _secondaryText.withOpacity(0.22),
                  ),
                ),
                child: ListTile(
                  leading: Checkbox(
                    activeColor: _accentEmerald,
                    checkColor: Colors.black,
                    value: item.isEnabledOnHome,
                    onChanged: (checked) {
                      final newVal = checked ?? true;
                      if (!newVal) {
                        final enabledCount = _dhikrList
                            .where((d) => d.isEnabledOnHome)
                            .length;
                        if (enabledCount <= 1) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'At least 1 Dhikr must stay ticked for the Home screen.'),
                              backgroundColor: const Color(0xFFFB7185),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                          return;
                        }
                      }
                      setState(() {
                        _dhikrList[idx] =
                            item.copyWith(isEnabledOnHome: newVal);
                        final updatedVisible = _activeHomeDhikrs;
                        final foundIdx = updatedVisible
                            .indexWhere((d) => d.id == activeId);
                        _selectedDhikrIndex =
                            foundIdx >= 0 ? foundIdx : 0;
                      });
                      setMgrState(() {});
                      _saveAll();
                    },
                  ),
                  onTap: () {
                    setState(() {
                      if (!item.isEnabledOnHome) {
                        _dhikrList[idx] =
                            item.copyWith(isEnabledOnHome: true);
                      }
                      final updatedVisible = _activeHomeDhikrs;
                      final foundIdx = updatedVisible
                          .indexWhere((d) => d.id == item.id);
                      _selectedDhikrIndex = foundIdx >= 0 ? foundIdx : 0;
                    });
                    _saveAll();
                    Navigator.pop(ctx);
                  },
                  title: Text(
                    '${item.title} (Target: ${item.target})',
                    style: TextStyle(
                      color: isSelected ? _accentEmerald : _primaryText,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        item.arabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            color: _primaryText,
                            fontSize: 18,
                            fontWeight: FontWeight.w700),
                      ),
                      Text(
                        item.meaning,
                        style: TextStyle(
                            color: _secondaryText,
                            fontWeight: FontWeight.w600,
                            fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Today: $itemToday  •  Total: $itemTotal',
                        style: TextStyle(
                            color: _accentEmerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 12),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit_rounded,
                            color: _secondaryText, size: 20),
                        onPressed: () => _openDhikrEditor(
                            ctx, idx, () => setMgrState(() {})),
                      ),
                      if (_dhikrList.length > 1)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFFB7185), size: 20),
                          onPressed: () {
                            showDialog(
                              context: ctx,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: _cardColor,
                                title: Text('Delete Dhikr?',
                                    style: TextStyle(
                                        color: _primaryText,
                                        fontWeight: FontWeight.w800)),
                                content: Text(
                                  'Are you sure you want to delete "${item.title}"?',
                                  style: TextStyle(color: _secondaryText),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx),
                                    child: Text('Cancel',
                                        style:
                                            TextStyle(color: _secondaryText)),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(dCtx);
                                      setState(() {
                                        _dhikrList.removeAt(idx);
                                        if (!_dhikrList.any(
                                                (d) => d.isEnabledOnHome) &&
                                            _dhikrList.isNotEmpty) {
                                          _dhikrList[0] = _dhikrList[0]
                                              .copyWith(isEnabledOnHome: true);
                                        }
                                        _selectedDhikrIndex = 0;
                                      });
                                      setMgrState(() {});
                                      _saveAll();
                                      _refreshLiveStatus(syncWidgetAlso: true);
                                    },
                                    child: const Text('Delete',
                                        style: TextStyle(
                                            color: Color(0xFFFB7185),
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _openDhikrEditor(
      BuildContext ctx, int? editIndex, VoidCallback onSaved) {
    final existing = editIndex != null ? _dhikrList[editIndex] : null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final arabicCtrl = TextEditingController(text: existing?.arabic ?? '');
    final meaningCtrl = TextEditingController(text: existing?.meaning ?? '');
    final targetCtrl =
        TextEditingController(text: (existing?.target ?? 33).toString());

    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        backgroundColor: _cardColor,
        title: Text(existing == null ? 'Add New Dhikr' : 'Edit Dhikr',
            style: TextStyle(color: _primaryText, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(
                    labelText: 'Title (e.g., SubhanAllah)'),
              ),
              TextField(
                controller: arabicCtrl,
                textDirection: TextDirection.rtl,
                style: TextStyle(color: _primaryText, fontSize: 20),
                decoration: const InputDecoration(labelText: 'Arabic Text'),
              ),
              TextField(
                controller: meaningCtrl,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(labelText: 'English Meaning'),
              ),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: _primaryText),
                decoration: const InputDecoration(
                    labelText: 'Target Count (e.g., 33, 100)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text('Cancel', style: TextStyle(color: _secondaryText)),
          ),
          TextButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final arabic = arabicCtrl.text.trim();
              if (title.isEmpty || arabic.isEmpty) return;

              final target = int.tryParse(targetCtrl.text.trim()) ?? 33;
              setState(() {
                if (existing == null) {
                  _dhikrList.add(DhikrItem(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: title,
                    arabic: arabic,
                    meaning: meaningCtrl.text.trim(),
                    target: target > 0 ? target : 33,
                    isEnabledOnHome: true,
                  ));
                } else {
                  _dhikrList[editIndex!] = DhikrItem(
                    id: existing.id,
                    title: title,
                    arabic: arabic,
                    meaning: meaningCtrl.text.trim(),
                    target: target > 0 ? target : 33,
                    isEnabledOnHome: existing.isEnabledOnHome,
                  );
                }
              });
              _saveAll();
              Navigator.pop(dCtx);
              onSaved();
            },
            child: Text('Save',
                style: TextStyle(
                    color: _accentEmerald, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
