import 'package:dio/dio.dart';
import '../../../core/constants/constants.dart';
import '../models/login_response.dart';

class AuthService {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));

  Future<LoginResponse> login({required String email, required String password}) async {
    try {
      final response = await _dio.post(
        ApiConstants.login,
        data: {
          'email': email,
          'password': password,
        },
        options: Options(headers: {'Content-Type': 'application/x-www-form-urlencoded'}),
      );

      if (response.statusCode == 200) {
        return LoginResponse.fromJson(response.data);
      } else {
        return LoginResponse.fromJson(response.data);//LoginResponse(success: false, token: '', message: 'Unexpected error');
      }
    } catch (e) {
      return LoginResponse(success: false, token: '', message: e.toString());
    }
  }
}
