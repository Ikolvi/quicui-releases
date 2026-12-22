part of '../quicui.dart';

/// Lets testers open previews (`quicui patch --preview`): put it around the whole app.
///
/// ```dart
/// void main() => runApp(const QuicUIPreview(child: MyApp()));
/// ```
///
/// A tester scans the preview's QR code and taps "Open in app". The app then asks for consent, downloads the
/// preview, and shows it from its next start. Opening the same link again offers to leave. Nothing changes without
/// the tester's tap, and a preview is checked like every patch (your signature, licence, release).
///
/// The app needs its preview link in the store release: run `quicui init` again to add it. Without the QuicUI engine
/// (debug runs) the question appears and says that this build cannot show previews.
class QuicUIPreview extends StatefulWidget {
  const QuicUIPreview({super.key, required this.child});

  /// The app.
  final Widget child;

  /// For apps that receive links themselves (the app_links package, or Flutter's deep linking turned off): pass each
  /// link here first. Returns true for a QuicUI link, which the app must then ignore.
  static bool open(String link) {
    if (!link.toLowerCase().startsWith('quicui-')) return false;
    final name = _link.firstMatch(link)?.group(1);
    if (name != null) _asked.value = name;
    return true;
  }

  // The link is untrusted input: exactly the form the CLI makes, or nothing happens.
  static final _link = RegExp(
    r'^quicui-[a-z0-9.-]{1,200}://(preview-[a-z0-9]{24})/?$',
  );

  /// The preview a link asked for and the user has not answered yet.
  static final _asked = ValueNotifier<String?>(null);

  static bool _launchLinkRead = false;

  /// Not for apps: the updater calls the widget makes (replaced in tests).
  @visibleForTesting
  static ({
    String? Function() track,
    bool Function(String?) setTrack,
    Future<void> Function() settle,
    Future<int?> Function() update,
  })
  updater = (
    track: () => QuicUI.track,
    setTrack: QuicUI.setTrack,
    settle: QuicUI._settle,
    update: QuicUI.update,
  );

  /// Not for apps: forgets what earlier links asked, as a new launch does.
  @visibleForTesting
  static void reset() {
    _asked.value = null;
    _launchLinkRead = false;
  }

  @override
  State<QuicUIPreview> createState() => _QuicUIPreviewState();
}

