import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// 유리 버튼이 놓이는 원호 (v1.18.3 사용자 시안 ② "액자 오른쪽 아래 홈(타원)을 따라 위·아래로 펼침").
/// 각도는 라디안, 화면 좌표(y 아래로)라 각도가 커질수록 아래·왼쪽으로 간다.
class DockArc {
  /// 원 중심 (GlassDock 영역 안 좌표)
  final Offset center;

  /// 접힘: AD 한 개 자리
  final double closedRadius, closedAngle;

  /// 펼침: 바 가운데 자리
  final double openRadius, openAngle;
  const DockArc({
    required this.center,
    required this.closedRadius,
    required this.closedAngle,
    required this.openRadius,
    required this.openAngle,
  });

  Offset point(double radius, double angle) =>
      center + Offset(math.cos(angle), math.sin(angle)) * radius;
}

/// Trip URL 모드 액자 오른쪽 아래 유리 버튼 묶음 (2026-12-09 사용자 지시).
/// 접혀 있으면 [anchor](AD) 유리 원 1개가 [DockArc]의 접힘 자리에 있다. 누르면 **원호를 따라 휜 캡슐 하나**가
/// 위·아래로 늘어나며 펼침 자리로 옮겨 가고, 위→아래 AD · [items] 순서로 놓인다. 다시 누르면 거꾸로 접힌다.
/// 움직임(사용자 참고 영상 화면녹화_20261209_115210.mp4를 초당 15장으로 본 것)을 원호 위로 옮김. t(0→1):
///  ① 0~[growEnd]: 캡슐이 위·아래로 늘어나며 펼침 자리로 이동 — 길이는 easeOutBack이라 살짝 더 길어졌다 돌아온다
///  ② [blobStart]~[splitEnd]: 가운데에서 흰 덩어리가 원호를 따라 퍼지며 물방울처럼 잘록해지다 칸마다 끊어진다
///     (흰 원들을 흐린 뒤 알파를 세게 자르는 'gooey' 필터 — 가까우면 붙고 멀어지면 끊어진다)
///  ③ [iconStart]~1: 흰 원이 줄며 아이콘이 나타난다
/// 밝기(v1.18.1 사용자 지시 "AD 버튼 지금보다 70% 어둡게, 마우스 올리면 밝게"): 평소 [dimOpacity],
/// 캡슐 위에 마우스를 올리면 1. 광고 중([GlassDockItem.bright] anchor)은 상태 표시라 늘 밝다.
/// 영역([area]) 전체를 차지하지만 캡슐 밖은 누름·마우스를 받지 않는다(뒤의 액자가 받음).
class GlassDock extends StatefulWidget {
  final double size;
  final bool expanded;
  final GlassDockItem anchor;

  /// 위→아래 순서 (anchor 바로 아래부터)
  final List<GlassDockItem> items;
  final Size area;
  final DockArc arc;

