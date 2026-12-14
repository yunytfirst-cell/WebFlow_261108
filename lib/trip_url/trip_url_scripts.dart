import 'dart:ui' show Offset;
import '../widgets/modes/trip_frame.dart' show TripPan;

/// Flow Trip 모드 URL 영상 (v1.18.0, 2026-12-09 사용자 지시 "설정에 영상 URL·파일 모드, 코드는 완전 독립").
/// 시험 앱 `../trip_url_test/lib/video_url.dart`에서 옮겨 왔다(거기서 먼저 시험한 뒤 옮긴다).
/// 입력한 주소를 WebView에 넣을 형태로 바꾼다.
/// - .mp4/.webm 등 영상 파일 주소 → 화면을 꽉 채우는 <video> 한 장짜리 HTML
/// - 그 밖(유튜브 시청 페이지 포함) → 웹페이지를 그대로 열고, [coverScript]로 페이지 안 영상만 화면 전체에 남긴다
///   (2026-12-09 사용자 제안 "웹페이지 띄우고 창문만 보이게, 나머지는 모두 덮어씌우면 된다".
///   유튜브 임베드(iframe)는 "플레이어 구성 오류"·"로그인하여 봇이 아님을 확인" 화면에 막혀 쓰지 않는다)
sealed class VideoTarget {
  const VideoTarget();
  String get describe;
}

class WebPage extends VideoTarget {
  final String url;
  const WebPage(this.url);
  @override
  String get describe => url;
}

class DirectVideo extends VideoTarget {
  final String src;
  final String html;
  const DirectVideo(this.src, this.html);
  @override
  String get describe => '영상 파일 $src';
}

class TripUrlScripts {
  static const List<String> videoExtensions = [
    '.mp4',
    '.webm',
    '.mov',
    '.m4v',
    '.ogg',
  ];

  static final RegExp _youtubeId = RegExp(
    r'(?:youtube\.com/(?:watch\?(?:.*&)?v=|shorts/|embed/|live/)|youtu\.be/)([A-Za-z0-9_-]{11})',
  );

  static String? youtubeId(String url) => _youtubeId.firstMatch(url)?.group(1);

  static VideoTarget resolve(String input) {
    var url = input.trim();
    if (url.isEmpty) return const WebPage('about:blank');
    if (!url.contains('://')) url = 'https://$url';
    final id = youtubeId(url);
    // youtu.be·shorts·embed 주소도 일반 시청 페이지로 연다 (반복 재생은 coverScript가 loop)
    if (id != null) return WebPage('https://www.youtube.com/watch?v=$id');
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (videoExtensions.any(path.endsWith)) {
      return DirectVideo(url, videoHtml(url));
    }
    return WebPage(url);
  }

  static String videoHtml(String src) {
    final safe = src.replaceAll('"', '%22');
    return '<!DOCTYPE html><html><body style="margin:0;background:#000;overflow:hidden">'
        '<video src="$safe" autoplay muted loop playsinline '
        '></video>'
        '</body></html>';
  }

