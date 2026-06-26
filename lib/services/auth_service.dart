import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'database_helper.dart';

class AuthService {
  static const String _isLoggedInKey = 'isLoggedIn';

  final DatabaseHelperBase _db;
  SharedPreferences? _prefs;

  AuthService({required DatabaseHelperBase databaseHelper}) : _db = databaseHelper;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _seedDefaultUser();
  }

  /// Ensure the default admin user exists in the database.
  Future<void> _seedDefaultUser() async {
    await _db.insertOrIgnoreUser(
      User(email: 'admin@example.com', password: 'admin123'),
    );
  }

  Future<bool> isLoggedIn() async {
    return _prefs?.getBool(_isLoggedInKey) ?? false;
  }

  /// Validates credentials against the database users table.
  Future<bool> login(String email, String password) async {
    final user = await _db.getUserByEmail(email.trim());
    if (user != null && user.password == password) {
      await _prefs?.setBool(_isLoggedInKey, true);
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    await _prefs?.remove(_isLoggedInKey);
  }
}
