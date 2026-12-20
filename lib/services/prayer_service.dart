
import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

class SalahPrayerTimes {
  final String dateKey;
  final String timeZone;
  final tz.TZDateTime now;
  final tz.TZDateTime fajr;
  final tz.TZDateTime sunrise;
  final tz.TZDateTime zuhr;
  final tz.TZDateTime asr;
  final tz.TZDateTime maghrib;
  final tz.TZDateTime isha;
  final tz.TZDateTime ishaEnd;

  const SalahPrayerTimes({
    required this.dateKey,
    required this.timeZone,
    required this.now,
    required this.fajr,
    required this.sunrise,
    required this.zuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.ishaEnd,
  });

  tz.TZDateTime timeFor(SalahPrayer prayer) {
    switch (prayer) {
      case SalahPrayer.fajr:
        return fajr;
      case SalahPrayer.zuhr:
        return zuhr;
      case SalahPrayer.asr:
        return asr;
      case SalahPrayer.maghrib:
        return maghrib;
      case SalahPrayer.isha:
        return isha;
    }
  }
}

enum SalahPrayer {
  fajr,
  zuhr,
  asr,
  maghrib,
  isha,
}

extension SalahPrayerInfo on SalahPrayer {
  String get firestoreName => name.toUpperCase();

  String get title {
    switch (this) {
      case SalahPrayer.fajr:
        return 'Fajr';
      case SalahPrayer.zuhr:
        return 'Zuhr';
      case SalahPrayer.asr:
        return 'Asr';
      case SalahPrayer.maghrib:
        return 'Maghrib';
      case SalahPrayer.isha:
        return 'Isha';
    }
  }

  int get points {
    switch (this) {
      case SalahPrayer.fajr:
        return 30;
      case SalahPrayer.zuhr:
        return 20;
      case SalahPrayer.asr:
        return 10;
      case SalahPrayer.maghrib:
        return 10;
      case SalahPrayer.isha:
        return 30;
    }
  }
}

class PrayerTimeService {
  static bool _timezoneInitialized = false;

  void _initializeTimezone() {
    if (!_timezoneInitialized) {
      tzdata.initializeTimeZones();
      _timezoneInitialized = true;
    }
  }

  String _string(
    Map<String, dynamic> settings,
    String key,
    String fallback,
  ) {
    final value = settings[key];
    return value is String && value.isNotEmpty ? value : fallback;
  }

  double _double(
    Map<String, dynamic> settings,
    String key,
    double fallback,
  ) {
    final value = settings[key];
    return value is num ? value.toDouble() : fallback;
  }

  int _int(
    Map<String, dynamic> settings,
    String key,
    int fallback,
  ) {
    final value = settings[key];
    return value is num ? value.toInt() : fallback;
  }

  bool _bool(
    Map<String, dynamic> settings,
    String key,
    bool fallback,
  ) {
    final value = settings[key];
    return value is bool ? value : fallback;
  }

