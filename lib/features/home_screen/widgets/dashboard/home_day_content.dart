/// Day-of-week yoga hero assets and quotes (no wrapping quotation marks in UI).
class HomeDayContent {
  HomeDayContent._();

  static const dayAssets = {
    1: 'assets/mon.png',
    2: 'assets/tue.png',
    3: 'assets/wed.png',
    4: 'assets/thu.png',
    5: 'assets/fri.png',
    6: 'assets/sat.png',
    7: 'assets/sun.png',
  };

  static const dayLabels = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  static const dayQuotes = {
    1: 'Begin the week grounded—one steady breath at a time.',
    2: 'Strength grows quietly when you show up for yourself.',
    3: 'Find balance in movement and stillness.',
    4: 'Let gratitude flow through every pose.',
    5: 'Celebrate progress, not perfection.',
    6: 'Restore your body; soften your mind.',
    7: 'Rest deeply. You have earned this pause.',
  };

  static String assetForWeekday(int iso) =>
      dayAssets[iso] ?? dayAssets[DateTime.now().weekday]!;

  static String quoteForWeekday(int iso) =>
      dayQuotes[iso] ?? dayQuotes[DateTime.now().weekday]!;

  static String greetingForHour(int hour, String firstName) {
    final name = firstName.trim().isEmpty ? 'Yogi' : firstName.trim();
    return '${timeGreetingPhrase(hour)}, $name';
  }

  static String timeGreetingPhrase(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  static String firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Yogi';
    return parts.first;
  }
}