import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/deadline/deadline_rhythm_template.dart';

void main() {
  test('buildFires returns 7/3/1/0 offsets with given time', () {
    const t = TimeOfDay(hour: 9, minute: 30);
    final fires = DeadlineRhythmTemplate.buildFires(t);
    expect(fires.length, 4);
    expect(fires.map((e) => e['offsetDays']), [7, 3, 1, 0]);
    for (final f in fires) {
      expect(f['hour'], 9);
      expect(f['minute'], 30);
    }
  });

  test('buildReminderPatch is idempotent for same input', () {
    const t = TimeOfDay(hour: 20, minute: 0);
    final a = DeadlineRhythmTemplate.buildReminderPatch(defaultTime: t);
    final b = DeadlineRhythmTemplate.buildReminderPatch(defaultTime: t);
    expect(a['rhythmTemplateId'], DeadlineRhythmTemplate.rhythmTemplateId);
    expect(b['rhythmTemplateId'], DeadlineRhythmTemplate.rhythmTemplateId);
    expect(a['rhythmFires'], b['rhythmFires']);
  });
}