  const GlassDock({
    super.key,
    required this.size,
    required this.expanded,
    required this.anchor,
    required this.items,
    required this.area,
    required this.arc,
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

  /// 반사광: 캡슐 안쪽(원 중심 쪽) 가장자리에서 띄운 거리·굵기 (지름 대비)
  static const double shineInsetRatio = 0.22, shineWidthRatio = 0.12;

  /// Flow ControlColumn.iconSizeFor(접기·펴기 버튼)와 같은 식 (창 크기 → 버튼 지름)
  static double sizeFor(Size screen) {
    const double displayScale = 2 / 3;
    final double width = (screen.width / displayScale - 40).clamp(200.0, 800.0);
    final double height = 24.0 + (screen.height * 0.25).clamp(90.0, 165.0);
    final double ref = width < height ? width : height;
    return ref * 0.28 * (2 / 3) * displayScale;
  }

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

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final n = widget.items.length;
    final arc = widget.arc;
    final step = s * (1 + GlassDock.innerGapRatio);
    final bright = _hover || widget.anchor.bright;
    return SizedBox.fromSize(
      size: widget.area,
      child: AnimatedOpacity(
        opacity: bright ? 1 : GlassDock.dimOpacity,
        duration: GlassDock.fadeDuration,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final grow = _seg(t, 0, GlassDock.growEnd, Curves.easeOutBack);
            final move = _seg(t, 0, GlassDock.growEnd, Curves.easeInOut);
            final radius =
                ui.lerpDouble(arc.closedRadius, arc.openRadius, move)!;
            final mid = ui.lerpDouble(arc.closedAngle, arc.openAngle, move)!;
            final stepAngle = step / radius;
            final half = math.max(0.0, n / 2 * stepAngle * grow);
            final blobIn = _seg(t, GlassDock.blobStart, 0.3, Curves.easeOut);
            final split = _seg(
              t,
              GlassDock.blobStart,
              GlassDock.splitEnd,
              Curves.easeInOutCubic,
            );
            final iconP = _seg(t, GlassDock.iconStart, 1, Curves.easeOut);
            final r = s * GlassDock.blobRatio / 2 * blobIn * (1 - iconP);
            // 칸 k(0 = AD 맨 위 … n = 맨 아래)의 가운데 — 가운데에서 출발해 split만큼 제자리로 퍼진다
            Offset slot(int k, double spread) =>
                arc.point(radius, mid + (k - n / 2) * stepAngle * spread);
            final capsule =
                _capsulePath(arc.center, radius, mid - half, mid + half, s);
            Widget at(Offset c, Widget child) =>
                Positioned(left: c.dx - s / 2, top: c.dy - s / 2, child: child);
            final children = <Widget>[
              // 유리 캡슐 (뒤 흐림 + 색 + 테두리 + 반사광) — 캡슐 모양만 누름을 받는다
              Positioned.fill(
                child: ClipPath(
                  clipper: _PathClipper(capsule),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: GlassDock.blurSigma,
                      sigmaY: GlassDock.blurSigma,
                    ),
                    child: CustomPaint(
                      painter: _GlassPainter(
                        capsule: capsule,
                        shine: _arcPath(
                          arc.center,
                          radius - s / 2 + s * GlassDock.shineInsetRatio,
                          mid - half,
                          mid + half,
                        ),
                        shineWidth: s * GlassDock.shineWidthRatio,
                      ),
                    ),
                  ),
                ),
              ),
            ];
            if (r > 0.3) {
              children.add(
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipPath(
                      clipper: _PathClipper(capsule),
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
                            painter: _BlobPainter(
                              centers: [
                                for (var k = 1; k <= n; k++) slot(k, split),
                              ],
                              radius: r,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            if (iconP > 0) {
              for (var i = 0; i < n; i++) {
                children.add(
                  at(
                    slot(i + 1, 1),
                    _button(widget.items[i], iconP, 0.6 + 0.4 * iconP),
                  ),
                );
              }
            }
            // anchor(AD) — 늘 보임, 펼치면 맨 위 칸으로
            children.add(at(slot(0, split), _button(widget.anchor, 1, 1)));
            return Material(
              type: MaterialType.transparency,
              // 영역은 넓지만 누름·마우스는 캡슐·버튼에서만 (deferToChild)
              child: MouseRegion(
                hitTestBehavior: HitTestBehavior.deferToChild,
                onEnter: (_) => setState(() => _hover = true),
                onExit: (_) => setState(() => _hover = false),
                child: Stack(clipBehavior: Clip.none, children: children),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 중심 [c], 반지름 [r]의 원호 a0→a1
Path _arcPath(Offset c, double r, double a0, double a1) => Path()
  ..addArc(Rect.fromCircle(center: c, radius: r), a0, a1 - a0);

/// 원호를 따라 휜 캡슐 (굵기 [w], 양 끝 둥글게). a0 == a1이면 원 하나
Path _capsulePath(Offset c, double radius, double a0, double a1, double w) {
  Offset on(double a) => c + Offset(math.cos(a), math.sin(a)) * radius;
  final h = w / 2;
  return Path()
    ..arcTo(Rect.fromCircle(center: c, radius: radius + h), a0, a1 - a0, true)
    ..arcTo(Rect.fromCircle(center: on(a1), radius: h), a1, math.pi, false)
    ..arcTo(Rect.fromCircle(center: c, radius: radius - h), a1, a0 - a1, false)
    ..arcTo(Rect.fromCircle(center: on(a0), radius: h), a0 + math.pi, math.pi, false)
    ..close();
}

class _PathClipper extends CustomClipper<Path> {
  final Path path;
  _PathClipper(this.path);
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_PathClipper old) => old.path != path;
}

class _GlassPainter extends CustomPainter {
  final Path capsule, shine;
  final double shineWidth;
  _GlassPainter({
    required this.capsule,
    required this.shine,
    required this.shineWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final b = capsule.getBounds();
    canvas.drawPath(
      capsule,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GlassDock.glassTop, GlassDock.glassBottom],
        ).createShader(b),
    );
    canvas.drawPath(
      shine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = shineWidth
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shineWidth / 2)
        ..color = GlassDock.shine,
    );
    canvas.drawPath(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = GlassDock.rim,
    );
  }

  @override
  bool hitTest(Offset position) => capsule.contains(position);

  @override
  bool shouldRepaint(_GlassPainter old) => true;
}

/// 흰 원들 (가운데 [centers], 반지름 [radius])
class _BlobPainter extends CustomPainter {
  final List<Offset> centers;
  final double radius;
  _BlobPainter({required this.centers, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = GlassDock.blob;
    for (final c in centers) {
      canvas.drawCircle(c, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => true;
}
