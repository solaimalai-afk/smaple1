import 'package:material_ui/material_ui.dart';

enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  heavyRain,
  snow,
  thunderstorm,
}

extension WeatherConditionExt on WeatherCondition {
  String get label => switch (this) {
        WeatherCondition.clear => 'Clear Sky',
        WeatherCondition.partlyCloudy => 'Partly Cloudy',
        WeatherCondition.cloudy => 'Overcast',
        WeatherCondition.fog => 'Foggy',
        WeatherCondition.drizzle => 'Light Drizzle',
        WeatherCondition.rain => 'Rain',
        WeatherCondition.heavyRain => 'Heavy Rain',
        WeatherCondition.snow => 'Snowfall',
        WeatherCondition.thunderstorm => 'Thunderstorm',
      };

  IconData iconFor({required bool isDay}) => switch (this) {
        WeatherCondition.clear =>
          isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
        WeatherCondition.partlyCloudy =>
          isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded,
        WeatherCondition.cloudy => Icons.cloud_rounded,
        WeatherCondition.fog => Icons.foggy,
        WeatherCondition.drizzle => Icons.grain_rounded,
        WeatherCondition.rain => Icons.water_drop_rounded,
        WeatherCondition.heavyRain => Icons.umbrella_rounded,
        WeatherCondition.snow => Icons.ac_unit_rounded,
        WeatherCondition.thunderstorm => Icons.thunderstorm_rounded,
      };

  Color get accentColor => switch (this) {
        WeatherCondition.clear => const Color(0xFFFFB74D),
        WeatherCondition.partlyCloudy => const Color(0xFF90CAF9),
        WeatherCondition.cloudy => const Color(0xFFB0BEC5),
        WeatherCondition.fog => const Color(0xFF9EAAB5),
        WeatherCondition.drizzle => const Color(0xFF64B5F6),
        WeatherCondition.rain => const Color(0xFF42A5F5),
        WeatherCondition.heavyRain => const Color(0xFF2979FF),
        WeatherCondition.snow => const Color(0xFFE0F7FA),
        WeatherCondition.thunderstorm => const Color(0xFFB388FF),
      };

  List<Color> gradientFor({required bool isDay, bool isGoldenHour = false}) {
    if (isGoldenHour &&
        (this == WeatherCondition.clear ||
            this == WeatherCondition.partlyCloudy)) {
      return const [
        Color(0xFF1A237E),
        Color(0xFF6A1B9A),
        Color(0xFFE65100),
        Color(0xFFFFB74D),
      ];
    }
    if (!isDay) {
      return switch (this) {
        WeatherCondition.clear => const [
            Color(0xFF050B1F),
            Color(0xFF0D1B3E),
            Color(0xFF1B2E5E),
          ],
        WeatherCondition.partlyCloudy => const [
            Color(0xFF0B132B),
            Color(0xFF1C2541),
            Color(0xFF2B3A67),
          ],
        WeatherCondition.cloudy || WeatherCondition.fog => const [
            Color(0xFF141824),
            Color(0xFF232B3A),
            Color(0xFF334155),
          ],
        WeatherCondition.thunderstorm => const [
            Color(0xFF090717),
            Color(0xFF1D1438),
            Color(0xFF2C2352),
          ],
        WeatherCondition.snow => const [
            Color(0xFF0F172A),
            Color(0xFF1E293B),
            Color(0xFF334155),
          ],
        _ => const [
            Color(0xFF081224),
            Color(0xFF112542),
            Color(0xFF1D3E63),
          ],
      };
    }

    return switch (this) {
      WeatherCondition.clear => const [
          Color(0xFF0B4F9C),
          Color(0xFF1D7BD8),
          Color(0xFF4FC3F7),
        ],
      WeatherCondition.partlyCloudy => const [
          Color(0xFF1E4A7A),
          Color(0xFF3B7BB5),
          Color(0xFF6DA6CE),
        ],
      WeatherCondition.cloudy => const [
          Color(0xFF2F3E4E),
          Color(0xFF4A5D70),
          Color(0xFF6E8294),
        ],
      WeatherCondition.fog => const [
          Color(0xFF37474F),
          Color(0xFF546E7A),
          Color(0xFF78909C),
        ],
      WeatherCondition.drizzle => const [
          Color(0xFF1F3B5C),
          Color(0xFF315A82),
          Color(0xFF4D7EA8),
        ],
      WeatherCondition.rain => const [
          Color(0xFF132944),
          Color(0xFF1E436B),
          Color(0xFF32628D),
        ],
      WeatherCondition.heavyRain => const [
          Color(0xFF0D1B2A),
          Color(0xFF1B314C),
          Color(0xFF284B6E),
        ],
      WeatherCondition.snow => const [
          Color(0xFF263859),
          Color(0xFF4A6FA5),
          Color(0xFF7B9EC7),
        ],
      WeatherCondition.thunderstorm => const [
          Color(0xFF141328),
          Color(0xFF232046),
          Color(0xFF3B3568),
        ],
    };
  }
}

