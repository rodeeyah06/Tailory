import 'dart:convert';

class ConfigService {
  ConfigService._();
  static final ConfigService instance = ConfigService._();

  // In-memory storage — persists for app session
  // TODO: Replace with Firestore when billing is enabled
  List<String> _genders = [];
  List<String> _femaleFields = [];
  List<String> _maleFields = [];
  List<String> _childrenFields = [];
  bool _hasConfig = false;

  Future<void> saveConfig({
    required List<String> genders,
    required List<String> femaleFields,
    required List<String> maleFields,
    required List<String> childrenFields,
  }) async {
    _genders = genders;
    _femaleFields = femaleFields;
    _maleFields = maleFields;
    _childrenFields = childrenFields;
    _hasConfig = true;
    print('DEBUG: Config saved in memory');
    print('DEBUG: Genders: $_genders');
    print('DEBUG: Female fields: $_femaleFields');
  }

  Future<List<String>> getConfiguredGenders() async {
    print('DEBUG: Getting genders: $_genders');
    return _genders;
  }

  Future<List<String>> getFieldsForGender(String gender) async {
    switch (gender) {
      case 'female':
        print('DEBUG: Getting female fields: $_femaleFields');
        return _femaleFields;
      case 'male':
        return _maleFields;
      case 'children':
        return _childrenFields;
      default:
        return [];
    }
  }

  Future<bool> hasConfig() async => _hasConfig;

  Future<void> clearConfig() async {
    _genders = [];
    _femaleFields = [];
    _maleFields = [];
    _childrenFields = [];
    _hasConfig = false;
  }
}