import 'package:flow/widgets/slide_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// v1.18.4 사용자 지시 "끝장·알아차림 리스트 슬라이드 서서히 밀려나오고, 서서히 들어오는 효과"
void main() {
  testWidgets('SlidePanel: 가장자리에서 서서히 나오고, 닫으면 서서히 들어간 뒤 없어진다', (t) async {
    var show = false;
    late StateSetter set;
    await t.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, s) {
            set = s;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: SlidePanel(
                    show: show,
                    fromRight: true,
                    child: const SizedBox(width: 200, key: ValueKey('panel')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    final panel = find.byKey(const ValueKey('panel'));
    double shift() => t
        .widget<FractionalTranslation>(
          find.descendant(
            of: find.byType(SlidePanel),
            matching: find.byType(FractionalTranslation),
          ),
        )
        .translation
        .dx;
    expect(panel, findsNothing);

    set(() => show = true);
    await t.pump();
    await t.pump(SlidePanel.openDuration ~/ 2);
    expect(panel, findsOneWidget);
    expect(shift(), inExclusiveRange(0.0, 1.0), reason: '오른쪽 밖에서 들어오는 중');
    await t.pumpAndSettle();
    expect(shift(), 0.0);

    set(() => show = false);
    await t.pump();
    await t.pump(SlidePanel.closeDuration ~/ 2);
    expect(panel, findsOneWidget, reason: '들어가는 동안은 보인다');
    expect(shift(), greaterThan(0.0));
    await t.pumpAndSettle();
    expect(panel, findsNothing);
  });
}
