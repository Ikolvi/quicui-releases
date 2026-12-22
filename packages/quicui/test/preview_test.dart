import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quicui/quicui.dart';

const name = 'preview-abcdefghijklmnopqrstuv01';
const link = 'quicui-com.acme.my-shop://$name';

/// The routes the app's own router was asked for.
final routes = <String?>[];

Widget app() => QuicUIPreview(
  child: WidgetsApp(
    color: const Color(0xFF000000),
    onGenerateRoute: (s) {
      routes.add(s.name);
      return s.name == '/'
          ? PageRouteBuilder<void>(
              settings: s,
              pageBuilder: (_, _, _) => const Text('home'),
            )
          : null;
    },
  ),
);

/// What the widget asked the updater to do.
final calls = <String>[];

void updater({String? track, bool engine = true, Object? update = 7}) {
  var now = track;
  QuicUIPreview.updater = (
    track: () => now,
    settle: () async => calls.add('settle'),
    setTrack: (t) {
      calls.add('track $t');
      if (engine) now = t;
      return engine;
    },
    update: () async {
      calls.add('update');
      if (update is Exception) throw update;
      return update as int?;
    },
  );
}

void main() {
  setUp(() {
    QuicUIPreview.reset();
    routes.clear();
    calls.clear();
    updater();
  });

  testWidgets(
    'a link while the app runs asks first, then follows the preview',
    (tester) async {
      await tester.pumpWidget(app());
      expect(await tester.binding.handlePushRoute(link), isTrue);
      await tester.pump();
      expect(find.text('Try a preview of this app?'), findsOneWidget);
      expect(calls, isEmpty, reason: 'nothing before the consent');
      expect(routes, ['/'], reason: "the app's router never sees the link");

      await tester.tap(find.text('Try the preview'));
      await tester.pumpAndSettle();
      expect(calls, ['settle', 'track $name', 'update']);
      expect(find.textContaining('The preview is ready.'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(find.text('Preview'), findsNothing);
      expect(find.text('home'), findsOneWidget);

      // The same link again: leave.
      await tester.binding.handlePushRoute(link);
      await tester.pump();
      await tester.tap(find.text('Leave preview'));
      await tester.pumpAndSettle();
      expect(calls.last, 'track null');
      expect(find.textContaining('You left the preview.'), findsOneWidget);
    },
  );

  testWidgets('Android starts the app with the link: the app opens at home', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = link;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(app());
    expect(find.text('Try a preview of this app?'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
    expect(calls, isEmpty);
    // Android's back button answers no, and the app keeps its page.
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pump();
    expect(find.text('Try a preview of this app?'), findsNothing);
    expect(calls, isEmpty);
    // The launch link is asked once, also when the app rebuilds its root.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(find.text('Try a preview of this app?'), findsNothing);
  });

  testWidgets('hostile links ask nothing and choose no screen', (tester) async {
    await tester.pumpWidget(app());
    for (final bad in [
      'quicui-com.acme.my-shop://a/admin',
      'quicui-com.acme.my-shop://preview-short',
      'quicui-com.acme.my-shop://$name/admin',
      'quicui-com.acme.my-shop://$name?x=1',
      'quicui-com.acme.my-shop://$name#x',
      'quicui-com.acme.my-shop://user@$name',
    ]) {
      expect(await tester.binding.handlePushRoute(bad), isTrue, reason: bad);
      await tester.pump();
      expect(find.text('Try a preview of this app?'), findsNothing);
    }
    expect(routes, ['/']);
    expect(calls, isEmpty);
    expect(QuicUIPreview.open('https://acme.example/$name'), isFalse);
    expect(QuicUIPreview.open('javascript:$name'), isFalse);
  });

  testWidgets('a launch with a hostile path does not build the app', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue =
        'quicui-com.acme.my-shop://a/admin';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(app());
    expect(routes, isEmpty);
    expect(find.text('This link is not valid'), findsOneWidget);
  });

  testWidgets('a preview that is gone, or no connection: the old track again', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    for (final (update, text) in [
      (null, 'not available'),
      (const QuicUIUpdateException(UpdateError.network), 'No connection'),
      (const QuicUIUpdateException(UpdateError.licence), '(licence)'),
    ]) {
      calls.clear();
      updater(track: 'beta', update: update);
      QuicUIPreview.open(link);
      await tester.pump();
      await tester.tap(find.text('Try the preview'));
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
      expect(calls.last, 'track beta');
      await tester.tap(find.text('OK'));
      await tester.pump();
    }
    updater(engine: false);
    QuicUIPreview.open(link);
    await tester.pump();
    await tester.tap(find.text('Try the preview'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cannot show previews'), findsOneWidget);
  });

  testWidgets('the question meets the accessibility guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    QuicUIPreview.open(link);
    await tester.pumpWidget(app());
    for (final dark in [false, true]) {
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    expect(
      find.semantics.byLabel('home'),
      findsNothing,
      reason: 'a screen reader stays in the question',
    );
    handle.dispose();
  });
}
