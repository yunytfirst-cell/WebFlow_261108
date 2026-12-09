import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Flow Trip URL 모드 액자 오른쪽 아래 유리 버튼 묶음 (시험 앱 trip_url_test에서 옮김, 2026-12-09 사용자 지시: 투명 유리 원형 버튼, 접혀 있으면 [anchor](AD) 1개,
/// 누르면 유리 원이 물방울처럼 위로 늘어나며 [items]가 펼쳐지고 다시 누르면 접힌다).
/// 움직임(사용자 참고 영상 화면녹화_20261209_115210.mp4 — 탭 바 버튼에서 물방울이 튀어나와 알약으로 늘어나고
/// 흰 점이 아이콘으로 바뀜, 접을 땐 거꾸로)을 세로로 옮김. 시간 t(0→1) 구간:
///  ① [dropEnd]까지: 작은 유리 물방울이 anchor에서 위로 튀어 올라 알약 자리 맨 아래에서 지름 크기가 됨
///  ② [growStart]~[growEnd]: 알약이 위로 늘어남(easeOutBack), 폭은 가운데쯤 [neckRatio]만큼 잘록 → 출렁이는 물방울 느낌
///  ③ [blobStart]~[blobEnd]: 칸마다 흰 점이 커짐 ④ [iconStart]~1: 흰 점이 줄며 아이콘이 나타남
/// 접기는 같은 구간을 거꾸로(흰 점 → 알약 줄어듦 → 물방울이 anchor로 들어감).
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

  /// 버튼 사이 간격 (지름 대비, Flow ControlColumn.gapRatio)
  static const double gapRatio = 0.34;

  /// 아이콘·글자 크기 (지름 대비)
  static const double iconRatio = 0.6, textRatio = 0.34;

  /// 펼침·접힘 시간
  static const Duration openDuration = Duration(milliseconds: 520),
      closeDuration = Duration(milliseconds: 360);

  /// 늘어나는 도중 폭이 잘록해지는 정도
  static const double neckRatio = 0.16;

  /// 구간 (전체 시간 대비)
  static const double dropEnd = 0.22,
      growStart = 0.2,
      growEnd = 0.6,
      blobStart = 0.45,
      blobEnd = 0.72,
      iconStart = 0.7;

  /// 흰 점 지름 (버튼 지름 대비), 알약 안 칸 사이 간격 (지름 대비)
  static const double blobRatio = 0.5, innerGapRatio = 0.12;
  static const Color blob = Color(0xF2FFFFFF);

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

  /// 다 펼친 알약 높이 / 전체 높이(anchor + 간격 + 알약)
  static double pillHeight(double size, int count) =>
      size * count + size * innerGapRatio * (count - 1);
  static double fullHeight(double size, int count) =>
      size * (1 + gapRatio) + pillHeight(size, count);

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
        child: Tooltip(
          message: it.tooltip,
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

  /// 유리 모양 (원·알약 공통)
  Widget _glass({required double w, required double h, Widget? child}) {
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
                  height: math.min(h, w) * 0.32,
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
                ?child,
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
    final gap = s * GlassDock.gapRatio;
    final inner = s * GlassDock.innerGapRatio;
    final pillMax = GlassDock.pillHeight(s, n);
    final full = GlassDock.fullHeight(s, n);
    return SizedBox(
      width: s,
      height: full,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final children = <Widget>[];
          if (t > 0 && t < GlassDock.dropEnd) {
            // ① 물방울: anchor 가운데 → 알약 맨 아래 칸 가운데, 지름 0.3s → s
            final e = _seg(t, 0, GlassDock.dropEnd, Curves.easeOutCubic);
            final d = s * (0.3 + 0.7 * e);
            final cy = s / 2 + (s + gap) * e; // 아래에서부터 가운데 높이
            children.add(
              Positioned(
                left: (s - d) / 2,
                bottom: cy - d / 2,
                child: _glass(w: d, h: d),
              ),
            );
          } else if (t >= GlassDock.dropEnd) {
            final g = _seg(
              t,
              GlassDock.growStart,
              GlassDock.growEnd,
              Curves.easeOutBack,
            );
            final gl = _seg(t, GlassDock.growStart, GlassDock.growEnd);
            final h = math.max(s, s + (pillMax - s) * g);
            final w = s * (1 - GlassDock.neckRatio * math.sin(math.pi * gl));
            final blobP = _seg(
              t,
              GlassDock.blobStart,
              GlassDock.blobEnd,
              Curves.easeOutBack,
            );
            final iconP = _seg(t, GlassDock.iconStart, 1, Curves.easeOut);
            final slots = <Widget>[];
            for (var i = 0; i < n; i++) {
              final k = n - 1 - i; // 아래에서 몇 번째 칸
              final cy = s / 2 + k * (s + inner);
              final bd = s * GlassDock.blobRatio * blobP * (1 - iconP);
              if (bd > 0.5) {
                slots.add(
                  Positioned(
                    left: (w - bd) / 2,
                    bottom: cy - bd / 2,
                    child: Container(
                      width: bd,
                      height: bd,
                      decoration: const BoxDecoration(
                        color: GlassDock.blob,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }
              if (iconP > 0) {
                slots.add(
                  Positioned(
                    left: (w - s) / 2,
                    bottom: cy - s / 2,
                    child: _button(widget.items[i], iconP, 0.6 + 0.4 * iconP),
                  ),
                );
              }
            }
            children.add(
              Positioned(
                left: (s - w) / 2,
                bottom: s + gap,
                child: _glass(
                  w: w,
                  h: h,
                  child: Stack(clipBehavior: Clip.none, children: slots),
                ),
              ),
            );
          }
          // anchor(AD) — 늘 보임
          children.add(
            Positioned(
              left: 0,
              bottom: 0,
              child: _glass(w: s, h: s, child: _button(widget.anchor, 1, 1)),
            ),
          );
          // 잉크 효과용 투명 Material (어디에 놓여도 동작)
          return Material(
            type: MaterialType.transparency,
            child: Stack(clipBehavior: Clip.none, children: children),
          );
        },
      ),
    );
  }
}
