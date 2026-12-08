import 'dart:convert';

import 'dart:io';

import 'dart:math';

void main() {
  const int iterations = 50000000;

  int value = 0;

  final stopwatch = Stopwatch()..start();

  for (int i = 0; i < iterations; i++) {
    value = value + i;
    value = value * 31 + 7;
  }

  stopwatch.stop();

  final double seconds =
      stopwatch.elapsedMicroseconds / 1000000.0;

  final double score = seconds > 0
      ? iterations / seconds
      : 0.0;

  final result = {
    'benchmark': 'Dart Integer Workload',
    'category': 'CPU',
    'language': 'Dart',
    'score': score,
    'unit': 'iterations/sec',
    'duration_ms': stopwatch.elapsedMilliseconds,
    'checksum': value,
    'success': true,
  };

  stdout.writeln(jsonEncode(result));
}