  CalculationParameters _parameters(
    Map<String, dynamic> settings,
    double latitude,
  ) {
    final sect = _string(settings, 'sect', 'SUNNI').toUpperCase();
    final method =
        _string(settings, 'calculationMethod', 'KARACHI').toUpperCase();

    CalculationParameters params;

    if (sect == 'SHIA' || sect == 'JAFARI') {
      params = CalculationMethodParameters.jafari();
      params.madhab = Madhab.shafi;
      params.highLatitudeRule = HighLatitudeRule.middleOfTheNight;
    } else {
      switch (method) {
        case 'MUSLIM_WORLD_LEAGUE':
          params = CalculationMethodParameters.muslimWorldLeague();
          break;
        case 'ISNA':
          params = CalculationMethodParameters.northAmerica();
          break;
        case 'EGYPTIAN':
          params = CalculationMethodParameters.egyptian();
          break;
        case 'UMM_AL_QURA':
          params = CalculationMethodParameters.ummAlQura();
          break;
        case 'DUBAI':
          params = CalculationMethodParameters.dubai();
          break;
        case 'KUWAIT':
          params = CalculationMethodParameters.kuwait();
          break;
        case 'QATAR':
          params = CalculationMethodParameters.qatar();
          break;
        case 'SINGAPORE':
          params = CalculationMethodParameters.singapore();
          break;
        case 'MOON_SIGHTING_COMMITTEE':
          params = CalculationMethodParameters.moonsightingCommittee();
          break;
        case 'TURKEY':
          params = CalculationParameters(
            method: CalculationMethod.other,
            fajrAngle: 18.0,
            ishaAngle: 17.0,
          );
          break;
        case 'TEHRAN':
          params = CalculationParameters(
            method: CalculationMethod.other,
            fajrAngle: 17.7,
            ishaAngle: 14.0,
          );
          break;
        case 'KARACHI':
        default:
          params = CalculationMethodParameters.karachi();
      }

      params.madhab =
          _string(settings, 'asrMethod', 'HANAFI').toUpperCase() == 'HANAFI'
              ? Madhab.hanafi
              : Madhab.shafi;

      final highLatitude =
          _string(settings, 'highLatitudeRule', 'MIDDLE_OF_THE_NIGHT');

      switch (highLatitude) {
        case 'SEVENTH_OF_THE_NIGHT':
          params.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
          break;
        case 'TWILIGHT_ANGLE':
          params.highLatitudeRule = HighLatitudeRule.twilightAngle;
          break;
        default:
          params.highLatitudeRule = HighLatitudeRule.middleOfTheNight;
      }
    }

    params.adjustments[Prayer.fajr] = _int(settings, 'fajrOffsetMin', 0);
    params.adjustments[Prayer.sunrise] =
        _int(settings, 'sunriseOffsetMin', 0);
    params.adjustments[Prayer.dhuhr] = _int(settings, 'zuhrOffsetMin', 0);
    params.adjustments[Prayer.asr] = _int(settings, 'asrOffsetMin', 0);
    params.adjustments[Prayer.maghrib] =
        _int(settings, 'maghribOffsetMin', 0);
    params.adjustments[Prayer.isha] = _int(settings, 'ishaOffsetMin', 0);

    // Latitude is intentionally supplied by the saved profile.
    if (latitude.abs() > 90) {
      throw ArgumentError('Invalid latitude.');
    }

    return params;
  }

  SalahPrayerTimes calculateToday(Map<String, dynamic> settings) {
    _initializeTimezone();

    final zoneName = _string(settings, 'timeZone', 'Asia/Karachi');
    final location = tz.getLocation(zoneName);
    final now = tz.TZDateTime.now(location);

    final date = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
    );

    final latitude = _double(settings, 'latitude', 31.5204);
    final longitude = _double(settings, 'longitude', 74.3584);

    if (latitude < -90 || latitude > 90 ||
        longitude < -180 || longitude > 180) {
      throw ArgumentError('Invalid saved prayer location.');
    }

    final dateKey =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final useManual = _bool(settings, 'useManualTimes', false);

    if (useManual) {
      return _manualSchedule(
        settings,
        location,
        date,
        now,
        dateKey,
        zoneName,
      );
    }

    final params = _parameters(settings, latitude);
    final coordinates = Coordinates(latitude, longitude);

    PrayerTimes calculateFor(tz.TZDateTime targetDate) {
      return PrayerTimes(
        coordinates: coordinates,
        date: targetDate,
        calculationParameters: params,
        precision: false,
      );
    }

    final today = calculateFor(date);
    final tomorrowDate =
        tz.TZDateTime(location, date.year, date.month, date.day + 1);
    final tomorrow = calculateFor(tomorrowDate);

