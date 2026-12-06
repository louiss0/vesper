/// Date and time field components and zoneless civil value types.
///
/// The editors are segmented keyboard editors. Digits type into fixed-width
/// segments and auto-advance when complete; Left/Right move between segments;
/// Up/Down adjust the focused segment with clamping; Backspace deliberately
/// creates partial input. Editing state belongs to the component and survives
/// page navigation because paginated forms keep pages mounted.
///
/// Form emission is a [SegmentedCivilValue]. It preserves the raw segment
/// state for application-owned validation and exposes a small zoneless value
/// type (`Date`, `Month`, `Week`, `Time`, or `LocalDateTime`) when all
/// segments are complete and calendar-correct. Blank, incomplete, and
/// impossible input is never rejected or blocked by the form.
library;

import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// A zoneless calendar date in the proleptic Gregorian calendar.
///
/// Years are fixed-width editor years from 0 through 9999. This is a civil
/// value: it has no offset, UTC conversion, system-time-zone interpretation,
/// or daylight-saving semantics.
final class Date implements Comparable<Date> {
  /// Creates a valid Gregorian calendar date.
  Date(this.year, this.month, this.day) {
    if (year < 0 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be between 0 and 9999');
    }
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
    final days = daysInMonth(year, month);
    if (day < 1 || day > days) {
      throw ArgumentError.value(day, 'day', 'must be between 1 and $days');
    }
  }

  /// The calendar year.
  final int year;

  /// The calendar month, 1 through 12.
  final int month;

  /// The day of month.
  final int day;

  /// Whether [year] is a Gregorian leap year.
  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

  /// The real number of days in [month] of [year].
  static int daysInMonth(int year, int month) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
    return switch (month) {
      1 || 3 || 5 || 7 || 8 || 10 || 12 => 31,
      4 || 6 || 9 || 11 => 30,
      _ => isLeapYear(year) ? 29 : 28,
    };
  }

  @override
  int compareTo(Date other) {
    final byYear = year.compareTo(other.year);
    if (byYear != 0) return byYear;
    final byMonth = month.compareTo(other.month);
    if (byMonth != 0) return byMonth;
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is Date &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// A zoneless calendar year/month value.
final class Month implements Comparable<Month> {
  /// Creates a valid calendar month.
  Month(this.year, this.month) {
    if (year < 0 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be between 0 and 9999');
    }
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
  }

  /// The calendar year.
  final int year;

  /// The calendar month, 1 through 12.
  final int month;

  @override
  int compareTo(Month other) {
    final byYear = year.compareTo(other.year);
    return byYear != 0 ? byYear : month.compareTo(other.month);
  }

  @override
  bool operator ==(Object other) =>
      other is Month && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}';
}

/// An ISO-8601 week-numbering year and week.
///
/// ISO week years have 53 weeks when January 1 is a Thursday, or when it is a
/// Wednesday in a leap year; otherwise they have 52 weeks. This type validates
/// that rule at construction.
final class Week implements Comparable<Week> {
  /// Creates a valid ISO week value.
  Week(this.year, this.week) {
    if (year < 0 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be between 0 and 9999');
    }
    final weeks = weeksInYear(year);
    if (week < 1 || week > weeks) {
      throw ArgumentError.value(week, 'week', 'must be between 1 and $weeks');
    }
  }

  /// The ISO week-numbering year.
  final int year;

  /// The ISO week number.
  final int week;

  /// The number of ISO weeks in [year].
  static int weeksInYear(int year) {
    if (year < 0 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be between 0 and 9999');
    }
    final januaryOne = DateTime.utc(year, 1, 1).weekday;
    final leap = Date.isLeapYear(year);
    return januaryOne == DateTime.thursday ||
            (leap && januaryOne == DateTime.wednesday)
        ? 53
        : 52;
  }

  @override
  int compareTo(Week other) {
    final byYear = year.compareTo(other.year);
    return byYear != 0 ? byYear : week.compareTo(other.week);
  }

