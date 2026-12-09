import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Trip URL 모드 액자 오른쪽 아래 유리 버튼 묶음 (시험 앱 trip_url_test와 같은 파일, 2026-12-09 사용자 지시).
/// 접혀 있으면 [anchor](AD) 유리 원 1개. 누르면 **AD 원이 위로 늘어나 AD까지 감싼 캡슐 하나**가 되고
/// (v1.18.1 사용자 그림 "펼칠 때 테두리 타원형"), [items]가 위에 나타난다. 다시 누르면 접힌다.
/// 움직임(사용자 참고 영상 화면녹화_20261209_115210.mp4를 초당 15장으로 본 것)을 세로로 옮김. t(0→1):
///  ① 0~[growEnd]: 캡슐이 위로 늘어남 — easeOutBack이라 살짝 더 길어졌다 돌아온다
///  ② [blobStart]~[splitEnd]: AD 자리에서 흰 덩어리가 위로 늘어나며 물방울처럼 잘록해지다 칸마다 끊어져 나뉜다
///     (흰 원들을 흐린 뒤 알파를 세게 자르는 'gooey' 필터 — 가까우면 붙고 멀어지면 끊어진다)
///  ③ [iconStart]~1: 흰 원이 줄며 아이콘이 나타난다
/// 접기는 같은 구간을 거꾸로(아이콘 → 흰 원 → 합쳐지며 AD로 들어감 → 캡슐 줄어듦).
/// 밝기(v1.18.1 사용자 지시 "AD 버튼 지금보다 70% 어둡게, 마우스 올리면 밝게"): 평소 [dimOpacity],
/// 마우스를 올리면 1. 광고 중([GlassDockItem.bright] anchor)은 상태 표시라 늘 밝다.
class GlassDock extends StatefulWidget {
  final double size;
  final bool expanded;
  final GlassDockItem anchor;

  /// 위→아래 순서 (맨 아래가 anchor 바로 위)
  final List<GlassDockItem> items;

  const GlassDock({
    super.key,
    required this.size,
    required this.expanded,
    required this.anchor,
    required this.items,
  });

  /// 아이콘·글자 크기 (지름 대비)
  static const double iconRatio = 0.6, textRatio = 0.34;

  /// 캡슐 안 칸 사이 간격 (지름 대비)
  static const double innerGapRatio = 0.12;

  /// 펼침·접힘 시간
  static const Duration openDuration = Duration(milliseconds: 620),
      closeDuration = Duration(milliseconds: 420);

  /// 구간 (전체 시간 대비)
  static const double growEnd = 0.5,
      blobStart = 0.08,
      splitEnd = 0.68,
      iconStart = 0.66;

  /// 흰 원 지름 (버튼 지름 대비), gooey 흐림 (지름 대비)
  static const double blobRatio = 0.56, gooBlurRatio = 0.14;
  static const Color blob = Color(0xFFFFFFFF);

  /// 평소 밝기 (70% 어둡게), 바뀌는 시간
  static const double dimOpacity = 0.3;
  static const Duration fadeDuration = Duration(milliseconds: 200);

  /// 유리: 위 밝고 아래 어두운 반투명 회색 + 흰 테두리 + 뒤 흐림
  static const Color glassTop = Color(0x8CE9ECF0),
      glassBottom = Color(0x59AEB4BC);
  static const Color rim = Color(0xB3FFFFFF), shine = Color(0x80FFFFFF);
  static const Color iconColor = Color(0xE61C1F24),
      brightColor = Color(0xFFFF9800);
  static const double blurSigma = 6;

  /// Flow ControlColumn.iconSizeFor(접기·펴기 버튼)와 같은 식 (창 크기 → 버튼 지름)
  static double sizeFor(Size screen) {
    const double displayScale = 2 / 3;
    final double width = (screen.width / displayScale - 40).clamp(200.0, 800.0);
    final double height = 24.0 + (screen.height * 0.25).clamp(90.0, 165.0);
    final double ref = width < height ? width : height;
    return ref * 0.28 * (2 / 3) * displayScale;
  }

  /// 다 펼친 캡슐 높이 (anchor + 칸 [count]개)
  static double fullHeight(double size, int count) =>
      size + count * size * (1 + innerGapRatio);

  @override
  State<GlassDock> createState() => _GlassDockState();
}

class GlassDockItem {
  final Key key;
  final String tooltip;
  final Widget icon;
  final VoidCallback? onTap;
  final bool bright;
  const GlassDockItem({
    required this.key,
    required this.tooltip,
    required this.icon,
    this.onTap,
    this.bright = false,
  });
}

