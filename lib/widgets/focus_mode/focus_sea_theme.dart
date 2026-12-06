import 'package:flutter/material.dart';

/// 집중모드 '깊은 바다' 배경의 색 묶음 (v1.13.0, 2026-12-06 사용자 지시
/// "클릭할 때마다 컬러를 변경"). 글을 넘길 때마다 다음 테마로 0.7초 동안 부드럽게 바뀐다.
/// 모두 어두운 바탕을 지켜 글이 잘 보이게 한다.
@immutable
class SeaTheme {
  /// 바탕 세로 그라데이션 (위 → 가운데 → 아래)
  final List<Color> gradient;

  /// 흐린 빛 3개 색 (왼쪽 아래, 오른쪽 아래, 위 가운데)
  final List<Color> blobs;

  /// 글 빛·가운데 빛 색
  final Color glow;

  /// 물결선 색
  final Color line;

  const SeaTheme({
    required this.gradient,
    required this.blobs,
    required this.glow,
    required this.line,
  });

  static SeaTheme lerp(SeaTheme a, SeaTheme b, double t) => SeaTheme(
        gradient: [
          for (int i = 0; i < a.gradient.length; i++)
            Color.lerp(a.gradient[i], b.gradient[i], t)!,
        ],
        blobs: [
          for (int i = 0; i < a.blobs.length; i++)
            Color.lerp(a.blobs[i], b.blobs[i], t)!,
        ],
        glow: Color.lerp(a.glow, b.glow, t)!,
        line: Color.lerp(a.line, b.line, t)!,
      );

  @override
  bool operator ==(Object other) =>
      other is SeaTheme &&
      other.glow == glow &&
      other.line == line &&
      _same(other.gradient, gradient) &&
      _same(other.blobs, blobs);

  static bool _same(List<Color> a, List<Color> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(glow, line, Object.hashAll(gradient),
      Object.hashAll(blobs));
}

/// 테마 사이를 부드럽게 바꾸는 Tween
class SeaThemeTween extends Tween<SeaTheme> {
  SeaThemeTween({super.begin, super.end});

  @override
  SeaTheme lerp(double t) => SeaTheme.lerp(begin ?? end!, end!, t);
}

/// 글마다 돌아가며 쓰는 테마 (첫 장 = Figma A안 원래 색)
const List<SeaTheme> seaThemes = [
  SeaTheme( // 바다 파랑
    gradient: [Color(0xFF0B2147), Color(0xFF071A33), Color(0xFF030B18)],
    blobs: [Color(0xFF1E6FB8), Color(0xFF13A3B8), Color(0xFF3A5BD9)],
    glow: Color(0xFF4FC3F7),
    line: Color(0xFF7FD8FF),
  ),
  SeaTheme( // 청록
    gradient: [Color(0xFF08302F), Color(0xFF06201F), Color(0xFF021010)],
    blobs: [Color(0xFF13A38F), Color(0xFF1EB8A6), Color(0xFF2A7FB8)],
    glow: Color(0xFF26E0C6),
    line: Color(0xFF7FFFE6),
  ),
  SeaTheme( // 보라
    gradient: [Color(0xFF24104A), Color(0xFF180B33), Color(0xFF0A0418)],
    blobs: [Color(0xFF7B3FD9), Color(0xFFB83FB8), Color(0xFF4A3AD9)],
    glow: Color(0xFFB388FF),
    line: Color(0xFFD1B3FF),
  ),
  SeaTheme( // 남색 밤
    gradient: [Color(0xFF0D1240), Color(0xFF080B2A), Color(0xFF030512)],
    blobs: [Color(0xFF3A4FD9), Color(0xFF5C6BC0), Color(0xFF1E3FB8)],
    glow: Color(0xFF8C9EFF),
    line: Color(0xFFA8B6FF),
  ),
  SeaTheme( // 에메랄드
    gradient: [Color(0xFF0B3322), Color(0xFF072217), Color(0xFF02100A)],
    blobs: [Color(0xFF1EB86F), Color(0xFF13B88A), Color(0xFF2F9E5A)],
    glow: Color(0xFF69F0AE),
    line: Color(0xFFA5FFD0),
  ),
  SeaTheme( // 자홍
    gradient: [Color(0xFF3A0D33), Color(0xFF260822), Color(0xFF10030F)],
    blobs: [Color(0xFFD93FA8), Color(0xFFB83F7B), Color(0xFF7B3FD9)],
    glow: Color(0xFFFF80CB),
    line: Color(0xFFFFB3E0),
  ),
  SeaTheme( // 노을 주황
    gradient: [Color(0xFF2E1A0B), Color(0xFF1F1107), Color(0xFF0D0703)],
    blobs: [Color(0xFFD9873F), Color(0xFFB8653F), Color(0xFFD9B83F)],
    glow: Color(0xFFFFB74D),
    line: Color(0xFFFFD9A0),
  ),
];
