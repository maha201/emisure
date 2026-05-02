import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/login_response.dart';
import '../services/auth_service.dart';

class LoginController extends ChangeNotifier {

  final AuthService _authService = AuthService();

  bool isLoading = false;
  String errorMessage = '';


Future<bool> login({
    required String email,
    required String password,
  }) async
  {
    isLoading = true;
    errorMessage = '';
    notifyListeners();

    try {
      final response = await _authService.login(email: email, password: password);
      debugPrint('Login API Response: $response');

      if (response.success) {
        // Save token & user info
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', response.token);
        if (response.retailShopData != null) {
          await prefs.setString(
            'userData',
            jsonEncode(response.retailShopData), // ✅ use jsonEncode instead of toString()
          );
        }
        return true;
      } else {
        errorMessage = response.message.isNotEmpty ? response.message : 'Login failed';
        return false;
      }
    } catch (e) {
      errorMessage = 'An unexpected error occurred';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

}