  /// 페이지가 열린 뒤 실행: 페이지의 모든 것을 숨기고, 가장 큰 <video> 하나만 창 가운데에 띄운다.
  /// 크기: 100% = 창을 꽉 채움(cover, 넘치는 쪽 잘림). 줄이면 덜 잘려 영상이 더 많이 보이고
  /// (100/c % 에서 영상 전체), 키우면 확대. c = cover/contain 배율. CSS 변수 --trip-zoom 을 0.5초마다 읽는다.
  /// 소리(window.__tripSound, 기본 끔)·반복(window.__tripLoop)·멈춤(window.__tripPaused, Flow 타이머 정지)·끝 표시(window.__tripEnded). 유튜브처럼 영상이 늦게 생기는 페이지도 0.5초마다 다시 본다.
  /// 위치(--trip-pan-x/y, -1~1)는 [TripPan.place]와 같은 식: 여유가 없으면 빈틈이 안 보일 만큼 확대 (v1.19.0)
  static final String coverScript = _coverScript.replaceFirst(
    'MIN_TRAVEL',
    '${TripPan.minTravel}',
  );
  static const String _coverScript = r'''
(function () {
  if (window.__tripCover) return;
  window.__tripCover = true;
  var st = document.createElement('style');
  st.textContent =
    'html,body{background:#000!important;overflow:hidden!important}' +
    'body *{visibility:hidden!important}' +
    'video.__trip{visibility:visible!important;position:fixed!important;left:50%!important;top:50%!important;' +
    'transform:translate(-50%,-50%)!important;max-width:none!important;max-height:none!important;' +
    'object-fit:fill!important;z-index:2147483647!important;background:#000!important;margin:0!important}';
  document.documentElement.appendChild(st);
  function fit(v) {
    var vw = innerWidth, vh = innerHeight;
    var a = (v.videoWidth && v.videoHeight) ? v.videoWidth / v.videoHeight : 16 / 9;
    var cs = getComputedStyle(document.documentElement);
    function num(k, d) { var n = parseFloat(cs.getPropertyValue(k)); return isNaN(n) ? d : n; }
    var z = num('--trip-zoom', 1), px = num('--trip-pan-x', 0), py = num('--trip-pan-y', 0);
    var w = Math.max(vw, vh * a) * z;          // 100% = cover
    var dx = px * Math.max((w - vw) / 2, vw * travel), dy = py * Math.max((w / a - vh) / 2, vh * travel);
    if (z >= 1) w *= Math.max(1, (vw + 2 * Math.abs(dx)) / w, (vh + 2 * Math.abs(dy)) / (w / a));
    v.style.setProperty('left', 'calc(50% + ' + dx + 'px)', 'important');
    v.style.setProperty('top', 'calc(50% + ' + dy + 'px)', 'important');
    v.style.setProperty('width', w + 'px', 'important');
    v.style.setProperty('height', (w / a) + 'px', 'important');
  }
  var travel = MIN_TRAVEL;
  window.__tripFit = function () { var v = document.querySelector('video.__trip'); if (v) fit(v); };
  setInterval(function () {
    var vs = Array.prototype.slice.call(document.querySelectorAll('video'));
    if (!vs.length) return;
    var v = document.querySelector('video.__trip') || vs.sort(function (a, b) {
      return b.clientWidth * b.clientHeight - a.clientWidth * a.clientHeight;
    })[0];
    v.classList.add('__trip');
    // 소리: 소리 버튼이 켠 때만 (광고 중에는 늘 끔 — autoSkipScript)
    v.muted = !window.__tripSound || !!document.querySelector('#movie_player.ad-showing');
    v.loop = !!window.__tripLoop;          // 주소 1개면 반복, 여러 개면 끝나면 Flow가 다음 주소를 연다
    if (!v.__tripEndHook) {
      v.__tripEndHook = true;
      v.addEventListener('ended', function () {
        if (!document.querySelector('#movie_player.ad-showing')) window.__tripEnded = true;
      });
    }
    if (window.__tripPaused) { if (!v.paused) v.pause(); }
    else if (v.paused && !v.ended) v.play().catch(function () {});
    fit(v);
  }, 500);
})();
''';

  /// 진단: 영상 개수·재생 상태·크기·페이지 제목·첫 글자 일부
  static const String probeScript = r'''
(function () {
  var v = document.querySelector('video.__trip') || document.querySelector('video');
  var t = (document.body ? document.body.innerText : '').replace(/\s+/g, ' ').slice(0, 60);
  if (!v) return 'video 0개 | ' + document.title + ' | ' + t;
  var r = v.getBoundingClientRect();
  var ad = document.querySelector('#movie_player.ad-showing') ? 'AD ' : '';
  ad += 'skips=' + (window.__tripSkips || 0) + ' muted=' + v.muted + ' ';
  return ad + 'video ' + document.querySelectorAll('video').length + '개 ready=' + v.readyState +
    ' paused=' + v.paused + ' t=' + v.currentTime.toFixed(1) + ' ' + Math.round(r.width) + 'x' + Math.round(r.height) +
    ' | ' + document.title;
})();
''';

  /// 창 안 영상 확대 비율 (1 = 창을 꽉 채움 cover). [zoomStep]배씩, [minZoom]~[maxZoom]
  static const double minZoom = 0.5, maxZoom = 3.0, zoomStep = 1.15;

  static double nextZoom(double z, bool up) =>
      (up ? z * zoomStep : z / zoomStep).clamp(minZoom, maxZoom);

  /// CSS 변수 --trip-zoom 을 바꿔 영상 크기를 바꾼다 (coverScript가 0.5초마다 읽어 크기를 다시 정함)
  static String zoomScript(double z) =>
      "document.documentElement.style.setProperty('--trip-zoom','${z.toStringAsFixed(3)}');'ok'";

  /// 영상 위치(-1~1)를 넣고 바로 다시 놓는다 (v1.19.0)
  static String panScript(Offset p) =>
      "(function(){var s=document.documentElement.style;s.setProperty('--trip-pan-x','${p.dx.toStringAsFixed(3)}');"
      "s.setProperty('--trip-pan-y','${p.dy.toStringAsFixed(3)}');if(window.__tripFit)window.__tripFit();return 'ok';})();";

  /// 유튜브 광고 '건너뛰기' 버튼 (화면에 보이는 것만 — 가림 CSS는 visibility라 display/크기로 본다)
  static const String skipSelector =
      '.ytp-skip-ad-button, .ytp-ad-skip-button, .ytp-ad-skip-button-modern, button[id^="skip-button"]';

