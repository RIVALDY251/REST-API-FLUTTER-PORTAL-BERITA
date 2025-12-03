import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/news.dart';

class BookmarkService {
  static const String _bookmarkKey = 'bookmarked_news';

  static Future<void> addBookmark(News news) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarks = await getBookmarks();
    
    // Check if already bookmarked
    if (!bookmarks.any((n) => n.id == news.id)) {
      bookmarks.add(news);
      final jsonList = bookmarks.map((n) => n.toJson()).toList();
      await prefs.setString(_bookmarkKey, json.encode(jsonList));
    }
  }

  static Future<void> removeBookmark(String newsId) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarks = await getBookmarks();
    bookmarks.removeWhere((n) => n.id == newsId);
    final jsonList = bookmarks.map((n) => n.toJson()).toList();
    await prefs.setString(_bookmarkKey, json.encode(jsonList));
  }

  static Future<List<News>> getBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_bookmarkKey);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = json.decode(jsonString) as List;
      return jsonList.map((json) => News.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<bool> isBookmarked(String newsId) async {
    final bookmarks = await getBookmarks();
    return bookmarks.any((n) => n.id == newsId);
  }
}

