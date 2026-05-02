class LoginResponse {
  final bool success;
  final String token;
  final Map<String, dynamic>? retailShopData;
  final String message;

  LoginResponse({
    required this.success,
    required this.token,
    this.retailShopData,
    required this.message,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final status = json['status'] ?? '';
    final data = json['data'] ?? {};
    return LoginResponse(
      success: status == 'success',
      token: data['token'] ?? '',
      retailShopData: data['retail_shop_data'],
      message: json['message'] ?? '',
    );
  }

  @override
  String toString() {
    return 'LoginResponse(success: $success, token: $token, retailShopData: $retailShopData, message: $message)';
  }
}
