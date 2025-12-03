import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class LikeService {
  static const String _likedNewsKey = 'liked_news';
  static const String _likedCommentsKey = 'liked_comments';

  // News Likes
  static Future<void> toggleNewsLike(String newsId) async {
    final prefs = await SharedPreferences.getInstance();
    final likedNews = await getLikedNews();
    
    if (likedNews.contains(newsId)) {
      likedNews.remove(newsId);
    } else {
      likedNews.add(newsId);
    }
    
    await prefs.setString(_likedNewsKey, json.encode(likedNews));
  }

  static Future<List<String>> getLikedNews() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_likedNewsKey);
    if (jsonString == null) return [];
    try {
      return List<String>.from(json.decode(jsonString));
    } catch (e) {
      return [];
    }
  }

  static Future<bool> isNewsLiked(String newsId) async {
    final likedNews = await getLikedNews();
    return likedNews.contains(newsId);
  }

  // Comment Likes
  static Future<void> toggleCommentLike(String commentId) async {
    final prefs = await SharedPreferences.getInstance();
    final likedComments = await getLikedComments();
    
    if (likedComments.contains(commentId)) {
      likedComments.remove(commentId);
    } else {
      likedComments.add(commentId);
    }
    
    await prefs.setString(_likedCommentsKey, json.encode(likedComments));
  }

  static Future<List<String>> getLikedComments() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_likedCommentsKey);
    if (jsonString == null) return [];
    try {
      return List<String>.from(json.decode(jsonString));
    } catch (e) {
      return [];
    }
  }

  static Future<bool> isCommentLiked(String commentId) async {
    final likedComments = await getLikedComments();
    return likedComments.contains(commentId);
  }
}

