import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:webview_windows/webview_windows.dart';
import '../widgets/modes/trip_frame.dart';
import '../widgets/modes/trip_window.dart' show TripWindow;
import 'glass_dock.dart';
import 'trip_url_scripts.dart';

/// Trip 모드 창문 안에 URL 영상(유튜브 시청 페이지·영상 파일 주소·웹페이지)을 재생한다 (v1.18.0).
/// 파일 재생(TripWindow·video_player)과 코드가 완전히 따로다 — 액자 그림·유리 모양 수치만 TripWindow 것을 쓴다.
/// - WebView2(webview_windows)로 페이지를 열고 [TripUrlScripts.coverScript]로 영상 하나만 창 가득 남긴다.
/// - 광고는 [TripUrlScripts.autoSkipScript]가 자동으로 넘긴다.
/// - [urls]를 위에서부터 차례로, 끝나면 다음 주소, 마지막 뒤에는 처음으로 (1개면 반복).
/// - [playing]이 false면(Flow 타이머 정지) 그 자리에서 멈춘다.
/// - 액자 오른쪽 아래 유리 버튼 묶음(AD · + · − · 소리, 물방울 펼치기)은 이 모드에만 있다.
class TripUrlWindow extends StatefulWidget {
  final List<String> urls;
  final double width;
  final bool playing;

  /// 유리 버튼 묶음 보이기 (v1.18.4 사용자 지적 "집중모드에서 AD 버튼이 보이고 동작한다" → 집중모드 중에는 뺀다)
  final bool showDock;

  /// 액자를 누르면 (Trip 모드 카운트). v1.18.4부터 바깥 GestureDetector 대신 액자 그림이 받는다
  /// (바깥 GestureDetector는 창문 크기 밖 누름을 버려 액자 밖으로 펼친 버튼이 안 눌린다)
  final VoidCallback? onTap;

  /// 액자 종류·볼록 렌즈·영상 위치(-1~1), 액자를 끌 때 (v1.19.0)
  final TripFrame frame;
  final bool lens;
  final Offset pan;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;

  /// 바뀌면 지금 URL을 멈추고 목록 첫 주소([firstIndex])부터 다시 연다 (설정 '배경' 버튼, v1.21.0)
  final int restartToken;

  const TripUrlWindow({
    super.key,
    required this.urls,
    required this.width,
    this.playing = true,
    this.showDock = true,
    this.onTap,
    this.frame = TripFrame.airplane,
    this.lens = false,
    this.pan = Offset.zero,
    this.onPanUpdate,
    this.onPanEnd,
    this.restartToken = 0,
  });

  /// 재생은 늘 목록 첫 줄부터 (v1.21.0 사용자 지시 "리스트 순번이 변경되도 항상 처음에 있는 것부터") —
  /// 앱을 켤 때·목록이 바뀔 때·'배경' 버튼 때. 마지막 재생 위치는 기억하지 않는다
  static const int firstIndex = 0;

  /// 유리 버튼 묶음 원호 (v1.18.3 사용자 시안 ②, 모두 액자 폭 대비). 사용자 화면 캡처(액자 376px)에서 잰 값:
  /// 액자 오른쪽 아래 곡선 홈의 원 중심 (0.529, 0.771)·반지름 0.388([dockClosedRadius]) —
  /// 접힌 AD는 화살표 1이 가리킨 40°. 펼친 바는 사용자가 빨갛게 표시한 액자 바깥 오른쪽 아래
  /// (반지름 0.515, 36°)로 옮겨 가며 원호를 따라 위·아래로 펼쳐진다.
  /// v1.19.0부터 액자마다 다르므로 수치는 [TripFrame.dockArc]에 있다.
  ///
  /// 펼친 바가 액자 밖으로 나가도 그리고 누를 수 있는 영역 (액자 크기 대비, [_HitBeyondStack])
  static const double dockAreaScale = 1.3;

  /// 상태 확인 간격 (AD 표시·다음 주소로 넘기기)
  static const Duration probeInterval = Duration(seconds: 1);

  @override
  State<TripUrlWindow> createState() => _TripUrlWindowState();
}

