import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/pattern.dart';
import '../models/animation_command.dart';

class MatrixApi {
  String _baseUrl = '';
  final Duration timeout = const Duration(seconds: 5);
  
  void setHost(String host) {
    // Поддержка как IP, так и mDNS
    if (!host.startsWith('http')) {
      _baseUrl = 'http://$host';
    } else {
      _baseUrl = host;
    }
  }
  
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/status'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  
  Future<Map<String, dynamic>> getStatus() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/api/status'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(timeout);
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    throw Exception('Failed to get status');
  }
  
  Future<void> showPattern(Pattern pattern) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/pattern'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(pattern.toJson()),
    ).timeout(timeout);
    
    if (response.statusCode != 200) {
      throw Exception('Failed to show pattern');
    }
  }
  
  Future<void> playAnimation(List<AnimationCommand> commands, {bool stopBefore = true}) async {
    // Останавливаем текущую анимацию если нужно
    if (stopBefore) {
      try {
        await stop();
        // Небольшая задержка чтобы убедиться что команда обработана
        await Future.delayed(const Duration(milliseconds: 100));
      } catch (e) {
        print('Error stopping previous animation: $e');
      }
    }
    
    final response = await http.post(
      Uri.parse('$_baseUrl/api/animation'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'commands': commands.map((cmd) => cmd.toJson()).toList(),
      }),
    ).timeout(timeout);
    
    if (response.statusCode != 200) {
      throw Exception('Failed to play animation');
    }
  }
  
  Future<void> playPreset(String name) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/preset'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'name': name}),
    ).timeout(timeout);
    
    if (response.statusCode != 200) {
      throw Exception('Failed to play preset');
    }
  }
  
  Future<void> stop() async {
    await http.post(
      Uri.parse('$_baseUrl/api/stop'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(timeout);
  }
  
  Future<void> clear() async {
    await http.post(
      Uri.parse('$_baseUrl/api/clear'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(timeout);
  }
  
  Future<void> setBrightness(int value) async {
    await http.post(
      Uri.parse('$_baseUrl/api/brightness'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'value': value}),
    ).timeout(timeout);
  }
  
  Future<void> setAngle(int degrees) async {
    await http.post(
      Uri.parse('$_baseUrl/api/angle'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'value': degrees}),
    ).timeout(timeout);
  }
}