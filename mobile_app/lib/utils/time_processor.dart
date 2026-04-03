import 'time_parser.dart';
import 'time_parsing_utility.dart';

/// Unified time-processing helpers used by the app's active query paths.
class TimeProcessor {
  /// Converts a time keyword into a database query range.
  ///
  /// Returns `null` when the input means "all time" or cannot be parsed.
  static Map<String, int>? processTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty || timeStr == '_') {
      return null;
    }

    final range = TimeParsingUtility.parse(timeStr);
    if (range == null) {
      return null;
    }

    return {
      'start': range.start.millisecondsSinceEpoch,
      'end': range.end.millisecondsSinceEpoch,
    };
  }

  /// Parses a time keyword into a `DateTimeRange` for active UI/business logic.
  static DateTimeRange? processTimeRange(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty || timeStr == '_') {
      return null;
    }

    return TimeParsingUtility.parse(timeStr);
  }

  /// Returns the supported formats for help text and diagnostics.
  static List<String> getSupportedFormats() {
    return TimeParsingUtility.getSupportedFormats();
  }
}