class _TripUrlWindowState extends State<TripUrlWindow> {
  final _controller = WebviewController();
  StreamSubscription<LoadingState>? _loadSub;
  Timer? _probe;
  bool _ready = false;
  bool _failed = false;
  int _index = TripUrlWindow.firstIndex;

  /// 지금 재생 중인 목록 순번 (시험용)
  @visibleForTesting
  int get index => _index;
  double _zoom = 1.0;
  bool _sound = false;
  bool _adShowing = false;
  bool _dockOpen = false;
  bool _advancing = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      await _controller.setBackgroundColor(Colors.black);
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      _loadSub = _controller.loadingState.listen((s) {
        if (s == LoadingState.navigationCompleted) _applyScripts();
      });
      _probe = Timer.periodic(TripUrlWindow.probeInterval, (_) => _check());
      if (!mounted) return;
      setState(() => _ready = true);
      await _open();
    } catch (e) {
      debugPrint('Trip URL WebView2 시작 실패: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open() async {
    if (!_ready || widget.urls.isEmpty) return;
    _index = _index.clamp(0, widget.urls.length - 1);
    switch (TripUrlScripts.resolve(widget.urls[_index])) {
      case DirectVideo(:final html):
        await _controller.loadStringContent(html);
      case WebPage(:final url):
        await _controller.loadUrl(url);
    }
  }

  Future<void> _run(String script) async {
    try {
      await _controller.executeScript(script);
    } catch (_) {}
  }

  Future<void> _applyScripts() async {
    await _run(TripUrlScripts.loopScript(widget.urls.length == 1));
    await _run(TripUrlScripts.pauseScript(!widget.playing));
    await _run(TripUrlScripts.autoSkipScript);
    await _run(TripUrlScripts.coverScript);
    await _run(TripUrlScripts.zoomScript(_zoom));
    await _run(TripUrlScripts.panScript(widget.pan));
    await _run(TripUrlScripts.soundScript(_sound));
    _advancing = false;
  }

  Future<void> _check() async {
    if (!_ready || !mounted) return;
    String state;
    try {
      state = '${await _controller.executeScript(TripUrlScripts.stateScript)}';
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final ad = state == 'AD';
    if (ad != _adShowing) setState(() => _adShowing = ad);
    if (state == 'END' && widget.urls.length > 1 && !_advancing) {
      _advancing = true;
      _index = (_index + 1) % widget.urls.length;
      await _open();
    }
  }

  @override
  void didUpdateWidget(TripUrlWindow old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.urls, widget.urls) ||
        old.restartToken != widget.restartToken) {
      _restart();
    } else if (old.playing != widget.playing) {
      _run(TripUrlScripts.pauseScript(!widget.playing));
    }
    if (old.pan != widget.pan) _sendPan();
  }

  /// 지금 URL을 멈추고 목록 첫 주소를 처음부터 다시 연다 (재생·멈춤은 불러온 뒤 타이머를 따른다)
  Future<void> _restart() async {
    _index = TripUrlWindow.firstIndex;
    _advancing = false;
    if (!_ready) return; // 준비 전이면 _init이 첫 주소를 연다
    await _run(TripUrlScripts.pauseScript(true));
    await _open();
  }

  /// 끄는 동안 위치를 페이지로 보낸다. 앞의 것이 끝나기 전에 온 위치는 마지막 것만 보낸다
  bool _panBusy = false;
  Future<void> _sendPan() async {
    if (_panBusy || !_ready) return;
    _panBusy = true;
    Offset sent;
    do {
      sent = widget.pan;
      await _run(TripUrlScripts.panScript(sent));
    } while (mounted && sent != widget.pan);
    _panBusy = false;
  }

  @override
  void dispose() {
    _probe?.cancel();
    _loadSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _setZoom(double z) async {
    setState(() => _zoom = z);
    await _run(TripUrlScripts.zoomScript(z));
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    await _run(TripUrlScripts.soundScript(_sound));
  }

  Widget _dock(double size, double w, double h) {
    return GlassDock(
      size: size,
      area: Size(w, h) * TripUrlWindow.dockAreaScale,
      arc: widget.frame.dockArc(w),
      expanded: _dockOpen,
      anchor: GlassDockItem(
        key: const ValueKey('tripUrlAd'),
        tooltip: _adShowing
            ? '광고 중 — 자동 건너뛰기 (눌러서 바로 건너뛰기)'
            : (_dockOpen ? '접기' : '펼치기 (확대·축소·소리)'),
        bright: _adShowing,
        onTap: _adShowing
            ? () => _run(TripUrlScripts.skipClick)
            : () => setState(() => _dockOpen = !_dockOpen),
        icon: const Text('AD'),
      ),
      // 위→아래 AD · 소리 · − · + (시안 ②)
      items: [
        GlassDockItem(
          key: const ValueKey('tripUrlSound'),
          tooltip: _sound ? '소리 끄기' : '소리 켜기',
          bright: _sound,
          onTap: _toggleSound,
          icon: Icon(_sound ? Icons.volume_up : Icons.volume_off),
        ),
        GlassDockItem(
          key: const ValueKey('tripUrlZoomOut'),
          tooltip: '축소 ${(_zoom * 100).round()}%',
          onTap: _zoom <= TripUrlScripts.minZoom
              ? null
              : () => _setZoom(TripUrlScripts.nextZoom(_zoom, false)),
          icon: const Icon(Icons.remove),
        ),
        GlassDockItem(
          key: const ValueKey('tripUrlZoomIn'),
          tooltip: '확대 ${(_zoom * 100).round()}%',
          onTap: _zoom >= TripUrlScripts.maxZoom
              ? null
              : () => _setZoom(TripUrlScripts.nextZoom(_zoom, true)),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / widget.frame.aspectRatio;
    final btn = GlassDock.sizeFor(MediaQuery.sizeOf(context));
    // v1.18.4: 바깥 = 영역 밖 누름도 받는 Stack. 창문(w×h)이 크기를 정하고, 유리 버튼 묶음은 그 위에
    // 액자보다 넓은 영역(dockAreaScale)으로 겹쳐 그린다 → 사이드바·집중모드 화면 아래에 그대로 깔린다
    // (v1.18.3 위층 OverlayPortal은 모든 화면 위에 그려져 사이드바·집중모드 위로 AD가 보였다).
    return _HitBeyondStack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          width: w,
          height: h,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. 유리 모양으로 자른 웹 화면 — 누름은 받지 않고(카운트는 액자가 받음) 화면만 보인다
              TripGlass(
                frame: widget.frame,
                lens: widget.lens,
                child: IgnorePointer(
                  child: _ready && !_failed
                      ? Webview(_controller)
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: TripWindow.skyColors,
                              stops: TripWindow.skyStops,
                            ),
                          ),
                        ),
                ),
              ),
              // 2. 액자 (유리 부분은 투명). 그림이 영역 전체라 누르면 Trip 모드 카운트가 오른다
              GestureDetector(
                onTap: widget.onTap,
                onPanUpdate: widget.onPanUpdate,
                onPanEnd: widget.onPanEnd,
                child: Image.asset(widget.frame.asset, fit: BoxFit.fill),
              ),
            ],
          ),
        ),
        // 3. 오른쪽 아래 곡선 홈의 유리 버튼 묶음 (펼치면 액자 밖으로 나간다). 집중모드 중에는 없음
        if (widget.showDock)
          Positioned(left: 0, top: 0, child: _dock(btn, w, h)),
      ],
    );
  }
}

/// 자기 크기 밖의 누름도 자식에게 넘기는 Stack — 액자 밖으로 펼친 유리 버튼이 눌리게 한다.
/// (보통 RenderBox는 자기 크기 밖 누름을 버린다. 부모(TripModeView의 Center)는 화면 전체라 위치를 그대로 넘긴다)
class _HitBeyondStack extends Stack {
  const _HitBeyondStack({super.clipBehavior, super.children});

  @override
  RenderStack createRenderObject(BuildContext context) => _RenderHitBeyondStack(
    alignment: alignment,
    textDirection: textDirection ?? Directionality.maybeOf(context),
    fit: fit,
    clipBehavior: clipBehavior,
  );
}

class _RenderHitBeyondStack extends RenderStack {
  _RenderHitBeyondStack({
    super.alignment,
    super.textDirection,
    super.fit,
    super.clipBehavior,
  });

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hitTestChildren(result, position: position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}
