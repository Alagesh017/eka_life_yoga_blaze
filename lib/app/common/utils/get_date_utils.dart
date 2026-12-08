import 'package:intl/intl.dart';

class GetDateUtils {
  static String currentDateTimeStamp() {
    final dateFormatted =
        DateFormat('yyyy-MM-ddTHH:mm:ss').format(DateTime.now());
    final dateTimeStamp = '$dateFormatted.000000000Z';
    return dateTimeStamp;
  }
}
