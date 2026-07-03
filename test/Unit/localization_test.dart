import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coconut_disease_app/services/localization_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Should translate disease names correctly', () async {
    await LocalizationService.setLanguage(AppLanguage.sinhala);
    expect(Strings.diseaseName('Black Veevil'), equals('කලු පිරිමිය'));
    
    await LocalizationService.setLanguage(AppLanguage.tamil);
    expect(Strings.diseaseName('White Fly'), equals('வெள்ளை ஈ'));
  });
}