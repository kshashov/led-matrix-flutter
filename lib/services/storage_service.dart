import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_animation.dart';
import '../models/pattern.dart';

class StorageService {
  static const String _animationsKey = 'saved_animations';
  static const String _patternsKey = 'saved_patterns';
  
  // Animations
  static Future<List<SavedAnimation>> loadAnimations() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_animationsKey);
    
    if (data == null) return [];
    
    try {
      final List<dynamic> jsonList = json.decode(data);
      return jsonList
          .map((json) => SavedAnimation.fromJson(json))
          .toList();
    } catch (e) {
      print('Error loading animations: $e');
      return [];
    }
  }
  
  static Future<void> saveAnimations(List<SavedAnimation> animations) async {
    final prefs = await SharedPreferences.getInstance();
    final data = json.encode(
      animations.map((anim) => anim.toJson()).toList()
    );
    await prefs.setString(_animationsKey, data);
  }
  
  static Future<void> addAnimation(SavedAnimation animation) async {
    final animations = await loadAnimations();
    animations.add(animation);
    await saveAnimations(animations);
  }
  
  static Future<void> updateAnimation(SavedAnimation animation) async {
    final animations = await loadAnimations();
    final index = animations.indexWhere((a) => a.id == animation.id);
    if (index != -1) {
      animations[index] = animation;
      await saveAnimations(animations);
    }
  }
  
  static Future<void> deleteAnimation(String id) async {
    final animations = await loadAnimations();
    animations.removeWhere((a) => a.id == id);
    await saveAnimations(animations);
  }
  
  // Patterns
  static Future<Map<String, Pattern>> loadPatterns() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_patternsKey);
    
    if (data == null) return {};
    
    try {
      final Map<String, dynamic> jsonMap = json.decode(data);
      return jsonMap.map((key, value) => 
        MapEntry(key, Pattern(data: List<int>.from(value)))
      );
    } catch (e) {
      print('Error loading patterns: $e');
      return {};
    }
  }
  
  static Future<void> savePattern(String name, Pattern pattern) async {
    final patterns = await loadPatterns();
    patterns[name] = pattern;
    
    final prefs = await SharedPreferences.getInstance();
    final data = json.encode(
      patterns.map((key, value) => MapEntry(key, value.data))
    );
    await prefs.setString(_patternsKey, data);
  }
  
  static Future<void> deletePattern(String name) async {
    final patterns = await loadPatterns();
    patterns.remove(name);
    
    final prefs = await SharedPreferences.getInstance();
    final data = json.encode(
      patterns.map((key, value) => MapEntry(key, value.data))
    );
    await prefs.setString(_patternsKey, data);
  }
}