import 'package:shared_preferences/shared_preferences.dart';

/// Legal drinking age the gate enforces. 21 for the US launch.
const int legalDrinkingAge = 21;

int ageOn(DateTime birthDate, DateTime today) {
  var age = today.year - birthDate.year;
  final hadBirthday =
      today.month > birthDate.month ||
      (today.month == birthDate.month && today.day >= birthDate.day);
  if (!hadBirthday) age--;
  return age;
}

bool isOfAge(DateTime birthDate, DateTime today) =>
    ageOn(birthDate, today) >= legalDrinkingAge;

enum AgeGateState { unknown, passed, blocked }

/// Remembers the age-gate answer on this device so the gate shows once,
/// and stays closed after an under-age answer.
class AgeGateStore {
  AgeGateStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'age_gate_state';

  AgeGateState get state => AgeGateState.values.firstWhere(
    (s) => s.name == _prefs.getString(_key),
    orElse: () => AgeGateState.unknown,
  );

  Future<void> record(AgeGateState s) => _prefs.setString(_key, s.name);
}
