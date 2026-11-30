/// 리스트 기간 (2026-11-29 사용자 지시 "실행 90% 계획 10%, 시작날짜·남은일수·끝나는 날짜 박스",
/// 두 리스트 동일). 시작·끝 날짜만 저장하고 남은 일수는 오늘 기준으로 계산한다.
///
/// 파일에는 제목 줄 다음에 `[PERIOD] 2026-11-29 ~ 2026-12-31` 한 줄로 남는다.
/// 한쪽만 정했으면 빈 쪽은 비워 둔다(`[PERIOD] 2026-11-29 ~ `). 둘 다 없으면 줄을 쓰지 않는다.
/// 이 줄이 없는 예전 파일은 기간이 비어 있는 것으로 읽는다.
/// 목표수량(2026-11-30 사용자 지시)은 다음 줄에 `[TARGET] 30`으로 남는다(0이면 줄 없음).
/// 목표 글은 `[TARGET_NAME] 쇼츠 업로드`로 남는다(비었으면 줄 없음).
/// 실행 누적·목표수량 날짜(2026-11-30 사용자 지시 "수량 변화가 있을 때 저장을 누르면 날짜가 변한다")는
/// `[COUNT_DATE] 실행날짜 ~ 목표날짜`로 남는다. 숫자가 그대로면 저장해도 날짜를 바꾸지 않는다.
/// 사이드바를 닫아도 유지되도록 main이 객체를 갖고, 사이드바는 값을 바로 고친다.
class ListPeriod {
  ListPeriod({this.start, this.end, this.target = 0, this.targetName = ''});

  DateTime? start;
  DateTime? end;

  /// 목표수량 (0 ~ [maxTarget])
  int target;

  /// 목표 입력칸 글 (한 줄). 글만 바뀌면 날짜는 그대로다.
  String targetName;

  static const targetNameLinePrefix = '[TARGET_NAME] ';

  /// 실행 누적·목표수량이 바뀐 채 마지막으로 저장된 날짜. 없으면 null.
  DateTime? runDate;
  DateTime? targetDate;

  /// 마지막으로 저장하거나 불러왔을 때의 숫자 (바뀌었는지 비교용)
  int _savedRun = 0;
  int _savedTarget = 0;

  /// 두 날짜를 정했는지. false면 날짜 줄이 없는 예전 파일이거나 새 리스트다.
  bool datesKnown = false;

  static const countDateLinePrefix = '[COUNT_DATE] ';
  static const maxTarget = 9999;
  static const targetLinePrefix = '[TARGET] ';
  static final _targetPattern = RegExp(r'^\[TARGET\] (\d{1,9})\s*$');

  static const linePrefix = '[PERIOD] ';
  static const _separator = ' ~ ';
  static final _linePattern = RegExp(
    r'^\[(PERIOD|COUNT_DATE)\] (\d{4}-\d{2}-\d{2})? ~ ?(\d{4}-\d{2}-\d{2})?\s*$',
  );

  bool get _hasNoDates => start == null && end == null;

  void clear() => setFrom(ListPeriod());

  /// 목표수량을 [delta]만큼 바꾼다 (범위 밖이면 끝값에서 멈춤).
  void changeTarget(int delta) => target = (target + delta).clamp(0, maxTarget);

  void setFrom(ListPeriod other) {
    start = other.start;
    end = other.end;
    target = other.target;
    targetName = other.targetName;
    _copySaved(other);
    datesKnown = other.datesKnown;
  }

  void _copySaved(ListPeriod other) {
    runDate = other.runDate;
    targetDate = other.targetDate;
    _savedRun = other._savedRun;
    _savedTarget = other._savedTarget;
  }

  /// 파일을 연 직후 부른다. 지금 숫자를 비교 기준으로 잡고,
  /// 날짜 줄이 없는 예전 파일이면 파일 저장 날짜([fileDate])로 시작한다.
  void startTracking({required int runTotal, DateTime? fileDate}) {
    if (!datesKnown) runDate = targetDate = fileDate;
    _keepAsSaved(runTotal);
  }

  /// 저장할 사본. 숫자가 바뀐 쪽만 날짜가 [now]가 된다.
  /// 저장에 실패하면 버리고, 성공하면 [markSaved]로 반영한다.
  ListPeriod toSave({required int runTotal, required DateTime now}) {
    final copy = ListPeriod()..setFrom(this);
    if (runTotal != _savedRun) copy.runDate = now;
    if (target != _savedTarget) copy.targetDate = now;
    copy._keepAsSaved(runTotal);
    return copy;
  }

  void _keepAsSaved(int runTotal) {
    datesKnown = true;
    _savedRun = runTotal;
    _savedTarget = target;
  }

  /// 저장된 사본의 날짜·기준 숫자만 받는다 (저장하는 동안 바꾼 값은 지키려고).
  void markSaved(ListPeriod saved) {
    _copySaved(saved);
    datesKnown = true;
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
      (_hasNoDates
          ? ''
          : '$linePrefix${_key(start)}$_separator${_key(end)}\n') +
      (targetName.trim().isEmpty
          ? ''
          : '$targetNameLinePrefix${targetName.trim()}\n') +
      (target > 0 ? '$targetLinePrefix$target\n' : '') +
      (datesKnown
          ? '$countDateLinePrefix${_key(runDate)}$_separator${_key(targetDate)}\n'
          : '');

  /// 파일의 `[PERIOD]`·`[TARGET_NAME]`·`[TARGET]`·`[COUNT_DATE]` 줄이면 값을 채우고 true.
  bool readLine(String line) {
    final text = line.trim();
    if (text.startsWith(targetNameLinePrefix)) {
      targetName = text.substring(targetNameLinePrefix.length).trim();
      return true;
    }
    if (_targetPattern.firstMatch(text) case final match?) {
      target = int.parse(match.group(1)!).clamp(0, maxTarget);
      return true;
    }
    final match = _linePattern.firstMatch(text);
    if (match == null) return false;
    final first = _parse(match.group(2));
    final second = _parse(match.group(3));
    if (match.group(1) == 'PERIOD') {
      start = first;
      end = second;
    } else {
      runDate = first;
      targetDate = second;
      datesKnown = true;
    }
    return true;
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _key(DateTime? d) =>
      d == null ? '' : '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static DateTime? _parse(String? s) => s == null ? null : DateTime.parse(s);
}
