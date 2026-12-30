import 'dart:io';

import 'package:arena_server/arena_server.dart';

Future<void> main() async {
  final devAuthEnabled = Platform.environment['ARENA_DEV_AUTH'] == 'true';
  if (!devAuthEnabled) {
    stderr.writeln(
      'No production token verifier is configured yet. '
      'For local development set ARENA_DEV_AUTH=true.',
    );
    exitCode = 1;
    return;
  }

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = ArenaServer(
    verifier: const DevTokenVerifier(),
    ledger: InMemoryRewardLedger(),
  );
  final http = await server.start(port: port);
  stdout.writeln('My Fit Arena server on ws://localhost:${http.port}/ws');
}
