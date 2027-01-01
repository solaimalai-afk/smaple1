import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_module/models/weather_models.dart';

void main() {
  test('WMO weather code mapping works', () {
    expect(conditionFromWmo(0), WeatherCondition.clear);
    expect(conditionFromWmo(2), WeatherCondition.partlyCloudy);
    expect(conditionFromWmo(63), WeatherCondition.rain);
    expect(conditionFromWmo(73), WeatherCondition.snow);
    expect(conditionFromWmo(95), WeatherCondition.thunderstorm);
  });

  test('Compass direction calculation works', () {
    final cur = CurrentWeather(
      temperature: 25,
      apparentTemperature: 26,
      humidity: 60,
      dewPoint: 16,
      windSpeed: 14,
      windDirection: 90,
      windGusts: 20,
      pressure: 1013,
      cloudCover: 20,
      precipitation: 0,
      rain: 0,
      showers: 0,
      snowfall: 0,
      uvIndex: 5,
      visibility: 10000,
      weatherCode: 0,
      isDay: true,
      time: DateTime(2026, 12, 30, 12),
    );
    expect(cur.compassDirection, 'E');
    expect(cur.visibilityKm, 10.0);
  });
}
