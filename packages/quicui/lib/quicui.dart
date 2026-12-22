/// QuicUI code push.
///
/// Patches download and install by themselves at each launch; nothing needs to be called
/// for that. This API reports which patch runs, can check again on demand, and tells the app
/// when a new patch is ready (it runs from the next launch). On desktop, [QuicUI.restart] runs it now.
///
/// Patch notes need no API: a patch is new Dart code, so keep the text in a constant and change it
/// with the patch:
///
/// ```dart
/// const whatsNew = 'Faster search, fixed the login button.';
/// if (QuicUI.currentPatch != null) showWhatsNew(whatsNew);
/// ```
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io'
    show Directory, File, Platform, Process, ProcessStartMode, exit;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart' hide Size;

part 'src/preview.dart';

/// Why an update check failed.
enum UpdateError {
  /// No connection, timeout, or the server answered with an error.
  network,

  /// The patch could not be written to the device's storage.
  disk,

  /// The download did not match its signature (wrong key, damaged or tampered file).
  verification,

  /// The patch is not signed by the QuicUI licence server for this app.
  licence,

  /// Anything else.
  unknown,
}

/// Why the device stopped running a patch ([QuicUI.dropped]).
enum DropReason {
  /// A launch with it never showed a first frame (crash at start): the updater rolled it back.
  crashed,

  /// The engine could not load it: rolled back at once.
  failed,

  /// You withdrew it (`quicui withdraw`, or `quicui guard`).
  withdrawn,

  /// Its time ran out (`quicui patch --expires`).
  expired,
}

/// The last patch this device stopped running, and why.
class DroppedPatch {
  const DroppedPatch(this.patch, this.reason);

  final int patch;
  final DropReason reason;

  @override
  String toString() => 'DroppedPatch($patch, ${reason.name})';
}

/// When a downloaded patch is applied by ending the app as it goes to the background ([QuicUI.applyOnMinimize]).
enum ApplyOnMinimize {
  /// Never: a patch runs from the next launch the system or the user starts (default).
  off,

  /// Only patches published with `quicui patch --critical`.
  critical,

  /// Any downloaded patch.
  always,
}

/// What the updater is doing ([QuicUI.status]).
enum UpdatePhase {
  /// No check has run in this launch yet.
  idle,

  /// Asking the server for a new patch.
  checking,

  /// Downloading a patch: see [UpdateStatus.progress].
  downloading,

  /// A new patch is ready: it runs from the next launch ([UpdateStatus.patch]).
  ready,

  /// The last check found nothing new.
  upToDate,

  /// The last check failed ([UpdateStatus.error]); the app keeps the code it has.
  failed,
}

/// One state of the updater.
class UpdateStatus {
  const UpdateStatus(
    this.phase, {
    this.patch,
    this.received = 0,
    this.total = 0,
    this.error,
  });

  final UpdatePhase phase;

  /// The patch being downloaded or ready.
  final int? patch;

  /// Bytes of the patch file downloaded so far, and its size.
  final int received;
  final int total;

  /// Why the last check failed.
  final UpdateError? error;

  /// 0.0 to 1.0 while downloading, else null.
  double? get progress =>
      phase == UpdatePhase.downloading && total > 0 ? received / total : null;

  @override
  bool operator ==(Object other) =>
      other is UpdateStatus &&
      other.phase == phase &&
      other.patch == patch &&
      other.received == received &&
      other.total == total &&
      other.error == error;

  @override
  int get hashCode => Object.hash(phase, patch, received, total, error);

  @override
  String toString() =>
      'UpdateStatus(${phase.name}, patch: $patch, $received/$total, error: ${error?.name})';
}

/// Thrown by [QuicUI.update] when the check fails. The app keeps running the code it has.
class QuicUIUpdateException implements Exception {
  const QuicUIUpdateException(this.error);

  final UpdateError error;

  @override
  String toString() => 'QuicUIUpdateException(${error.name})';
}

/// Status and control of the QuicUI updater.
abstract final class QuicUI {
  static final DynamicLibrary? _lib = _open();

  static DynamicLibrary? _open() {
    try {
      final lib = Platform.isAndroid
          ? DynamicLibrary.open('libflutter.so')
          : DynamicLibrary.process();
      return lib.providesSymbol('quicui_api_current_patch') ? lib : null;
    } on Object {
      return null;
    }
  }

  static int _raw(String symbol) =>
      _lib!.lookupFunction<Int64 Function(), int Function()>(symbol)();

