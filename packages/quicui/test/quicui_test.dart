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
}