  @override
  bool operator ==(Object other) =>
      other is Week && other.year == year && other.week == week;

  @override
  int get hashCode => Object.hash(year, week);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-W'
      '${week.toString().padLeft(2, '0')}';
}

/// A zoneless time of day.
final class Time implements Comparable<Time> {
  /// Creates a valid time of day.
  Time(this.hour, this.minute, [this.second = 0]) {
    if (hour < 0 || hour > 23) {
      throw ArgumentError.value(hour, 'hour', 'must be between 0 and 23');
    }
    if (minute < 0 || minute > 59) {
      throw ArgumentError.value(minute, 'minute', 'must be between 0 and 59');
    }
    if (second < 0 || second > 59) {
      throw ArgumentError.value(second, 'second', 'must be between 0 and 59');
    }
  }

  /// Hour, 0 through 23.
  final int hour;

  /// Minute, 0 through 59.
  final int minute;

  /// Second, 0 through 59.
  final int second;

  @override
  int compareTo(Time other) {
    final byHour = hour.compareTo(other.hour);
    if (byHour != 0) return byHour;
    final byMinute = minute.compareTo(other.minute);
    if (byMinute != 0) return byMinute;
    return second.compareTo(other.second);
  }

  @override
  bool operator ==(Object other) =>
      other is Time &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second;

  @override
  int get hashCode => Object.hash(hour, minute, second);

  @override
  String toString() {
    final base =
        '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
    return second == 0 ? base : '$base:${second.toString().padLeft(2, '0')}';
  }
}

/// A zoneless local date and time of day.
///
/// This is a pairing of civil values, not an instant. Applications combine it
/// with a time zone when they need an instant in time.
final class LocalDateTime implements Comparable<LocalDateTime> {
  /// Creates a valid local date-time.
  LocalDateTime(this.date, this.time);

  /// The civil date.
  final Date date;

  /// The civil time of day.
  final Time time;

  @override
  int compareTo(LocalDateTime other) {
    final byDate = date.compareTo(other.date);
    return byDate != 0 ? byDate : time.compareTo(other.time);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDateTime && other.date == date && other.time == time;

  @override
  int get hashCode => Object.hash(date, time);

  @override
  String toString() =>
      '${date}T'
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';
}

/// Structural specification for one fixed-width civil editor segment.
///
/// Width, keyboard-adjustment bounds, and the separator preceding the segment
/// travel together so parallel segment indexes cannot disagree.
final class CivilSegmentSpec {
  /// Creates a segment specification.
  const CivilSegmentSpec({
    required this.width,
    required this.minimum,
    required this.maximum,
    this.separatorBefore = '',
  });

  /// Fixed editing width.
  final int width;

  /// Inclusive minimum used for keyboard adjustment.
  final int minimum;

  /// Inclusive maximum used for keyboard adjustment.
  final int maximum;

  /// Separator rendered before this segment. The first segment normally uses
  /// the empty default.
  final String separatorBefore;
}

/// Immutable answer state emitted by a segmented civil date/time editor.
///
/// The answer deliberately retains raw [segments], so the consuming
/// application can distinguish blank input, partial input, complete but
/// impossible input, and a complete calendar-correct typed [value]. `isBlank`
/// means every segment is empty. `isComplete` means every fixed-width segment
/// has been filled; it does not imply calendar correctness. `hasValue` means
/// parsing produced the zoneless value type. Forms never validate or block
/// this answer.
class SegmentedCivilValue<T> {
  /// Creates an immutable segmented answer.
  SegmentedCivilValue({
    required List<String> segments,
    required List<int> widths,
    required List<String> separators,
    required this.value,
  }) : segments = List.unmodifiable(segments),
       widths = List.unmodifiable(widths),
       separators = List.unmodifiable(separators);

  /// Raw text in each segment, without padding underscores.
  final List<String> segments;

  /// Fixed width expected for each segment.
  final List<int> widths;

  /// Separators rendered between adjacent segments.
  final List<String> separators;

