import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/news.dart';

class HistoryService {
  static const String _historyKey = 'reading_history';
  static const int _maxHistoryItems = 50;

  static Future<void> addToHistory(News news) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getHistory();
    
    // Remove if already exists (to move to top)
    history.removeWhere((n) => n.id == news.id);
    
    // Add to beginning
    history.insert(0, news);
    
    // Limit history size
    if (history.length > _maxHistoryItems) {
      history.removeRange(_maxHistoryItems, history.length);
    }
    
    final jsonList = history.map((n) => n.toJson()).toList();
    await prefs.setString(_historyKey, json.encode(jsonList));
  }

  static Future<List<News>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_historyKey);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = json.decode(jsonString) as List;
      return jsonList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  static Future<void> removeFromHistory(String newsId) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getHistory();
    history.removeWhere((n) => n.id == newsId);
    
    final jsonList = history.map((n) => n.toJson()).toList();
    await prefs.setString(_historyKey, json.encode(jsonList));
  }
}

