class ApiResponseModel<T> {
  final String status;
  final T? data;

  ApiResponseModel({
    required this.status,
    this.data,
  });
}