  /// The complete calendar-correct civil value, or null.
  final T? value;

  /// Whether every segment is empty.
  bool get isBlank => segments.every((segment) => segment.isEmpty);

  /// Whether every segment has its fixed width.
  bool get isComplete {
    for (var i = 0; i < segments.length; i++) {
      if (segments[i].length != widths[i]) return false;
    }
    return true;
  }

  /// Whether [value] was produced.
  bool get hasValue => value != null;

  /// Raw segment text joined by the editor separators.
  String get text {
    final buffer = StringBuffer();
    for (var i = 0; i < segments.length; i++) {
      if (i > 0) buffer.write(separators[i - 1]);
      buffer.write(segments[i]);
    }
    return buffer.toString();
  }

  @override
  bool operator ==(Object other) =>
      other is SegmentedCivilValue<T> &&
      _listEquals(other.segments, segments) &&
      _listEquals(other.widths, widths) &&
      _listEquals(other.separators, separators) &&
      other.value == value;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(segments),
    Object.hashAll(widths),
    Object.hashAll(separators),
    value,
  );

  @override
  String toString() => 'SegmentedCivilValue(text: $text, value: $value)';
}

/// Base class for segmented keyboard editors of zoneless civil values.
///
/// This base is public so applications can compose compatible custom editors
/// with the same state and answer contract. The built-in date, month, week,
/// time, and local date-time fields are normally sufficient for v1.
abstract class SegmentedCivilField<T> extends StatefulFormField {
  const SegmentedCivilField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
  });

  /// Complete value used as an initial seed. Blank when omitted.
  final T? initialValue;

  /// Structural specification of every fixed-width editing segment.
  List<CivilSegmentSpec> get segmentSpecs;

  /// Parses fixed-width segments into a complete value, returning null when
  /// they are incomplete or calendar-incorrect.
  T? parseSegments(List<String> segments);

  /// Formats a complete value as fixed-width editing segments.
  List<String> segmentsForValue(T value);
}