  static int? _call(String symbol) {
    if (_lib == null) return null;
    final n = _raw(symbol);
    return n < 0 ? null : n;
  }

  /// Whether the app runs on the QuicUI engine (built with `quicui release`).
  /// False in debug runs and on stock Flutter.
  static bool get isAvailable => _lib != null;

  /// The patch this launch runs, or null when it runs the release as shipped.
  static int? get currentPatch => _call('quicui_api_current_patch');

  /// A downloaded patch that the next launch will run, or null.
  static int? get nextPatch => _call('quicui_api_next_patch');

  static Future<int?>? _pending;

  /// Checks for a new patch now and downloads it. Returns the patch the next launch will run,
  /// or null if there is nothing new (always null without the QuicUI engine).
  ///
  /// Calls made while a check runs (including the one at launch) wait for it and get its
  /// result; nothing is downloaded twice. Throws [QuicUIUpdateException] if the check fails.
  ///
  /// Each call is a network request (plus a download when there is a new patch): call it on app
  /// resume or a user action, not in a loop. Every launch already checks once by itself. A download
  /// cut short (app suspended, connection lost) leaves nothing behind and is retried on the next check.
  static Future<int?> update() =>
      _pending ??= _update().whenComplete(() => _pending = null);

  static Future<int?> _update() async {
    if (!isAvailable) return null;
    return _result(await Isolate.run(() => _raw('quicui_api_update')));
  }

  /// Waits for a check that runs now (the launch's own, or the app's): [update] would join it, and it began before
  /// a [setTrack] that follows.
  static Future<void> _settle() async {
    if (!isAvailable) return;
    await Isolate.run(() => _raw('quicui_api_launch_result'));
    try {
      await _pending;
    } on QuicUIUpdateException {
      // Its caller hears of it.
    }
  }

  /// Installs a patch the app got its own way (a push message, its own server, a file it ships) instead of
  /// from `base_url`. [path] is the file `quicui patch` writes to `.quicui/bundles/`. It is checked exactly like a
  /// download (your signature, licence, release, patch number, withdrawals, staged rollout) and runs from the next
  /// launch. Returns the patch number, or null if the device already has it or a newer one (or without the QuicUI
  /// engine). Throws [QuicUIUpdateException] if the file is refused, or with [UpdateError.unknown] on engines
  /// older than CLI 0.1.24.
  static Future<int?> installPatchFile(String path) async {
    if (!isAvailable) return null;
    final reply = await Isolate.run(() => _invoke('install', path));
    final code = reply?['result'];
    if (code is! int) throw const QuicUIUpdateException(UpdateError.unknown);
    return _result(code);
  }

  /// [installPatchFile] for a patch the app holds in memory, for example the body of a download from its own API.
  static Future<int?> installPatchBytes(Uint8List bytes) async {
    if (!isAvailable) return null;
    final file = File(
      '${Directory.systemTemp.path}/quicui-${DateTime.now().microsecondsSinceEpoch}.quicui',
    );
    await file.writeAsBytes(bytes, flush: true);
    try {
      return await installPatchFile(file.path);
    } finally {
      await file.delete().catchError((Object _) => file);
    }
  }

