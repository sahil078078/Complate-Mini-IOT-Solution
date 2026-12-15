/// Nullable sensor reading model. `value == null` explicitly means unavailable.
class SensorReadingModel {
  final double? value;
  final String unit;
  final DateTime? updatedAt;

  const SensorReadingModel({
    required this.value,
    required this.unit,
    this.updatedAt,
  });

  bool get isAvailable => value != null && value!.isFinite;

  factory SensorReadingModel.empty(String defaultUnit) {
    return SensorReadingModel(
      value: null,
      unit: defaultUnit,
      updatedAt: null,
    );
  }

  factory SensorReadingModel.fromJson(
    Map<String, dynamic>? json, {
    required String defaultUnit,
  }) {
    if (json == null) {
      return SensorReadingModel.empty(defaultUnit);
    }

    final rawValue = json['value'];
    double? parsedValue;
    if (rawValue is num) {
      parsedValue = rawValue.toDouble();
    } else if (rawValue is String) {
      parsedValue = double.tryParse(rawValue);
    }

    return SensorReadingModel(
      value: parsedValue,
      unit: json['unit']?.toString().isNotEmpty == true
          ? json['unit'].toString()
          : defaultUnit,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  String formattedValue({int fractionDigits = 1}) {
    if (!isAvailable) return '--';
    return '${value!.toStringAsFixed(fractionDigits)} $unit';
  }
}
