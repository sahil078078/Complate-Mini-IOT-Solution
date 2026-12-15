/// Generic wrapper matching backend `{ success, data, error }` JSON responses.
class ApiResponseModel<T> {
  final bool success;
  final T? data;
  final String? error;

  const ApiResponseModel({
    required this.success,
    this.data,
    this.error,
  });

  factory ApiResponseModel.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic rawData) dataParser,
  ) {
    final success = json['success'] == true;
    final rawData = json['data'];
    return ApiResponseModel<T>(
      success: success,
      data: rawData != null ? dataParser(rawData) : null,
      error: json['error']?.toString(),
    );
  }
}
