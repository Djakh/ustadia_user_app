import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  final files = Directory('assets/lotties').listSync().whereType<File>().toList();

  test('the mascot has animations', () => expect(files, isNotEmpty));

  // The lottie package ignores After Effects expressions: whatever they draw
  // (the pencils' arms and legs) goes missing. Export them as keyframes.
  for (final file in files) {
    test('${file.uri.pathSegments.last} loads and has no expressions', () async {
      expect(RegExp(r'"x"\s*:\s*"').hasMatch(file.readAsStringSync()), isFalse);
      final composition = await LottieComposition.fromBytes(file.readAsBytesSync());
      expect(composition.warnings, isEmpty);
    });
  }
}
