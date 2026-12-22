import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:logging/logging.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final os = input.config.code.targetOS;
    if (os != OS.iOS && os != OS.macOS) return;
    await CBuilder.library(
      name: 'hemotrace_metal',
      assetName: 'hemotrace_metal.dart',
      sources: ['src/hemotrace_metal.m'],
      language: Language.objectiveC,
      frameworks: ['Foundation', 'Metal'],
      flags: ['-fobjc-arc'],
    ).run(
      input: input,
      output: output,
      logger: Logger('')..onRecord.listen((r) => print(r.message)),
    );
  });
}