  /// Restarts the app now, so a downloaded patch ([nextPatch]) runs. Desktop only (Windows, Linux,
  /// macOS); returns false elsewhere: iOS does not allow it, Android is not supported yet.
  /// Unsaved state is lost: call it when the user agrees (for example a "Restart to update" button).
  static Future<bool> restart() async {
    if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      return false;
    }
    // QUICUI_RESTART: the new copy's updater waits for this one to exit (while another copy runs, a launch
    // keeps the running patch). shortcut: no app arguments are passed on; add them if an app needs its own.
    await Process.start(
      Platform.resolvedExecutable,
      const [],
      mode: ProcessStartMode.detached,
      environment: const {'QUICUI_RESTART': '1'},
    );
    exit(0);
  }

  /// Android: end the app when it goes to the background (the user leaves it, or the screen turns off) while a
  /// downloaded patch waits, so reopening it starts the new patch. Set it once in `main`. iOS does not allow an
  /// app to end itself and desktop apps have [restart]: elsewhere this does nothing.
  ///
  /// The app's in-memory state is lost, as when Android ends a background app to free memory. Turn it [ApplyOnMinimize.off]
  /// around flows that leave the app and come back with a result (photo pickers, camera, browser sign-in), since
  /// the app would start over instead of receiving it. Not for add-to-app apps (a native app showing Flutter on some
  /// screens): leaving a Flutter screen for a native one also pauses Flutter, and the host app would close in use.
  static ApplyOnMinimize get applyOnMinimize => _applyOnMinimize;
  static ApplyOnMinimize _applyOnMinimize = ApplyOnMinimize.off;
  static AppLifecycleListener? _minimized;

  static set applyOnMinimize(ApplyOnMinimize mode) {
    _applyOnMinimize = mode;
    if (mode == ApplyOnMinimize.off ||
        _minimized != null ||
        !isAvailable ||
        !Platform.isAndroid) {
      return;
    }
    WidgetsFlutterBinding.ensureInitialized();
    _minimized = AppLifecycleListener(onPause: _onMinimized);
  }

  static void _onMinimized() {
    final info = _invoke('info') ?? {'next': nextPatch};
    if (!appliesOnMinimize(_applyOnMinimize, info)) return;
    debugPrint(
      'quicui: app in background, ending it to apply patch ${info['next']}',
    );
    exit(0);
  }

  /// Not for apps: whether [mode] applies the patch [info] says is waiting (public for tests).
  static bool appliesOnMinimize(
    ApplyOnMinimize mode,
    Map<String, Object?>? info,
  ) =>
      info?['next'] is int &&
      (mode == ApplyOnMinimize.always ||
          (mode == ApplyOnMinimize.critical && info?['critical'] == true));

  /// Whether the downloaded patch ([nextPatch]) was published as critical (`quicui patch --critical`): ask the user
  /// to restart, or let [applyOnMinimize] apply it. False without one, or without engine support.
  static bool get nextPatchCritical => _invoke('info')?['critical'] == true;

  /// Whether you asked this release's users to install the store update (`quicui store-update`): show your own
  /// "Please update" screen with a link to the store. Known from the first check after you asked (each launch
  /// checks; [update] checks now). False without engine support.
  static bool get storeUpdateRequired =>
      _invoke('info')?['store_update'] == true;

  /// Patch numbers as they become ready, from the launch's own check and from [update].
  /// A new event means: restart the app to run the new patch.
  /// Patches staged before you listen are not repeated: read [nextPatch] for those.
  static Stream<int> get updates => _updates.stream;

  static final StreamController<int> _updates = StreamController<int>.broadcast(
    onListen: _watchLaunch,
  );
  static bool _watching = false;
  static int? _announced;

  static void _watchLaunch() {
    if (_watching || !isAvailable) return;
    _watching = true;
    Isolate.run(() => _raw('quicui_api_launch_result')).then((n) {
      // A failed launch check is only logged; the app asks again with update().
      if (n > 0) _announce(n);
    });
  }

  static void _announce(int n) {
    // update() joined the launch check: one event per patch
    if (_announced == n) return;
    _announced = n;
    _updates.add(n);
  }

  /// Maps the updater's code: n > 0 patch staged, 0 nothing new, < 0 error.
  static int? _result(int code) {
    if (code > 0) {
      _announce(code);
      return code;
    }
    if (code == 0) return null;
    throw QuicUIUpdateException(_error(code));
  }

  static UpdateError _error(int code) => switch (code) {
    -1 => UpdateError.network,
    -2 => UpdateError.disk,
    -3 => UpdateError.verification,
    -4 => UpdateError.licence,
    _ => UpdateError.unknown,
  };

  // ---- Through the engine's general call (releases made with CLI 0.1.12 or later); null with older engines. ----

  static final int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint8>, int)?
  _callFn = () {
    final lib = _lib;
    if (lib == null || !lib.providesSymbol('quicui_api_call')) return null;
    return lib.lookupFunction<
      Int64 Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint8>, Size),
      int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Uint8>, int)
    >('quicui_api_call');
  }();

  /// The updater's JSON reply to [name], or null (no engine support, or an error code).
  static Map<String, Object?>? _invoke(String name, [String arg = '']) {
    final call = _callFn;
    if (call == null) return null;
    return using((arena) {
      final (n, a) = (
        name.toNativeUtf8(allocator: arena),
        arg.toNativeUtf8(allocator: arena),
      );
      var size = 1024;
      var out = arena<Uint8>(size);
      var len = call(n, a, out, size);
      if (len > size) {
        size = len;
        out = arena<Uint8>(size);
        len = call(n, a, out, size);
      }
      if (len < 0 || len > size) return null;
      return parseInfo(utf8.decode(out.asTypedList(len)));
    });
  }

  /// Not for apps: decodes the updater's JSON (public for tests).
  static Map<String, Object?>? parseInfo(String json) {
    try {
      final v = jsonDecode(json);
      return v is Map<String, Object?> ? v : null;
    } on FormatException {
      return null;
    }
  }

  /// A short label of the code this launch runs, for crash reports: `"<release>+<patch>"` (`"<release>"` without a
  /// patch), the release being the first 16 hex digits of its hash. Null without the QuicUI engine.
  ///
  /// ```dart
  /// Sentry.configureScope((s) => s.setTag('quicui', QuicUI.patchLabel ?? 'none'));
  /// FirebaseCrashlytics.instance.setCustomKey('quicui', QuicUI.patchLabel ?? 'none');
  /// ```
  static String? get patchLabel => labelOf(_invoke('info'), currentPatch);

  /// Not for apps: [patchLabel] from the updater's state (public for tests).
  static String? labelOf(Map<String, Object?>? info, int? patch) {
    final release = info?['release'];
    if (release is! String) return patch == null ? null : 'patch $patch';
    return patch == null ? release : '$release+$patch';
  }

  /// The last patch this device stopped running and why (crashed, failed to load, withdrawn or expired), or null.
  /// Kept until a newer patch is dropped; a store update clears it.
  static DroppedPatch? get dropped => droppedOf(_invoke('info'));

  /// Not for apps: [dropped] from the updater's state (public for tests).
  static DroppedPatch? droppedOf(Map<String, Object?>? info) {
    final d = info?['dropped'];
    if (d is! Map) return null;
    final (patch, reason) = (d['patch'], d['reason']);
    final r = DropReason.values.where((v) => v.name == reason).firstOrNull;
    return patch is int && r != null ? DroppedPatch(patch, r) : null;
  }

  /// The track this device follows (`quicui patch --track NAME`), or null for the main one.
  static String? get track => _invoke('info')?['track'] as String?;

  /// Follows [name]'s patches from the next check (null: the main track again), for testers and beta users.
  /// Leaving a track drops its patch at the next start: the app goes back to the main track's patch, or the release.
  /// (In apps released with QuicUI CLI 0.1.34 or older, a downloaded patch keeps running until the new track
  /// publishes a higher patch number.)
  ///
  /// An app that sets a track at every launch must not do so while [track] starts with `preview-`: the tester
  /// follows a preview ([QuicUIPreview]).
  /// Names: 1-32 of a-z, 0-9, - and _. Returns false without engine support.
  static bool setTrack(String? name) {
    if (name != null && !RegExp(r'^[a-z0-9_-]{1,32}$').hasMatch(name)) {
      throw ArgumentError.value(
        name,
        'name',
        'a track name is 1-32 of a-z, 0-9, - and _',
      );
    }
    return _invoke('set_track', name ?? '') != null;
  }

  /// The updater's state as it changes: checking, downloading (with progress), ready, up to date, failed. Starts
  /// with the current state. Empty without engine support.
  static Stream<UpdateStatus> get status {
    // shortcut: polls (4 times a second, only while listened to); switch to a native callback if that ever costs.
    late final StreamController<UpdateStatus> c;
    Timer? timer;
    UpdateStatus? last;
    void poll() {
      final s = statusOf(_invoke('info'));
      if (s != null && s != last) c.add(last = s);
    }

    c = StreamController<UpdateStatus>(
      onListen: () {
        if (_callFn == null) {
          c.close();
          return;
        }
        poll();
        timer = Timer.periodic(
          const Duration(milliseconds: 250),
          (_) => poll(),
        );
      },
      onCancel: () => timer?.cancel(),
    );
    return c.stream;
  }

  /// Not for apps: [status] from the updater's state (public for tests).
  static UpdateStatus? statusOf(Map<String, Object?>? info) {
    final s = info?['status'];
    if (s is! Map) return null;
    final phase = s['phase'], value = s['value'];
    if (phase is! int ||
        phase < 0 ||
        phase >= UpdatePhase.values.length ||
        value is! int) {
      return null;
    }
    final p = UpdatePhase.values[phase];
    return UpdateStatus(
      p,
      patch: p == UpdatePhase.downloading || p == UpdatePhase.ready
          ? value
          : null,
      received: s['got'] as int? ?? 0,
      total: s['total'] as int? ?? 0,
      error: p == UpdatePhase.failed ? _error(value) : null,
    );
  }
}

/// Flutter's plugin hook on iOS, macOS, Windows and Linux: nothing to register there, the API above
/// talks to the QuicUI engine directly. Not for apps to call.
abstract final class QuicUIPlugin {
  static void registerWith() {}
}