/// Shared state for segmented civil editors.
class SegmentedCivilFieldState<T, C extends SegmentedCivilField<T>>
    extends FormFieldState<C> {
  late List<String> _segments;
  var _activeSegmentIndex = 0;

  /// The currently focused editing segment.
  int get activeSegmentIndex => _activeSegmentIndex;

  /// Immutable view of the raw segment state.
  List<String> get segments => List.unmodifiable(_segments);

  List<CivilSegmentSpec> get _specs => component.segmentSpecs;

  List<int> get _widths => [for (final spec in _specs) spec.width];

  List<String> get _separators => [
    for (var i = 1; i < _specs.length; i++) _specs[i].separatorBefore,
  ];

  /// The immutable answer state currently emitted by this field.
  SegmentedCivilValue<T> get answer => SegmentedCivilValue<T>(
    segments: _segments,
    widths: _widths,
    separators: _separators,
    value: component.parseSegments(_segments),
  );

  @override
  void initState() {
    super.initState();
    final initial = component.initialValue;
    _segments = initial == null
        ? List.filled(_widths.length, '')
        : component.segmentsForValue(initial);
  }

  @override
  Object? readValue() => answer;

  void _moveSegment(int delta) {
    setState(() {
      final count = _segments.length;
      _activeSegmentIndex = (_activeSegmentIndex + delta + count) % count;
    });
  }

  void _adjustSegment(int direction) {
    final index = _activeSegmentIndex;
    final current = int.tryParse(_segments[index]) ?? _specs[index].minimum;
    final next = (current + direction).clamp(
      _specs[index].minimum,
      _specs[index].maximum,
    );
    setState(() {
      _segments[index] = next.toString().padLeft(_specs[index].width, '0');
    });
  }

  void _typeDigit(String digit) {
    final index = _activeSegmentIndex;
    final width = _specs[index].width;
    setState(() {
      if (_segments[index].length >= width) {
        _segments[index] = digit;
      } else {
        _segments[index] += digit;
      }
      if (_segments[index].length >= width && index < _segments.length - 1) {
        _activeSegmentIndex = index + 1;
      }
    });
  }

  void _backspace() {
    final index = _activeSegmentIndex;
    setState(() {
      if (_segments[index].isNotEmpty) {
        _segments[index] = _segments[index].substring(
          0,
          _segments[index].length - 1,
        );
      } else if (index > 0) {
        _activeSegmentIndex = index - 1;
      }
    });
  }

  bool _handleKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.arrowLeft) {
      _moveSegment(-1);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowRight) {
      _moveSegment(1);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowUp) {
      _adjustSegment(1);
      return true;
    }
    if (event.logicalKey == LogicalKey.arrowDown) {
      _adjustSegment(-1);
      return true;
    }
    if (event.logicalKey == LogicalKey.home) {
      final index = _activeSegmentIndex;
      setState(() {
        _segments[index] = _specs[index].minimum.toString().padLeft(
          _specs[index].width,
          '0',
        );
      });
      return true;
    }
    if (event.logicalKey == LogicalKey.end) {
      final index = _activeSegmentIndex;
      setState(() {
        _segments[index] = _specs[index].maximum.toString().padLeft(
          _specs[index].width,
          '0',
        );
      });
      return true;
    }
    if (event.logicalKey == LogicalKey.backspace) {
      _backspace();
      return true;
    }
    final character = event.character;
    if (character != null &&
        character.length == 1 &&
        character.codeUnitAt(0) >= 48 &&
        character.codeUnitAt(0) <= 57) {
      _typeDigit(character);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Row(
          children: [
            for (var i = 0; i < _segments.length; i++) ...[
              if (i > 0)
                Text(
                  _specs[i].separatorBefore,
                  style: TextStyle(color: theme.outline),
                ),
              Text(
                _segments[i].padRight(_specs[i].width, '_'),
                style: TextStyle(
                  color: isFocused && _activeSegmentIndex == i
                      ? theme.primary
                      : theme.onSurface,
                  fontWeight: isFocused && _activeSegmentIndex == i
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A segmented keyboard editor for a zoneless [Date].
///
/// ### Basic usage
///
/// ```dart
/// const DateField(label: 'start date');
/// ```
///
/// ### Pre-filled date (`initialValue`)
///
/// ```dart
/// DateField(label: 'start date', initialValue: Date(2026, 6, 15));
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const DateField(label: 'start date', standaloneFocused: false);
/// ```
class DateField extends SegmentedCivilField<Date> {
  const DateField({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
  });

  @override
  List<CivilSegmentSpec> get segmentSpecs => const [
    CivilSegmentSpec(width: 4, minimum: 0, maximum: 9999),
    CivilSegmentSpec(width: 2, minimum: 1, maximum: 12, separatorBefore: '-'),
    CivilSegmentSpec(width: 2, minimum: 1, maximum: 31, separatorBefore: '-'),
  ];

  @override
  Date? parseSegments(List<String> segments) {
    final year = int.tryParse(segments[0]);
    final month = int.tryParse(segments[1]);
    final day = int.tryParse(segments[2]);
    if (year == null || month == null || day == null) return null;
    try {
      return Date(year, month, day);
    } on ArgumentError {
      return null;
    }
  }

  @override
  List<String> segmentsForValue(Date value) => [
    value.year.toString().padLeft(4, '0'),
    value.month.toString().padLeft(2, '0'),
    value.day.toString().padLeft(2, '0'),
  ];

  @override
  State<DateField> createState() => DateFieldState();
}

/// State for [DateField].
class DateFieldState extends SegmentedCivilFieldState<Date, DateField> {}

/// A segmented keyboard editor for a zoneless [Month].
///
/// ### Basic usage
///
/// ```dart
/// const MonthField(label: 'billing month');
/// ```
///
/// ### Pre-filled month (`initialValue`)
///
/// ```dart
/// MonthField(label: 'billing month', initialValue: Month(2026, 12));
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const MonthField(label: 'billing month', standaloneFocused: false);
/// ```
class MonthField extends SegmentedCivilField<Month> {
  const MonthField({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
  });

  @override
  List<CivilSegmentSpec> get segmentSpecs => const [
    CivilSegmentSpec(width: 4, minimum: 0, maximum: 9999),
    CivilSegmentSpec(width: 2, minimum: 1, maximum: 12, separatorBefore: '-'),
  ];

  @override
  Month? parseSegments(List<String> segments) {
    final year = int.tryParse(segments[0]);
    final month = int.tryParse(segments[1]);
    if (year == null || month == null) return null;
    try {
      return Month(year, month);
    } on ArgumentError {
      return null;
    }
  }

  @override
  List<String> segmentsForValue(Month value) => [
    value.year.toString().padLeft(4, '0'),
    value.month.toString().padLeft(2, '0'),
  ];

  @override
  State<MonthField> createState() => MonthFieldState();
}

/// State for [MonthField].
class MonthFieldState extends SegmentedCivilFieldState<Month, MonthField> {}

/// A segmented keyboard editor for an ISO-8601 [Week].
///
/// ### Basic usage
///
/// ```dart
/// const WeekField(label: 'sprint week');
/// ```
///
/// ### Pre-filled week (`initialValue`)
///
/// ```dart
/// WeekField(label: 'sprint week', initialValue: Week(2026, 48));
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const WeekField(label: 'sprint week', standaloneFocused: false);
/// ```
class WeekField extends SegmentedCivilField<Week> {
  const WeekField({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
  });

  @override
  List<CivilSegmentSpec> get segmentSpecs => const [
    CivilSegmentSpec(width: 4, minimum: 0, maximum: 9999),
    CivilSegmentSpec(width: 2, minimum: 1, maximum: 53, separatorBefore: '-W'),
  ];

  @override
  Week? parseSegments(List<String> segments) {
    final year = int.tryParse(segments[0]);
    final week = int.tryParse(segments[1]);
    if (year == null || week == null) return null;
    try {
      return Week(year, week);
    } on ArgumentError {
      return null;
    }
  }

  @override
  List<String> segmentsForValue(Week value) => [
    value.year.toString().padLeft(4, '0'),
    value.week.toString().padLeft(2, '0'),
  ];

  @override
  State<WeekField> createState() => WeekFieldState();
}

/// State for [WeekField].
class WeekFieldState extends SegmentedCivilFieldState<Week, WeekField> {}

/// A segmented keyboard editor for a zoneless [Time].
///
/// Hour/minute precision is the default. Set [includeSeconds] to add a
/// fixed-width seconds segment; fractional seconds are outside v1.
///
/// ### Basic usage
///
/// ```dart
/// const TimeField(label: 'backup time');
/// ```
///
/// ### Pre-filled time (`initialValue`)
///
/// ```dart
/// TimeField(label: 'backup time', initialValue: Time(2, 30));
/// ```
///
/// ### Second precision (`includeSeconds`)
///
/// ```dart
/// TimeField(
///   label: 'cutoff time',
///   includeSeconds: true,
///   initialValue: Time(23, 59, 30),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const TimeField(label: 'backup time', standaloneFocused: false);
/// ```
class TimeField extends SegmentedCivilField<Time> {
  const TimeField({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    this.includeSeconds = false,
  });

  /// Whether the editor includes a seconds segment.
  final bool includeSeconds;

  @override
  List<CivilSegmentSpec> get segmentSpecs => includeSeconds
      ? const [
          CivilSegmentSpec(width: 2, minimum: 0, maximum: 23),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
        ]
      : const [
          CivilSegmentSpec(width: 2, minimum: 0, maximum: 23),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
        ];

  @override
  Time? parseSegments(List<String> segments) {
    final hour = int.tryParse(segments[0]);
    final minute = int.tryParse(segments[1]);
    final second = includeSeconds ? int.tryParse(segments[2]) : 0;
    if (hour == null || minute == null || second == null) return null;
    try {
      return Time(hour, minute, second);
    } on ArgumentError {
      return null;
    }
  }

  @override
  List<String> segmentsForValue(Time value) => [
    value.hour.toString().padLeft(2, '0'),
    value.minute.toString().padLeft(2, '0'),
    if (includeSeconds) value.second.toString().padLeft(2, '0'),
  ];

  @override
  State<TimeField> createState() => TimeFieldState();
}

/// State for [TimeField].
class TimeFieldState extends SegmentedCivilFieldState<Time, TimeField> {}

/// A segmented keyboard editor for one combined zoneless [LocalDateTime].
///
/// The editor contains date segments followed by time segments. Seconds are
/// included when [includeSeconds] is true.
///
/// ### Basic usage
///
/// ```dart
/// const LocalDateTimeField(label: 'maintenance window');
/// ```
///
/// ### Pre-filled date and time (`initialValue`)
///
/// ```dart
/// LocalDateTimeField(
///   label: 'maintenance window',
///   initialValue: LocalDateTime(Date(2026, 6, 15), Time(3, 0)),
/// );
/// ```
///
/// ### Second precision (`includeSeconds`)
///
/// ```dart
/// const LocalDateTimeField(
///   label: 'exact timestamp',
///   includeSeconds: true,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const LocalDateTimeField(
///   label: 'maintenance window',
///   standaloneFocused: false,
/// );
/// ```
class LocalDateTimeField extends SegmentedCivilField<LocalDateTime> {
  const LocalDateTimeField({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    this.includeSeconds = false,
  });

  /// Whether the time portion includes a seconds segment.
  final bool includeSeconds;

  @override
  List<CivilSegmentSpec> get segmentSpecs => includeSeconds
      ? const [
          CivilSegmentSpec(width: 4, minimum: 0, maximum: 9999),
          CivilSegmentSpec(
            width: 2,
            minimum: 1,
            maximum: 12,
            separatorBefore: '-',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 1,
            maximum: 31,
            separatorBefore: '-',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 23,
            separatorBefore: 'T',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
        ]
      : const [
          CivilSegmentSpec(width: 4, minimum: 0, maximum: 9999),
          CivilSegmentSpec(
            width: 2,
            minimum: 1,
            maximum: 12,
            separatorBefore: '-',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 1,
            maximum: 31,
            separatorBefore: '-',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 23,
            separatorBefore: 'T',
          ),
          CivilSegmentSpec(
            width: 2,
            minimum: 0,
            maximum: 59,
            separatorBefore: ':',
          ),
        ];

  @override
  LocalDateTime? parseSegments(List<String> segments) {
    final year = int.tryParse(segments[0]);
    final month = int.tryParse(segments[1]);
    final day = int.tryParse(segments[2]);
    final hour = int.tryParse(segments[3]);
    final minute = int.tryParse(segments[4]);
    final second = includeSeconds ? int.tryParse(segments[5]) : 0;
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        second == null) {
      return null;
    }
    try {
      return LocalDateTime(Date(year, month, day), Time(hour, minute, second));
    } on ArgumentError {
      return null;
    }
  }

  @override
  List<String> segmentsForValue(LocalDateTime value) => [
    value.date.year.toString().padLeft(4, '0'),
    value.date.month.toString().padLeft(2, '0'),
    value.date.day.toString().padLeft(2, '0'),
    value.time.hour.toString().padLeft(2, '0'),
    value.time.minute.toString().padLeft(2, '0'),
    if (includeSeconds) value.time.second.toString().padLeft(2, '0'),
  ];

  @override
  State<LocalDateTimeField> createState() => LocalDateTimeFieldState();
}

/// State for [LocalDateTimeField].
class LocalDateTimeFieldState
    extends SegmentedCivilFieldState<LocalDateTime, LocalDateTimeField> {}

bool _listEquals<T>(List<T> left, List<T> right) {
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}
