import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/report.dart';

class ReportService {
  static const String _reportsKey = 'user_reports';

  static Future<void> submitReport({
    required String type,
    required String targetId,
    required String reason,
    String? description,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getUserReports();
    
    final report = Report(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      targetId: targetId,
      reporterId: 'current_user', // Will be replaced with actual user ID
      reporterName: 'Current User', // Will be replaced with actual user name
      reason: reason,
      description: description,
      createdAt: DateTime.now(),
    );
    
    reports.add(report);
    final jsonList = reports.map((r) => r.toJson()).toList();
    await prefs.setString(_reportsKey, json.encode(jsonList));
  }

  static Future<List<Report>> getUserReports() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_reportsKey);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = json.decode(jsonString) as List;
      return jsonList.map((json) => Report.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> deleteReport(String reportId) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getUserReports();
    reports.removeWhere((r) => r.id == reportId);
    
    final jsonList = reports.map((r) => r.toJson()).toList();
    await prefs.setString(_reportsKey, json.encode(jsonList));
  }
}

