import 'sensor_reading_model.dart';

/// Collection of device telemetry sensors returned by the backend.
class SensorModel {
  final SensorReadingModel temperature;
  final SensorReadingModel distance;

  const SensorModel({
    required this.temperature,
    required this.distance,
  });

  factory SensorModel.empty() {
    return SensorModel(
      temperature: SensorReadingModel.empty('C'),
      distance: SensorReadingModel.empty('cm'),
    );
  }

  factory SensorModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return SensorModel.empty();
    return SensorModel(
      temperature: SensorReadingModel.fromJson(
        json['temperature'] is Map<String, dynamic>
            ? json['temperature'] as Map<String, dynamic>
            : null,
        defaultUnit: 'C',
      ),
      distance: SensorReadingModel.fromJson(
        json['distance'] is Map<String, dynamic>
            ? json['distance'] as Map<String, dynamic>
            : null,
        defaultUnit: 'cm',
      ),
    );
  }
}
