import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quicui/quicui.dart';

void main() {
  test(
    'without the QuicUI engine the API reports nothing and never throws',
    () async {
      expect(QuicUI.isAvailable, isFalse);
      expect(QuicUI.currentPatch, isNull);
      expect(QuicUI.nextPatch, isNull);
      expect(await Future.wait([QuicUI.update(), QuicUI.update()]), [
        null,
        null,
      ]);
      final events = <int>[];
      final sub = QuicUI.updates.listen(events.add);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(events, isEmpty);
    },
  );

  test('newer API reports nothing without engine support', () async {
    expect(QuicUI.patchLabel, isNull);
    expect(QuicUI.dropped, isNull);
    expect(QuicUI.track, isNull);
    expect(QuicUI.setTrack('beta'), isFalse);
    expect(() => QuicUI.setTrack('Beta!'), throwsArgumentError);
    expect(await QuicUI.status.toList(), isEmpty);
    expect(await QuicUI.installPatchFile('/nowhere.quicui'), isNull);
    expect(await QuicUI.installPatchBytes(Uint8List(4)), isNull);
  });

  test('the updater state decodes', () {
    final info = QuicUI.parseInfo(
      '{"release":"0123456789abcdef","patch":3,"next":null,"track":"qa",'
      '"dropped":{"patch":2,"reason":"crashed"},'
      '"status":{"phase":2,"value":4,"got":50,"total":200}}',
    );
    expect(QuicUI.labelOf(info, 3), '0123456789abcdef+3');
    expect(QuicUI.labelOf(info, null), '0123456789abcdef');
    expect(QuicUI.labelOf(null, 3), 'patch 3');
    expect(QuicUI.droppedOf(info).toString(), 'DroppedPatch(2, crashed)');
    final s = QuicUI.statusOf(info)!;
    expect([s.phase, s.patch, s.progress], [UpdatePhase.downloading, 4, 0.25]);
    final failed = QuicUI.statusOf(
      QuicUI.parseInfo('{"status":{"phase":5,"value":-1,"got":0,"total":0}}'),
    )!;
    expect(
      [failed.phase, failed.error, failed.patch],
      [UpdatePhase.failed, UpdateError.network, null],
    );
    expect(QuicUI.parseInfo('not json'), isNull);
    expect(
      QuicUI.droppedOf(
        QuicUI.parseInfo('{"dropped":{"patch":1,"reason":"new"}}'),
      ),
      isNull,
    );
  });

  test('apply on minimize: only with a waiting patch, critical when asked', () {
    final normal = QuicUI.parseInfo('{"next":3,"critical":false}');
    final critical = QuicUI.parseInfo('{"next":3,"critical":true}');
    final none = QuicUI.parseInfo('{"next":null,"critical":false}');
    expect(QuicUI.appliesOnMinimize(ApplyOnMinimize.always, normal), isTrue);
    expect(QuicUI.appliesOnMinimize(ApplyOnMinimize.critical, normal), isFalse);
    expect(
      QuicUI.appliesOnMinimize(ApplyOnMinimize.critical, critical),
      isTrue,
    );
    expect(QuicUI.appliesOnMinimize(ApplyOnMinimize.off, critical), isFalse);
    expect(QuicUI.appliesOnMinimize(ApplyOnMinimize.always, none), isFalse);
    expect(QuicUI.appliesOnMinimize(ApplyOnMinimize.always, null), isFalse);
    // Without the engine: nothing to apply, nothing to ask.
    QuicUI.applyOnMinimize = ApplyOnMinimize.always;
    expect(QuicUI.nextPatchCritical, isFalse);
    expect(QuicUI.storeUpdateRequired, isFalse);
  });
}
