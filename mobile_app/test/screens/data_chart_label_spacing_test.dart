import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/screens/data/data_screen.dart';

void main() {
  test('bar value label keeps extra gap above bar top', () {
    const amount = 12000.0;
    const maxY = 14400.0;
    const chartHeight = 216.0;
    const topPadding = 16.0;

    final top = resolveBarValueLabelTop(
      amount: amount,
      maxY: maxY,
      chartHeight: chartHeight,
      topPadding: topPadding,
    );

    final normalized = amount / maxY;
    final barTop = topPadding + (chartHeight * (1 - normalized));
    final oldTop = barTop - 18;

    expect(top, closeTo(oldTop - 8, 0.001));
  });

  test('bar value label top is never negative', () {
    final top = resolveBarValueLabelTop(
      amount: 14400,
      maxY: 14400,
      chartHeight: 216,
      topPadding: 16,
    );

    expect(top, 0);
  });
}