class _GlassDockState extends State<GlassDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: GlassDock.openDuration,
    reverseDuration: GlassDock.closeDuration,
    value: widget.expanded ? 1 : 0,
  );
  bool _hover = false;

  static double _seg(double t, double a, double b, [Curve c = Curves.linear]) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void didUpdateWidget(GlassDock old) {
    super.didUpdateWidget(old);
    if (old.expanded != widget.expanded) {
      widget.expanded ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _button(GlassDockItem it, double opacity, double scale) {
    final s = widget.size;
    final color = it.bright ? GlassDock.brightColor : GlassDock.iconColor;
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        // v1.18.2 사용자 지시 "설명 텍스트 제거": 툴팁 없이 이름은 화면 읽기용(Semantics)으로만
        child: Semantics(
          label: it.tooltip,
          button: true,
          child: InkResponse(
            key: it.key,
            onTap: opacity > 0.5 ? it.onTap : null,
            radius: s / 2,
            child: SizedBox.square(
              dimension: s,
              child: Center(
                child: IconTheme(
                  data: IconThemeData(
                    color: color,
                    size: s * GlassDock.iconRatio,
                  ),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      color: color,
                      height: 1,
                      fontSize: s * GlassDock.textRatio,
                      fontWeight: FontWeight.w800,
                      shadows: it.bright
                          ? const [
                              Shadow(color: Color(0xAAFFB300), blurRadius: 6),
                            ]
                          : null,
                    ),
                    child: it.icon,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 유리 캡슐
  Widget _glass({required double w, required double h, required Widget child}) {
    final radius = BorderRadius.circular(w / 2);
    return SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: GlassDock.blurSigma,
            sigmaY: GlassDock.blurSigma,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: GlassDock.rim, width: 1),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [GlassDock.glassTop, GlassDock.glassBottom],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // 유리 윗부분 반사광
                Positioned(
                  left: w * 0.2,
                  right: w * 0.2,
                  top: 1,
                  height: w * 0.32,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(w),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [GlassDock.shine, Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final n = widget.items.length;
    final step = s * (1 + GlassDock.innerGapRatio);
    final full = GlassDock.fullHeight(s, n);
    final bright = _hover || widget.anchor.bright;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedOpacity(
        opacity: bright ? 1 : GlassDock.dimOpacity,
        duration: GlassDock.fadeDuration,
        child: SizedBox(
          width: s,
          height: full,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final grow = _seg(t, 0, GlassDock.growEnd, Curves.easeOutBack);
              final h = math.max(s, s + (full - s) * grow);
              final blobIn = _seg(t, GlassDock.blobStart, 0.3, Curves.easeOut);
              final split = _seg(
                t,
                GlassDock.blobStart,
                GlassDock.splitEnd,
                Curves.easeInOutCubic,
              );
              final iconP = _seg(t, GlassDock.iconStart, 1, Curves.easeOut);
              final r = s * GlassDock.blobRatio / 2 * blobIn * (1 - iconP);
              // 칸 k(아래 1 → 위 n)의 가운데 높이 (캡슐 아래에서)
              double slotY(int k) => s / 2 + k * step;
              final children = <Widget>[];
              if (r > 0.3) {
                // ② 흰 덩어리: AD 가운데에서 출발해 칸마다 위로 퍼진다 — gooey 필터로 붙었다 끊어짐
                final centers = [
                  for (var k = 1; k <= n; k++)
                    s / 2 + (slotY(k) - s / 2) * split,
                ];
                children.add(
                  Positioned.fill(
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        1, 0, 0, 0, 0, //
                        0, 1, 0, 0, 0, //
                        0, 0, 1, 0, 0, //
                        0, 0, 0, 18, -7 * 255,
                      ]),
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: s * GlassDock.gooBlurRatio,
                          sigmaY: s * GlassDock.gooBlurRatio,
                        ),
                        child: CustomPaint(
                          painter: _BlobPainter(centers: centers, radius: r),
                        ),
                      ),
                    ),
                  ),
                );
              }
              if (iconP > 0) {
                for (var i = 0; i < n; i++) {
                  final k = n - i; // items[0]이 맨 위
                  children.add(
                    Positioned(
                      left: 0,
                      bottom: slotY(k) - s / 2,
                      child: _button(widget.items[i], iconP, 0.6 + 0.4 * iconP),
                    ),
                  );
                }
              }
              // anchor(AD) — 캡슐 맨 아래, 늘 보임
              children.add(
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: _button(widget.anchor, 1, 1),
                ),
              );
              // 잉크 효과용 투명 Material (어디에 놓여도 동작)
              return Material(
                type: MaterialType.transparency,
                // 캡슐은 아래 기준으로 늘어나고, 살짝 넘칠 때(easeOutBack) 영역 위로 나가도 잘리지 않게 Stack
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      bottom: 0,
                      width: s,
                      height: h,
                      child: _glass(
                        w: s,
                        h: h,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: math.max(h, full),
                              child: Stack(children: children),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 흰 원들 (아래에서 잰 가운데 높이 [centers], 반지름 [radius]) — 캔버스 아래 기준
class _BlobPainter extends CustomPainter {
  final List<double> centers;
  final double radius;
  _BlobPainter({required this.centers, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = GlassDock.blob;
    for (final c in centers) {
      canvas.drawCircle(Offset(size.width / 2, size.height - c), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.radius != radius || old.centers.toString() != centers.toString();
}
