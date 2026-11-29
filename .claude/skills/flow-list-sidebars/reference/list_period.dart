/// 리스트 기간 (2026-11-29 사용자 지시 "실행 90% 계획 10%, 시작날짜·남은일수·끝나는 날짜 박스",
/// 두 리스트 동일). 시작·끝 날짜만 저장하고 남은 일수는 오늘 기준으로 계산한다.
///
/// 파일에는 제목 줄 다음에 `[PERIOD] 2026-11-29 ~ 2026-12-31` 한 줄로 남는다.
/// 한쪽만 정했으면 빈 쪽은 비워 둔다(`[PERIOD] 2026-11-29 ~ `). 둘 다 없으면 줄을 쓰지 않는다.
/// 이 줄이 없는 예전 파일은 기간이 비어 있는 것으로 읽는다.
/// 사이드바를 닫아도 유지되도록 main이 객체를 갖고, 사이드바는 값을 바로 고친다.
class ListPeriod {
  ListPeriod({this.start, this.end});

  DateTime? start;
  DateTime? end;

  static const linePrefix = '[PERIOD] ';
  static const _separator = ' ~ ';
  static final _linePattern = RegExp(
    r'^\[PERIOD\] (\d{4}-\d{2}-\d{2})? ~ ?(\d{4}-\d{2}-\d{2})?\s*$',
  );

  bool get isEmpty => start == null && end == null;

  void clear() => start = end = null;

  void setFrom(ListPeriod other) {
    start = other.start;
    end = other.end;
  }

  /// 끝나는 날짜까지 남은 일수 (오늘이 끝나는 날이면 0, 지났으면 음수). 끝 날짜가 없으면 null.
  int? daysLeft(DateTime today) {
    final e = end;
    if (e == null) return null;
    return _dayOnly(e).difference(_dayOnly(today)).inDays;
  }

  /// 남은일수 칸 글: `D-12`, 오늘이면 `D-Day`, 지났으면 `D+3`, 끝 날짜가 없으면 `-`.
  String daysLeftLabel(DateTime today) {
    final days = daysLeft(today);
    if (days == null) return '-';
    if (days == 0) return 'D-Day';
    return days > 0 ? 'D-$days' : 'D+${-days}';
  }

  /// 날짜 칸 글 `2026.11.29`, 없으면 `-`.
  static String dateLabel(DateTime? date) =>
      date == null ? '-' : '${date.year}.${_two(date.month)}.${_two(date.day)}';

  /// 파일에 쓸 줄 (줄바꿈 포함). 비어 있으면 ''.
  String toLine() =>
      isEmpty ? '' : '$linePrefix${_key(start)}$_separator${_key(end)}\n';

  /// `[PERIOD]` 줄이면 기간을 돌려준다. 아니면 null.
  static ListPeriod? parseLine(String line) {
    final match = _linePattern.firstMatch(line.trim());
    if (match == null) return null;
    return ListPeriod(
      start: _parse(match.group(1)),
      end: _parse(match.group(2)),
    );
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _key(DateTime? d) =>
      d == null ? '' : '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static DateTime? _parse(String? s) => s == null ? null : DateTime.parse(s);
}
