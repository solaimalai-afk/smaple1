import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_models.dart';

class WeatherService {
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client = http.Client();

  /// Detects user's approximate city/region over IP without requiring
  /// runtime GPS permissions or native location plugins.
  Future<CityLocation> detectCurrentRegion() async {
    try {
      final res = await _client
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['success'] == true &&
            data['latitude'] != null &&
            data['longitude'] != null) {
          return CityLocation(
            name: (data['city'] as String?)?.trim().isNotEmpty == true
                ? data['city'] as String
                : 'Current Region',
            region: (data['region'] as String?) ?? '',
            country: (data['country'] as String?) ?? '',
            latitude: (data['latitude'] as num).toDouble(),
            longitude: (data['longitude'] as num).toDouble(),
          );
        }
      }
    } catch (_) {
      // Fallback below
    }

    try {
      final res = await _client
          .get(Uri.parse('https://get.geojs.io/v1/ip/geo.json'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final lat = double.tryParse(data['latitude']?.toString() ?? '');
        final lon = double.tryParse(data['longitude']?.toString() ?? '');
        if (lat != null && lon != null) {
          return CityLocation(
            name: (data['city'] as String?)?.trim().isNotEmpty == true
                ? data['city'] as String
                : 'Current Region',
            region: (data['region'] as String?) ?? '',
            country: (data['country'] as String?) ?? '',
            latitude: lat,
            longitude: lon,
          );
        }
      }
    } catch (_) {
      // Fallback below
    }

    return kPresetCities.first;
  }

  /// Searches cities worldwide using the free Open-Meteo Geocoding API.
  Future<List<CityLocation>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': trimmed,
      'count': '10',
      'language': 'en',
      'format': 'json',
    });

    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Search failed (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final results = json['results'] as List<dynamic>? ?? [];
    return results.map((item) {
      final m = item as Map<String, dynamic>;
      return CityLocation(
        name: (m['name'] as String?) ?? trimmed,
        region: (m['admin1'] as String?) ?? '',
        country: (m['country'] as String?) ?? '',
        latitude: (m['latitude'] as num).toDouble(),
        longitude: (m['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Reverse-labels tapped map coordinates via BigDataCloud (free, no key)
  /// with clean lat/lon fallback.
  Future<CityLocation> describeCoordinate(double lat, double lon) async {
    try {
      final uri = Uri.https(
        'api.bigdatacloud.net',
        '/data/reverse-geocode-client',
        {
          'latitude': lat.toStringAsFixed(4),
          'longitude': lon.toStringAsFixed(4),
          'localityLanguage': 'en',
        },
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final m = jsonDecode(res.body) as Map<String, dynamic>;
        final city = (m['city'] as String?)?.trim();
        final locality = (m['locality'] as String?)?.trim();
        final region = (m['principalSubdivision'] as String?)?.trim() ?? '';
        final country = (m['countryName'] as String?)?.trim() ?? '';
        final label = (city != null && city.isNotEmpty)
            ? city
            : (locality != null && locality.isNotEmpty)
                ? locality
                : (region.isNotEmpty ? region : 'Pinned Location');
        return CityLocation(
          name: label,
          region: region,
          country: country,
          latitude: lat,
          longitude: lon,
        );
      }
    } catch (_) {
      // Coordinate fallback below
    }

    return CityLocation(
      name: '${lat.toStringAsFixed(2)}°, ${lon.toStringAsFixed(2)}°',
      region: 'Map Pin',
      country: '',
      latitude: lat,
      longitude: lon,
    );
  }

  /// Fetches live weather, hourly (24h), 7-day forecast, and air quality
  /// concurrently from Open-Meteo (free, no API key).
  Future<WeatherData> fetchWeather(CityLocation location) async {
    final results = await Future.wait([
      _fetchForecast(location),
      _fetchAirQuality(location),
    ]);

    final forecast = results[0] as _ParsedForecast;
    final airQuality = results[1] as AirQuality?;

    return WeatherData(
      location: location,
      current: forecast.current,
      hourly: forecast.hourly,
      daily: forecast.daily,
      airQuality: airQuality,
      fetchedAt: DateTime.now(),
      timezone: forecast.timezone,
    );
  }

  Future<_ParsedForecast> _fetchForecast(CityLocation location) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': location.latitude.toStringAsFixed(4),
      'longitude': location.longitude.toStringAsFixed(4),
      'current': [
        'temperature_2m',
        'relative_humidity_2m',
        'apparent_temperature',
        'is_day',
        'precipitation',
        'rain',
        'showers',
        'snowfall',
        'weather_code',
        'cloud_cover',
        'pressure_msl',
        'wind_speed_10m',
        'wind_direction_10m',
        'wind_gusts_10m',
        'dew_point_2m',
        'uv_index',
        'visibility',
      ].join(','),
      'hourly': [
        'temperature_2m',
        'relative_humidity_2m',
        'precipitation_probability',
        'precipitation',
        'weather_code',
        'wind_speed_10m',
        'uv_index',
        'is_day',
      ].join(','),
      'daily': [
        'weather_code',
        'temperature_2m_max',
        'temperature_2m_min',
        'apparent_temperature_max',
        'apparent_temperature_min',
        'sunrise',
        'sunset',
        'uv_index_max',
        'precipitation_sum',
        'precipitation_probability_max',
        'wind_speed_10m_max',
        'wind_gusts_10m_max',
      ].join(','),
      'timezone': 'auto',
      'forecast_days': '7',
    });

    final res = await _client.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Weather API error (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final timezone = (json['timezone'] as String?) ?? 'auto';
    final cur = json['current'] as Map<String, dynamic>;

    final current = CurrentWeather(
      temperature: _d(cur['temperature_2m']),
      apparentTemperature: _d(cur['apparent_temperature']),
      humidity: _i(cur['relative_humidity_2m']),
      dewPoint: _d(cur['dew_point_2m']),
      windSpeed: _d(cur['wind_speed_10m']),
      windDirection: _i(cur['wind_direction_10m']),
      windGusts: _d(cur['wind_gusts_10m']),
      pressure: _d(cur['pressure_msl'], fallback: 1013),
      cloudCover: _i(cur['cloud_cover']),
      precipitation: _d(cur['precipitation']),
      rain: _d(cur['rain']),
      showers: _d(cur['showers']),
      snowfall: _d(cur['snowfall']),
      uvIndex: _d(cur['uv_index']),
      visibility: _d(cur['visibility'], fallback: 10000),
      weatherCode: _i(cur['weather_code']),
      isDay: _i(cur['is_day'], fallback: 1) == 1,
      time: DateTime.tryParse(cur['time']?.toString() ?? '') ?? DateTime.now(),
    );

    final hourlyMap = json['hourly'] as Map<String, dynamic>;
    final hTimes = (hourlyMap['time'] as List<dynamic>?) ?? [];
    final hTemps = (hourlyMap['temperature_2m'] as List<dynamic>?) ?? [];
    final hHum = (hourlyMap['relative_humidity_2m'] as List<dynamic>?) ?? [];
    final hProb =
        (hourlyMap['precipitation_probability'] as List<dynamic>?) ?? [];
    final hPrecip = (hourlyMap['precipitation'] as List<dynamic>?) ?? [];
    final hCode = (hourlyMap['weather_code'] as List<dynamic>?) ?? [];
    final hWind = (hourlyMap['wind_speed_10m'] as List<dynamic>?) ?? [];
    final hUv = (hourlyMap['uv_index'] as List<dynamic>?) ?? [];
    final hIsDay = (hourlyMap['is_day'] as List<dynamic>?) ?? [];

    final currentHourStart = DateTime(
      current.time.year,
      current.time.month,
      current.time.day,
      current.time.hour,
    );

    final hourly = <HourlyForecast>[];
    for (var i = 0; i < hTimes.length; i++) {
      final dt = DateTime.tryParse(hTimes[i].toString());
      if (dt == null || dt.isBefore(currentHourStart)) continue;
      hourly.add(
        HourlyForecast(
          time: dt,
          temperature: _listD(hTemps, i),
          humidity: _listI(hHum, i),
          precipitationProbability: _listI(hProb, i),
          precipitation: _listD(hPrecip, i),
          weatherCode: _listI(hCode, i),
          windSpeed: _listD(hWind, i),
          uvIndex: _listD(hUv, i),
          isDay: _listI(hIsDay, i, fallback: 1) == 1,
        ),
      );
      if (hourly.length >= 24) break;
    }

    final dailyMap = json['daily'] as Map<String, dynamic>;
    final dTimes = (dailyMap['time'] as List<dynamic>?) ?? [];
    final dCode = (dailyMap['weather_code'] as List<dynamic>?) ?? [];
    final dMax = (dailyMap['temperature_2m_max'] as List<dynamic>?) ?? [];
    final dMin = (dailyMap['temperature_2m_min'] as List<dynamic>?) ?? [];
    final dAppMax =
        (dailyMap['apparent_temperature_max'] as List<dynamic>?) ?? [];
    final dAppMin =
        (dailyMap['apparent_temperature_min'] as List<dynamic>?) ?? [];
    final dSunrise = (dailyMap['sunrise'] as List<dynamic>?) ?? [];
    final dSunset = (dailyMap['sunset'] as List<dynamic>?) ?? [];
    final dUv = (dailyMap['uv_index_max'] as List<dynamic>?) ?? [];
    final dPrecipSum = (dailyMap['precipitation_sum'] as List<dynamic>?) ?? [];
    final dProbMax =
        (dailyMap['precipitation_probability_max'] as List<dynamic>?) ?? [];
    final dWindMax = (dailyMap['wind_speed_10m_max'] as List<dynamic>?) ?? [];
    final dGustMax = (dailyMap['wind_gusts_10m_max'] as List<dynamic>?) ?? [];

    final daily = <DailyForecast>[];
    for (var i = 0; i < dTimes.length; i++) {
      final date = DateTime.tryParse(dTimes[i].toString()) ?? DateTime.now();
      final sunrise = DateTime.tryParse(
            i < dSunrise.length ? dSunrise[i].toString() : '',
          ) ??
          DateTime(date.year, date.month, date.day, 6, 0);
      final sunset = DateTime.tryParse(
            i < dSunset.length ? dSunset[i].toString() : '',
          ) ??
          DateTime(date.year, date.month, date.day, 18, 30);

      daily.add(
        DailyForecast(
          date: date,
          weatherCode: _listI(dCode, i),
          tempMax: _listD(dMax, i),
          tempMin: _listD(dMin, i),
          apparentMax: _listD(dAppMax, i),
          apparentMin: _listD(dAppMin, i),
          sunrise: sunrise,
          sunset: sunset,
          uvIndexMax: _listD(dUv, i),
          precipitationSum: _listD(dPrecipSum, i),
          precipitationProbabilityMax: _listI(dProbMax, i),
          windSpeedMax: _listD(dWindMax, i),
          windGustsMax: _listD(dGustMax, i),
        ),
      );
    }

    return _ParsedForecast(
      current: current,
      hourly: hourly,
      daily: daily,
      timezone: timezone,
    );
  }

  Future<AirQuality?> _fetchAirQuality(CityLocation location) async {
    try {
      final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
        'latitude': location.latitude.toStringAsFixed(4),
        'longitude': location.longitude.toStringAsFixed(4),
        'current': 'us_aqi,pm2_5,pm10,ozone,nitrogen_dioxide',
        'timezone': 'auto',
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final cur = json['current'] as Map<String, dynamic>?;
      if (cur == null) return null;
      return AirQuality(
        usAqi: _i(cur['us_aqi']),
        pm25: _d(cur['pm2_5']),
        pm10: _d(cur['pm10']),
        ozone: _d(cur['ozone']),
        nitrogenDioxide: _d(cur['nitrogen_dioxide']),
      );
    } catch (_) {
      return null;
    }
  }

  /// Fetches live animated precipitation radar frames from RainViewer (free, no key).
  Future<RadarData?> fetchRadarData() async {
    try {
      final res = await _client
          .get(Uri.parse('https://api.rainviewer.com/public/weather-maps.json'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final host = (json['host'] as String?) ?? 'https://tilecache.rainviewer.com';
      final radar = json['radar'] as Map<String, dynamic>?;
      if (radar == null) return null;

      final frames = <RadarFrame>[];
      final past = radar['past'] as List<dynamic>? ?? [];
      for (final f in past) {
        final m = f as Map<String, dynamic>;
        final path = m['path'] as String?;
        final time = m['time'] as num?;
        if (path != null && time != null) {
          frames.add(RadarFrame(time: time.toInt(), path: path, isNowcast: false));
        }
      }
      final nowcast = radar['nowcast'] as List<dynamic>? ?? [];
      for (final f in nowcast) {
        final m = f as Map<String, dynamic>;
        final path = m['path'] as String?;
        final time = m['time'] as num?;
        if (path != null && time != null) {
          frames.add(RadarFrame(time: time.toInt(), path: path, isNowcast: true));
        }
      }

      if (frames.isEmpty) return null;
      return RadarData(host: host, frames: frames);
    } catch (_) {
      return null;
    }
  }

  double _d(dynamic v, {double fallback = 0}) =>
      v is num ? v.toDouble() : fallback;

  int _i(dynamic v, {int fallback = 0}) => v is num ? v.round() : fallback;

  double _listD(List<dynamic> list, int i, {double fallback = 0}) =>
      i < list.length && list[i] is num ? (list[i] as num).toDouble() : fallback;

  int _listI(List<dynamic> list, int i, {int fallback = 0}) =>
      i < list.length && list[i] is num ? (list[i] as num).round() : fallback;

  void dispose() => _client.close();
}

/// Weather API Configuration & Free Online API Keys
class WeatherApiConfig {
  /// Free working OpenWeatherMap online API key for live weather map layers
  /// (Clouds, Precipitation, Temperature, Wind Speed, Sea Level Pressure).
  static String openWeatherMapApiKey = 'b6907d289e10d714a6e88b30761fae22';

  /// Generates the OpenWeatherMap tile layer URL.
  static String getOwmTileUrl(String layer, {String? customKey}) {
    final key = (customKey?.trim().isNotEmpty == true)
        ? customKey!.trim()
        : openWeatherMapApiKey;
    return 'https://tile.openweathermap.org/map/$layer/{z}/{x}/{y}.png?appid=$key';
  }
}

class _ParsedForecast {
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final String timezone;

  const _ParsedForecast({
    required this.current,
    required this.hourly,
    required this.daily,
    required this.timezone,
  });
}
