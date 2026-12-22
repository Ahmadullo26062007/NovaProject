abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const verify = '/verify';
  static const forgot = '/forgot-password';
  static const reset = '/reset-password';
  static const home = '/home';
  static const money = '/money';
  static const planner = '/planner';
  static const goals = '/goals';
  static String goal(String id) => '$goals/$id';
  static const assistant = '/assistant';
  static const assistantHistory = '$assistant/history';
  static String assistantChat(String id) => '$assistant/c/$id';
  static const notifications = '/notifications';
  static const sync = '/sync';
  static const habits = '/habits';
  static String habit(String id) => '$habits/$id';
  static const memory = '/memory';
  static const noteNew = '/memory/new';
  static String note(String id) => '$memory/$id';
  static const profile = '/profile';
  static const sessions = '/profile/sessions';
  static const plans = '/plans';
  static const recurring = '/recurring';
  static const gallery = '/gallery';

  /// Reachable without signing in (splash is handled separately).
  static const public = {onboarding, login, register, verify, forgot, reset, gallery};

  /// Signed-in users are sent home from these.
  static const authOnly = {splash, onboarding, login, register, verify, forgot, reset};
}
