import 'package:flutter/material.dart';

/// 목표 박스의 한 줄 글 입력칸 (2026-11-30 사용자 지시 "목표 [텍스트 입력] 날짜 누적 수량 카운터").
/// 폭이 고정이고 긴 글은 칸 안에서 옆으로 움직인다.
class TargetNameField extends StatelessWidget {
  const TargetNameField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  static const hint = '텍스트 입력';
  static const double width = 110;
  static const double fontSize = 13;

  // 기본 글자 간격(0.5)이면 힌트가 칸에서 잘린다
  static const _textStyle = TextStyle(
    color: Colors.white,
    fontSize: fontSize,
    letterSpacing: 0,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: _textStyle,
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: _textStyle.copyWith(color: Colors.white54),
          filled: true,
          fillColor: Colors.black.withValues(alpha: 0.3),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 5,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