    final fajr = tz.TZDateTime.from(today.fajr, location);
    final sunrise = tz.TZDateTime.from(today.sunrise, location);
    final zuhr = tz.TZDateTime.from(today.dhuhr, location);
    final asr = tz.TZDateTime.from(today.asr, location);
    final maghrib = tz.TZDateTime.from(today.maghrib, location);
    final isha = tz.TZDateTime.from(today.isha, location);
    final nextFajr = tz.TZDateTime.from(tomorrow.fajr, location);

    var nightDuration = nextFajr.difference(maghrib);

    if (nightDuration.isNegative || nightDuration == Duration.zero) {
      nightDuration = const Duration(hours: 8);
    }

    final sect = _string(settings, 'sect', 'SUNNI').toUpperCase();
    final policy = sect == 'SHIA'
        ? 'ISLAMIC_MIDNIGHT'
        : _string(settings, 'ishaEndPolicy', 'ISLAMIC_MIDNIGHT');

    late tz.TZDateTime ishaEnd;

    switch (policy) {
      case 'TWO_THIRDS_OF_NIGHT':
        ishaEnd = maghrib.add(
          Duration(seconds: nightDuration.inSeconds * 2 ~/ 3),
        );
        break;
      case 'UNTIL_NEXT_FAJR':
        ishaEnd = nextFajr;
        break;
      default:
        ishaEnd = maghrib.add(
          Duration(seconds: nightDuration.inSeconds ~/ 2),
        );
    }

    if (ishaEnd.isBefore(isha)) {
      ishaEnd = isha.add(const Duration(minutes: 30));
    }

    return SalahPrayerTimes(
      dateKey: dateKey,
      timeZone: zoneName,
      now: now,
      fajr: fajr,
      sunrise: sunrise,
      zuhr: zuhr,
      asr: asr,
      maghrib: maghrib,
      isha: isha,
      ishaEnd: ishaEnd,
    );
  }

  SalahPrayerTimes _manualSchedule(
    Map<String, dynamic> settings,
    tz.Location location,
    tz.TZDateTime date,
    tz.TZDateTime now,
    String dateKey,
    String zoneName,
  ) {
    tz.TZDateTime atTime(int minutes, tz.TZDateTime targetDate) {
      final safeMinutes = minutes.clamp(0, 1439);

      return tz.TZDateTime(
        location,
        targetDate.year,
        targetDate.month,
        targetDate.day,
        safeMinutes ~/ 60,
        safeMinutes % 60,
      );
    }

    final fajr = atTime(_int(settings, 'manualFajrMinutes', 300), date);
    var sunrise =
        atTime(_int(settings, 'manualSunriseMinutes', 375), date);

    if (!sunrise.isAfter(fajr)) {
      sunrise = fajr.add(const Duration(minutes: 70));
    }

    final zuhr = atTime(_int(settings, 'manualZuhrMinutes', 750), date);
    final asr = atTime(_int(settings, 'manualAsrMinutes', 975), date);
    final maghrib =
        atTime(_int(settings, 'manualMaghribMinutes', 1125), date);
    final isha = atTime(_int(settings, 'manualIshaMinutes', 1215), date);

    final tomorrow =
        tz.TZDateTime(location, date.year, date.month, date.day + 1);

    final nextFajr = atTime(
      _int(settings, 'manualFajrMinutes', 300),
      tomorrow,
    );

    var night = nextFajr.difference(maghrib);

    if (night.isNegative || night == Duration.zero) {
      night = const Duration(hours: 8);
    }

    var ishaEnd = maghrib.add(
      Duration(seconds: night.inSeconds ~/ 2),
    );

    if (ishaEnd.isBefore(isha)) {
      ishaEnd = isha.add(const Duration(minutes: 45));
    }

    return SalahPrayerTimes(
      dateKey: dateKey,
      timeZone: zoneName,
      now: now,
      fajr: fajr,
      sunrise: sunrise,
      zuhr: zuhr,
      asr: asr,
      maghrib: maghrib,
      isha: isha,
      ishaEnd: ishaEnd,
    );
  }
}
