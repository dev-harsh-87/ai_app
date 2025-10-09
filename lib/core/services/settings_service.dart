import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  final SharedPreferences _prefs;
  
  // Keys for settings
  static const String _expenseRemindersKey = 'expense_reminders';
  static const String _budgetAlertsKey = 'budget_alerts';
  static const String _emailNotificationsKey = 'email_notifications';
  
  SettingsService({required SharedPreferences prefs}) : _prefs = prefs;
  
  // Notification Settings
  bool get expenseReminders => _prefs.getBool(_expenseRemindersKey) ?? true;
  bool get budgetAlerts => _prefs.getBool(_budgetAlertsKey) ?? false;
  bool get emailNotifications => _prefs.getBool(_emailNotificationsKey) ?? true;
  
  Future<void> setExpenseReminders(bool value) async {
    await _prefs.setBool(_expenseRemindersKey, value);
  }
  
  Future<void> setBudgetAlerts(bool value) async {
    await _prefs.setBool(_budgetAlertsKey, value);
  }
  
  Future<void> setEmailNotifications(bool value) async {
    await _prefs.setBool(_emailNotificationsKey, value);
  }
  
  // Clear all settings
  Future<void> clearAllSettings() async {
    await _prefs.remove(_expenseRemindersKey);
    await _prefs.remove(_budgetAlertsKey);
    await _prefs.remove(_emailNotificationsKey);
  }
}
