class URIConstants {
  static const String login = '/login';
  static const String logout = '/logout';
  static const String refreshToken = '/refresh';

  static const String googleLogin = '/login/google';
  static const String googleRegister = '/api/google_register';
  static const String appleLogin = '/login/apple';
  static const String appleRegister = '/api/apple_register';

  static const String users = '/users';
  static String userById(String id) => '/users/$id';
  static String userByEmail(String email) =>
      '/users/${Uri.encodeComponent(email.trim())}';
  static String userAvatar(String id) => '/users/$id/avatar';
  static String deleteUser(String id) => '/users/$id';
  static const String updateFcmToken = '/users/update-fcmtoken';
  static String userFcmToken(String userId) => updateFcmToken;
  static String userDeviceSessions(String userId) =>
      '/users/$userId/device-sessions';
  static String userDevices(String userId) => '/users/$userId/devices';
  static String userDayList(String userId) => '/users/$userId/day-list';
  static const String updatePassword = '/users/update-password';
  static const String usersUpdateSelectedRoutine =
      '/users/update-selected-routine';
  static const String register = '/users';
  static const String registerDetails = '/users/update-first-time-data';
  static const String updateWorkoutTime = '/users/update-workout-time';
  static const String getRandomQuotes = '/quotes/random-batch';

  static const String requestProApproval = '/users/request-pro-approval';

  static const String forgotPassword = '/forgot_password_otp';
  static const String generateOtp = '/generate_otp';
  static const String verifyOtp = '/verify_otp';
  static const String resendOtp = '/resend_otp';

  static const String builtinRoutines = '/yoga-routines/basic';
  static String builtinRoutineById(int routineId) =>
      '/yoga-routines/basic/$routineId';
  static const String yogaRoutines = '/yoga-routines';
  static const String routine = '/routine';
  static const String yogaMain = '/yoga_main';
  static const String yogaList = '/yoga_list';
  static const String category = '/yoga_category_main';
  static String yogaMainCategory(String categoryId) =>
      '/yoga_main/category/$categoryId';
  static const String yogaCategoryMainAllWithYogas =
      '/yoga_category_main/all_with_yogas';
  static const String fetchingYoga = '/yoga_main/category';
  static const String yogadata = '/yoga_data_main';
  static const String yogaLeaderboard = '/yoga_data_main/leaderboard';
  static String yogadataUser(String userId) => '/yoga/data/$userId';
  static const String homeWeeklyProgress = '/home/weekly-progress';
  static const String homeStepsWeek = '/home/steps-week';
  static const String homeStepsLeaderboard = '/home/steps-leaderboard';
  static const String homeAverageDailyCalories = '/home/average-daily-calories';
  static const String aiRoutineSuggestions = '/home/ai-routine-suggestions';
  static const String aiRoutineSuggestionsApply =
      '/home/ai-routine-suggestions/apply';
  static const String fetchCustomRoutine = '/routine/user';
  static const String deleteRoutine = '/yoga-routines';
  static String extendRoutineEndDate(int routineId) =>
      '/yoga-routines/$routineId/extend-date';

  static const String days = '/day';

  static const String review = '/review';

  static const String deviceSessions = '/device-sessions';

  static const String meditationSessions = '/meditation/sessions';
  static const String meditationStats = '/meditation/stats';
  static const String meditationWeeklyStats = '/meditation/weekly-data';
  static const String meditationActivityReview = '/meditation/activity-review';
  static String deleteMeditationSession(String sessionId) =>
      '/meditation/sessions/$sessionId';
  static const String availableMeditations =
      '/subscriptions/individual/available-meditations';
  static const String deviceSessionsActive = '/device-sessions/active';
  static String deviceSessionById(int id) => '/device-sessions/$id';
  static String endDeviceSession(int id) => '/device-sessions/$id/end';

  static const String feedbackSuggestions = '/feedback-suggestions';
  static String feedbackSuggestionById(int id) => '/feedback-suggestions/$id';
  static String feedbackSuggestionActivate(int id) =>
      '/feedback-suggestions/activate/$id';

  static const String yogaReviewMain = '/yoga_review_main';
  static const String convertCodeYoga = '/convert_code_yoga';
  static const String routineFetch = '/routine_type';

  static const String stepData = '/step_data';
  static String stepDataByUser(String userId) => '/step_data/$userId';
  static String stepDataByDate(String userId, String date) =>
      '/step_data/$userId/$date';

  static const String trainerLogin = '/org/trainer/login';
  static const String trainerMe = '/org/trainer/me';
  static const String trainerRoutines = '/org/trainer/routines';
  static String trainerRoutineById(int routineId) =>
      '/org/trainer/routines/$routineId';
  static const String trainerMembers = '/org/trainer/members';
  static String trainerMemberActivity(String userId) =>
      '/org/trainer/members/$userId/activity';
  static String trainerMemberYogaData(String userId) =>
      '/org/trainer/members/$userId/yoga_data_main';
  static String trainerMemberYogaDates(String userId) =>
      '/org/trainer/members/$userId/yoga_data_main/dates';
  static const String mobileStaffMembers = '/org/mobile/staff/members';
  static String mobileStaffMemberYogaData(String userId) =>
      '/org/mobile/staff/members/$userId/yoga_data_main';
  static String mobileStaffMemberYogaDates(String userId) =>
      '/org/mobile/staff/members/$userId/yoga_data_main/dates';
  static String trainerAssignRoutine(String userId) =>
      '/org/trainer/members/$userId/assign-routine';
  static String trainerCreateAndAssignRoutine(String userId) =>
      '/org/trainer/members/$userId/create-and-assign-routine';
}