WeatherCondition conditionFromWmo(int code) {
  if (code == 0 || code == 1) return WeatherCondition.clear;
  if (code == 2) return WeatherCondition.partlyCloudy;
  if (code == 3) return WeatherCondition.cloudy;
  if (code == 45 || code == 48) return WeatherCondition.fog;
  if (code >= 51 && code <= 57) return WeatherCondition.drizzle;
  if (code == 61 || code == 63 || code == 66 || code == 80 || code == 81) {
    return WeatherCondition.rain;
  }
  if (code == 65 || code == 67 || code == 82) return WeatherCondition.heavyRain;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
    return WeatherCondition.snow;
  }
  if (code >= 95 && code <= 99) return WeatherCondition.thunderstorm;
  return WeatherCondition.partlyCloudy;
}

String describeWmoCode(int code) => switch (code) {
      0 => 'Clear Sky',
      1 => 'Mainly Clear',
      2 => 'Partly Cloudy',
      3 => 'Overcast',
      45 => 'Fog',
      48 => 'Rime Fog',
      51 => 'Light Drizzle',
      53 => 'Moderate Drizzle',
      55 => 'Dense Drizzle',
      56 => 'Freezing Drizzle',
      57 => 'Heavy Freezing Drizzle',
      61 => 'Slight Rain',
      63 => 'Moderate Rain',
      65 => 'Heavy Rain',
      66 => 'Light Freezing Rain',
      67 => 'Heavy Freezing Rain',
      71 => 'Light Snow',
      73 => 'Moderate Snow',
      75 => 'Heavy Snow',
      77 => 'Snow Grains',
      80 => 'Light Showers',
      81 => 'Moderate Showers',
      82 => 'Violent Showers',
      85 => 'Light Snow Showers',
      86 => 'Heavy Snow Showers',
      95 => 'Thunderstorm',
      96 => 'Storm w/ Slight Hail',
      99 => 'Storm w/ Heavy Hail',
      _ => conditionFromWmo(code).label,
    };

class CityLocation {
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;

  const CityLocation({
    required this.name,
    this.region = '',
    this.country = '',
    required this.latitude,
    required this.longitude,
  });

  String get subtitle {
    final parts = <String>[];
    if (region.isNotEmpty && region != name) parts.add(region);
    if (country.isNotEmpty) parts.add(country);
    return parts.join(', ');
  }

  String get shortLabel => country.isNotEmpty ? '$name, $country' : name;

  @override
  bool operator ==(Object other) =>
      other is CityLocation &&
      (other.latitude - latitude).abs() < 0.01 &&
      (other.longitude - longitude).abs() < 0.01;

  @override
  int get hashCode =>
      Object.hash((latitude * 100).round(), (longitude * 100).round());
}

class CurrentWeather {
  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final double dewPoint;
  final double windSpeed;
  final int windDirection;
  final double windGusts;
  final double pressure;
  final int cloudCover;
  final double precipitation;
  final double rain;
  final double showers;
  final double snowfall;
  final double uvIndex;
  final double visibility; // meters
  final int weatherCode;
  final bool isDay;
  final DateTime time;

  const CurrentWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.dewPoint,
    required this.windSpeed,
    required this.windDirection,
    required this.windGusts,
    required this.pressure,
    required this.cloudCover,
    required this.precipitation,
    required this.rain,
    required this.showers,
    required this.snowfall,
    required this.uvIndex,
    required this.visibility,
    required this.weatherCode,
    required this.isDay,
    required this.time,
  });

  WeatherCondition get condition => conditionFromWmo(weatherCode);
  String get description => describeWmoCode(weatherCode);
  double get visibilityKm => visibility / 1000.0;

  String get compassDirection {
    const dirs = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
    final idx = ((windDirection % 360) / 22.5).round() % 16;
    return dirs[idx];
  }
}

class HourlyForecast {
  final DateTime time;
  final double temperature;
  final int humidity;
  final int precipitationProbability;
  final double precipitation;
  final int weatherCode;
  final double windSpeed;
  final double uvIndex;
  final bool isDay;

  const HourlyForecast({
    required this.time,
    required this.temperature,
    required this.humidity,
    required this.precipitationProbability,
    required this.precipitation,
    required this.weatherCode,
    required this.windSpeed,
    required this.uvIndex,
    required this.isDay,
  });

  WeatherCondition get condition => conditionFromWmo(weatherCode);
}

class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double tempMax;
  final double tempMin;
  final double apparentMax;
  final double apparentMin;
  final DateTime sunrise;
  final DateTime sunset;
  final double uvIndexMax;
  final double precipitationSum;
  final int precipitationProbabilityMax;
  final double windSpeedMax;
  final double windGustsMax;

  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.tempMax,
    required this.tempMin,
    required this.apparentMax,
    required this.apparentMin,
    required this.sunrise,
    required this.sunset,
    required this.uvIndexMax,
    required this.precipitationSum,
    required this.precipitationProbabilityMax,
    required this.windSpeedMax,
    required this.windGustsMax,
  });

  WeatherCondition get condition => conditionFromWmo(weatherCode);
  String get description => describeWmoCode(weatherCode);
}

