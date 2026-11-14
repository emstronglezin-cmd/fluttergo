import 'dart:io';

import 'package:flutter/material.dart';

import 'src/brand.dart';
import 'src/shell.dart';
import 'src/state.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final smoke = args.contains('--smoke-test');
  final state = AppState();
  // Detect the CLI at startup, then probe doctor once silently.
  state.probeCli().then((_) {
    if (state.cliReady == true) state.runDoctor(verbose: false);
  });
  runApp(FlutterGoApp(state: state));
  if (smoke) {
    // CI smoke test (`fluttergo_desktop.exe --smoke-test`): the widget tree is
    // built and the process stays healthy for a few seconds — exit 0.
    Future<void>.delayed(const Duration(seconds: 4), () => exit(0));
  }
}

class FlutterGoApp extends StatelessWidget {
  const FlutterGoApp({super.key, this.state});

  final AppState? state;

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: state ?? AppState(),
      child: MaterialApp(
        title: 'Flutter Go',
        debugShowCheckedModeBanner: false,
        theme: Brand.light(),
        home: const AppShell(),
      ),
    );
  }
}
