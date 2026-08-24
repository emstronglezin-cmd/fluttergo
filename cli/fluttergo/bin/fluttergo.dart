import 'dart:io';

import 'package:fluttergo/src/cli.dart';

Future<void> main(List<String> args) async {
  final cli = FlutterGoCli(stdout, stderr, stdin);
  final code = await cli.run(args);
  exit(code);
}
