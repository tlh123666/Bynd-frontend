import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/community/data/checkin_card.dart';

void main() {
  test('encode keeps only selected readings and parses back', () {
    final content = CommunityCheckinCard(
      metrics: [
        const CheckinMetric(key: CheckinMetricKey.sleep, value: '7h42'),
        const CheckinMetric(key: CheckinMetricKey.recovery, value: '57'),
        // 没有读数 / 未勾选的项不进消息
        const CheckinMetric(key: CheckinMetricKey.steps),
        const CheckinMetric(key: CheckinMetricKey.workout, value: '35 min'),
      ],
      note: 'Como foi o seu dia?',
    ).encode();

    expect(content.split('\n').first, CommunityCheckinCard.marker);
    expect(content, contains('Sono · 7h42'));
    expect(content, contains('Recuperação · 57'));
    expect(content, isNot(contains('Passos')));

    final card = CommunityCheckinCard.tryParse(content);
    expect(card, isNotNull);
    expect(card!.metrics.map((m) => m.key), [
      CheckinMetricKey.sleep,
      CheckinMetricKey.recovery,
      CheckinMetricKey.workout,
    ]);
    expect(card.note, 'Como foi o seu dia?');
  });

  test('ordinary text is never treated as a card', () {
    expect(CommunityCheckinCard.tryParse('Oi, tudo bem?'), isNull);
    expect(
      CommunityCheckinCard.tryParse(CommunityCheckinCard.marker),
      isNull,
      reason: 'marker alone has no metric lines',
    );
    expect(
      CommunityCheckinCard.tryParse('${CommunityCheckinCard.marker}\nhello'),
      isNull,
    );
  });

  test('localized labels stay readable on older clients', () {
    final content = CommunityCheckinCard(
      metrics: const [
        CheckinMetric(key: CheckinMetricKey.steps, value: '6.240'),
      ],
    ).encode();
    expect(content, '✓ Check-in de hoje\nPassos · 6.240');
    expect(CommunityCheckinCard.tryParse(content)!.metrics.single.value,
        '6.240');
  });
}
