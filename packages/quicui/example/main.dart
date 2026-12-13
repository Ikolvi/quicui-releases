// A QuicUI app needs no setup code: patches download and install by themselves at each launch.
// This example shows the optional API: which patch runs, checking on demand, and restarting
// into a new patch. Build it with `quicui release`, then ship changes with `quicui patch`
// (https://docs.quicui.com).
import 'package:flutter/widgets.dart';
import 'package:quicui/quicui.dart';

void main() => runApp(
  const Directionality(textDirection: TextDirection.ltr, child: UpdatePage()),
);

class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key});

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  String _status = '';

  Future<void> _check() async {
    try {
      final patch = await QuicUI.update();
      setState(
        () => _status = patch == null ? 'Up to date' : 'Patch $patch ready',
      );
    } on QuicUIUpdateException catch (e) {
      setState(() => _status = 'Check failed: ${e.error.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // isAvailable is false in debug builds and builds without the QuicUI engine.
            Text(
              QuicUI.isAvailable
                  ? 'Running patch: ${QuicUI.currentPatch ?? 'none'}'
                  : 'Not a QuicUI release build',
            ),
            StreamBuilder<int>(
              stream: QuicUI.updates,
              builder: (context, s) => s.hasData || QuicUI.nextPatch != null
                  ? GestureDetector(
                      // Desktop restarts now; on phones the patch runs from the next launch.
                      onTap: QuicUI.restart,
                      child: Text(
                        'Patch ${s.data ?? QuicUI.nextPatch} ready: restart to apply',
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            GestureDetector(
              onTap: _check,
              child: const Text('[ Check for updates ]'),
            ),
            Text(_status),
          ],
        ),
      ),
    );
  }
}