class AirQuality {
  final int usAqi;
  final double pm25;
  final double pm10;
  final double ozone;
  final double nitrogenDioxide;

  const AirQuality({
    required this.usAqi,
    required this.pm25,
    required this.pm10,
    required this.ozone,
    required this.nitrogenDioxide,
  });

  String get category {
    if (usAqi <= 50) return 'Good';
    if (usAqi <= 100) return 'Moderate';
    if (usAqi <= 150) return 'Sensitive';
    if (usAqi <= 200) return 'Unhealthy';
    if (usAqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }

  String get advice {
    if (usAqi <= 50) return 'Air quality is clean and ideal for outdoor activity.';
    if (usAqi <= 100) {
      return 'Acceptable air quality; unusually sensitive individuals should limit prolonged exertion.';
    }
    if (usAqi <= 150) {
      return 'Sensitive groups should reduce heavy outdoor exercise.';
    }
    if (usAqi <= 200) {
      return 'Everyone may experience effects; consider limiting outdoor time.';
    }
    return 'Health alert: avoid prolonged outdoor exposure.';
  }

  Color get color {
    if (usAqi <= 50) return const Color(0xFF4ADE80);
    if (usAqi <= 100) return const Color(0xFFFACC15);
    if (usAqi <= 150) return const Color(0xFFFB923C);
    if (usAqi <= 200) return const Color(0xFFF87171);
    if (usAqi <= 300) return const Color(0xFFC084FC);
    return const Color(0xFFE11D48);
  }
}

class WeatherData {
  final CityLocation location;
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final AirQuality? airQuality;
  final DateTime fetchedAt;
  final String timezone;

  const WeatherData({
    required this.location,
    required this.current,
    required this.hourly,
    required this.daily,
    this.airQuality,
    required this.fetchedAt,
    required this.timezone,
  });

  DailyForecast? get today => daily.isNotEmpty ? daily.first : null;

  bool get isGoldenHour {
    final t = today;
    if (t == null) return false;
    final now = current.time;
    final nearSunrise = (now.difference(t.sunrise).inMinutes).abs() <= 45;
    final nearSunset = (now.difference(t.sunset).inMinutes).abs() <= 55;
    return nearSunrise || nearSunset;
  }

  double formatTempValue(double celsius, {required bool isCelsius}) =>
      isCelsius ? celsius : (celsius * 9 / 5) + 32;

  String formatTemp(double celsius, {required bool isCelsius}) =>
      '${formatTempValue(celsius, isCelsius: isCelsius).round()}°';
}

class RadarFrame {
  final int time; // unix seconds
  final String path;
  final bool isNowcast;

  const RadarFrame({
    required this.time,
    required this.path,
    required this.isNowcast,
  });

  DateTime get dateTime =>
      DateTime.fromMillisecondsSinceEpoch(time * 1000, isUtc: true).toLocal();
}

class RadarData {
  final String host;
  final List<RadarFrame> frames;

  const RadarData({required this.host, required this.frames});

  String tileUrlFor(RadarFrame frame) =>
      '$host${frame.path}/256/{z}/{x}/{y}/2/1_1.png';
}

const List<CityLocation> kPresetCities = [
  CityLocation(
    name: 'Bengaluru',
    region: 'Karnataka',
    country: 'India',
    latitude: 12.9716,
    longitude: 77.5946,
  ),
  CityLocation(
    name: 'Mumbai',
    region: 'Maharashtra',
    country: 'India',
    latitude: 19.0760,
    longitude: 72.8777,
  ),
  CityLocation(
    name: 'New Delhi',
    region: 'Delhi',
    country: 'India',
    latitude: 28.6139,
    longitude: 77.2090,
  ),
  CityLocation(
    name: 'London',
    region: 'Greater London',
    country: 'United Kingdom',
    latitude: 51.5072,
    longitude: -0.1276,
  ),
  CityLocation(
    name: 'New York',
    region: 'New York',
    country: 'United States',
    latitude: 40.7128,
    longitude: -74.0060,
  ),
  CityLocation(
    name: 'Tokyo',
    region: 'Tokyo',
    country: 'Japan',
    latitude: 35.6762,
    longitude: 139.6503,
  ),
  CityLocation(
    name: 'Sydney',
    region: 'New South Wales',
    country: 'Australia',
    latitude: -33.8688,
    longitude: 151.2093,
  ),
  CityLocation(
    name: 'Reykjavik',
    region: 'Capital Region',
    country: 'Iceland',
    latitude: 64.1466,
    longitude: -21.9426,
  ),
];