  static const String skipVisibleScript = r'''
(function () {
  var b = Array.prototype.slice.call(document.querySelectorAll(SEL)).find(function (e) {
    var r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && getComputedStyle(e).display !== 'none';
  });
  return b ? 'skip' : 'none';
})();
''';

  static String get skipCheck =>
      skipVisibleScript.replaceFirst('SEL', "'$skipSelector'");

  /// 건너뛰기: ① 페이지의 건너뛰기 버튼 click() ② 그래도 광고 중이면 광고 영상을 끝 위치로 옮겨 끝낸다
  /// (2026-12-09 시험: 버튼 click()만으로는 광고가 계속 재생됨 — 유튜브가 스크립트 클릭을 무시하는 것으로 보임)
  static String get skipClick =>
      "(function(){var r='';var b=document.querySelector('$skipSelector');"
      "if(b){b.click();r+='clicked ';}"
      "var p=document.querySelector('#movie_player.ad-showing');var v=document.querySelector('video.__trip')||document.querySelector('video');"
      "if(p&&v&&isFinite(v.duration)&&v.duration>0){v.currentTime=v.duration;r+='seek-end';}"
      "return r||'none';})();";

  /// 광고 자동 건너뛰기 (2026-12-09 사용자 지시 "건너뛰기 버튼이 나오며 ad가 밝게 됐다, 자동으로 건너뛰기 해라").
  /// 0.25초마다 유튜브 플레이어에 광고 표시(#movie_player.ad-showing)가 있으면 ① 소리 끔 ② 건너뛰기 버튼 click()
  /// ③ 광고 영상을 끝 위치로 옮겨 끝낸다(길이를 아직 모르면 다음 번에 다시). 묶음 광고(2개)도 하나씩 차례로 끝난다.
  /// 끝낸 광고 수 = window.__tripSkips (진단 줄에 표시). 창문 보기·전체 보기 모두 페이지를 열 때 넣는다.
  static String get autoSkipScript =>
      """
(function () {
  if (window.__tripAutoSkip) return;
  window.__tripAutoSkip = true;
  window.__tripSkips = 0;
  var lastSrc = '';
  setInterval(function () {
    var p = document.querySelector('#movie_player.ad-showing');
    if (!p) return;
    var v = p.querySelector('video') || document.querySelector('video');
    if (!v) return;
    v.muted = true;
    var b = document.querySelector('$skipSelector');
    if (b) b.click();
    if (isFinite(v.duration) && v.duration > 0 && v.currentTime < v.duration - 0.1) {
      v.currentTime = v.duration;
      var k = v.src + '|' + v.duration;
      if (k !== lastSrc) { lastSrc = k; window.__tripSkips++; }
    }
  }, $autoSkipIntervalMs);
})();
""";

  /// 광고 확인 간격(ms) — 짧을수록 광고가 덜 보인다
  static const int autoSkipIntervalMs = 250;

  /// 소리 켜기/끄기: coverScript가 0.5초마다 window.__tripSound 를 읽는다. 바로 반영하려고 영상에도 직접 쓴다
  static String soundScript(bool on) =>
      "(function(){window.__tripSound=$on;var v=document.querySelector('video.__trip')||document.querySelector('video');"
      "if(v&&!document.querySelector('#movie_player.ad-showing')){v.muted=${!on};if(v.paused)v.play().catch(function(){});}"
      "return 'sound=$on';})();";

  /// 반복 여부(주소 1개) 넣기 — 페이지를 열 때마다
  static String loopScript(bool loop) => "window.__tripLoop=$loop;'ok'";

  /// Flow 타이머 정지 → 영상 멈춤, 다시 돌면 재생
  static String pauseScript(bool paused) =>
      "(function(){window.__tripPaused=$paused;var v=document.querySelector('video.__trip')||document.querySelector('video');"
      "if(v){if($paused){v.pause();}else if(v.paused){v.play().catch(function(){});}}return 'paused=$paused';})();";

  /// 1초마다 상태: 'AD' 광고 중 / 'END' 영상 끝(다음 주소로) / 'OK'
  static const String stateScript = r"""
(function () {
  if (document.querySelector('#movie_player.ad-showing')) return 'AD';
  var v = document.querySelector('video.__trip') || document.querySelector('video');
  if (window.__tripEnded || (v && !v.loop && v.ended)) return 'END';
  return 'OK';
})();
""";

  /// 'URL 링크 추가' 창의 글: 한 줄에 주소 하나, 빈 줄·# 줄은 건너뜀, 위에서 아래 순서
  static List<String> parseLines(String text) => [
    for (final l in text.split('\n'))
      if (l.trim().isNotEmpty && !l.trim().startsWith('#')) l.trim(),
  ];
}
