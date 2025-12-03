class Constants {
  // API Base URL - Ganti dengan URL backend Anda
  static const String baseUrl = 'https://your-api-url.com/api';
  
  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String isLoggedInKey = 'is_logged_in';
  
  // News Categories
  static const List<String> categories = [
    'All',
    'Politik',
    'Ekonomi',
    'Teknologi',
    'Olahraga',
    'Hiburan',
    'Kesehatan',
    'Internasional',
  ];
  
  // Default image URLs untuk placeholder
  static const String defaultNewsImage = 
      'https://images.unsplash.com/photo-1504711434969-e33886168f5c?w=800';
  static const String defaultAvatar = 
      'https://ui-avatars.com/api/?name=User&background=random';
  
  // Colors
  static const int primaryColor = 0xFF1E3A8A; // Blue
  static const int accentColor = 0xFFEF4444; // Red
  static const int backgroundColor = 0xFFF8FAFC;
}