class _QuicUIPreviewState extends State<QuicUIPreview>
    with WidgetsBindingObserver {
  static const _reopen =
      'Close the app completely (swipe it away in the app switcher), then open it again';

  /// What came of the user's answer, until they close it.
  String? _result;
  bool _busy = false;

  /// Android started the app with a quicui- link that is no preview link. Its path would be the app's first route,
  /// and no code can change that: the app is not built, so a hostile link cannot choose the screen.
  bool _badLaunch = false;

  @override
  void initState() {
    super.initState();
    // Before the app's own observers (this widget is above them): observers are asked in this order.
    WidgetsBinding.instance.addObserver(this);
    if (!QuicUIPreview._launchLinkRead) {
      QuicUIPreview._launchLinkRead = true;
      final link = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
      _badLaunch =
          QuicUIPreview.open(link) && !QuicUIPreview._link.hasMatch(link);
    }
    QuicUIPreview._asked.addListener(_onAsked);
  }

  @override
  void dispose() {
    QuicUIPreview._asked.removeListener(_onAsked);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onAsked() => setState(() {
    if (!_busy) _result = null;
  });

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) =>
      Future.value(QuicUIPreview.open(routeInformation.uri.toString()));

  /// Android's back button closes the question, not the app's page under it.
  @override
  Future<bool> didPopRoute() {
    final open = QuicUIPreview._asked.value != null;
    if (open && !_busy) _close();
    return Future.value(open);
  }

  void _close() => QuicUIPreview._asked.value = null;

  Future<void> _run(Future<String> Function() work) async {
    setState(() => _busy = true);
    final result = await work();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  Future<String> _join(String name) async {
    final updater = QuicUIPreview.updater;
    final before = updater.track();
    await updater.settle();
    if (!updater.setTrack(name)) {
      return 'This build of the app cannot show previews.';
    }
    String result;
    try {
      if (await updater.update() != null) {
        return 'The preview is ready. $_reopen to see it.';
      }
      result = 'This preview is not available for this version of the app. It may have ended.';
    } on QuicUIUpdateException catch (e) {
      result = e.error == UpdateError.network
          ? 'No connection. Check it and open the link again.'
          : 'The preview could not be installed (${e.error.name}).';
    }
    updater.setTrack(before);
    return result;
  }

  Future<String> _leave() async => QuicUIPreview.updater.setTrack(null)
      ? 'You left the preview. $_reopen to go back to the normal app.'
      : 'The preview could not be left. Try again.';

  @override
  Widget build(BuildContext context) {
    final name = QuicUIPreview._asked.value;
    return Directionality(
      // Only for the Stack and the question (English text); the app sets its own.
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_badLaunch)
            const _Question(
              title: 'This link is not valid',
              text: '$_reopen from your home screen.',
            )
          else
            widget.child,
          if (name != null) _question(name),
        ],
      ),
    );
  }

  Widget _question(String name) {
    if (_busy) {
      return const _Question(title: 'Preview', text: 'One moment...');
    }
    final result = _result;
    if (result != null) {
      return _Question(title: 'Preview', text: result, yes: ('OK', _close));
    }
    if (QuicUIPreview.updater.track() == name) {
      return _Question(
        title: 'You are in this preview',
        text: 'Leave it to go back to the normal app.',
        no: ('Stay', _close),
        yes: ('Leave preview', () => _run(_leave)),
      );
    }
    return _Question(
      title: 'Try a preview of this app?',
      text:
          'It is a test version for testers, from the makers of this app. You see it the next time you open the '
          'app, and it ends by itself. To leave it earlier, open the same link again.',
      no: ('Not now', _close),
      yes: ('Try the preview', () => _run(() => _join(name))),
    );
  }
}

/// A dialog over the whole app, made of basic widgets: above the app there is no Navigator, theme or localization.
class _Question extends StatelessWidget {
  const _Question({required this.title, required this.text, this.no, this.yes});

  final String title;
  final String text;
  final (String, VoidCallback)? no;
  final (String, VoidCallback)? yes;

  @override
  Widget build(BuildContext context) {
    final dark =
        MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark;
    final ink = dark ? const Color(0xFFF2F2F2) : const Color(0xFF1A1A1A);
    final paper = dark ? const Color(0xFF242424) : const Color(0xFFFFFFFF);
    // The app underneath takes no taps, keys or screen reader focus meanwhile.
    return BlockSemantics(
      child: Shortcuts(
        shortcuts: WidgetsApp.defaultShortcuts,
        child: Actions(
          actions: WidgetsApp.defaultActions,
          child: FocusScope(
            autofocus: true,
            child: ColoredBox(
              color: const Color(0x99000000),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 400),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: paper,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Semantics(
                        scopesRoute: true,
                        namesRoute: true,
                        explicitChildNodes: true,
                        label: title,
                        child: DefaultTextStyle(
                          style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            height: 1.4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Semantics(liveRegion: true, child: Text(text)),
                              if (yes != null) const SizedBox(height: 20),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  if (no case (final label, final tap))
                                    _Button(label, tap, ink: ink, fill: paper),
                                  if (yes case (final label, final tap))
                                    _Button(label, tap, ink: paper, fill: ink),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Button extends StatefulWidget {
  const _Button(
    this.label,
    this.onTap, {
    required this.ink,
    required this.fill,
  });

  final String label;
  final VoidCallback onTap;
  final Color ink;
  final Color fill;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    child: FocusableActionDetector(
      onShowFocusHighlight: (on) => setState(() => _focused = on),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onTap(),
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: widget.fill,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _focused
                  ? const Color(0xFF4C7DFF)
                  : const Color(0xFF808080),
              width: _focused ? 3 : 1,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(color: widget.ink, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}
