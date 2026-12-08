import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:args/args.dart';

const String appVersion = '0.0.1';

/// Runs the CLI application and returns the process exit code (0, 1, or 2).
int runapp(List<String> arguments, {StringSink? out, StringSink? err}) {
  final output = out ?? stdout;
  final errorOutput = err ?? stderr;
  final parser = _buildParser();

  final ArgResults results;
  try {
    results = parser.parse(arguments);
  } on FormatException catch (e) {
    errorOutput.writeln('Error: ${e.message}');
    _printUsage(errorOutput, parser);
    return 1;
  }

  if (results.flag('help')) {
    _printUsage(output, parser);
    return 0;
  }

  if (results.flag('version')) {
    output.writeln('stray version: $appVersion');
    return 0;
  }

  if (results.rest.isEmpty) {
    errorOutput.writeln('Error: Missing required file path');
    _printUsage(errorOutput, parser);
    return 1;
  }

  if (results.rest.length > 1) {
    errorOutput.writeln('Error: Exactly one file path argument is required');
    _printUsage(errorOutput, parser);
    return 1;
  }

  int? seed;
  if (results.wasParsed('seed')) {
    seed = int.tryParse(results.option('seed') ?? '');
    if (seed == null) {
      errorOutput.writeln(
        'Error: Invalid value for --seed: must be an integer',
      );
      return 1;
    }
  }

  int? truncate;
  if (results.wasParsed('truncate')) {
    truncate = _parsePositiveInt(results, 'truncate', errorOutput);
    if (truncate == null) return 1;
  }

  int? wrap;
  if (results.wasParsed('wrap')) {
    wrap = _parsePositiveInt(results, 'wrap', errorOutput);
    if (wrap == null) return 1;
  }

  final filePath = results.rest.first;
  final entityType = FileSystemEntity.typeSync(filePath);
  if (entityType == FileSystemEntityType.notFound) {
    errorOutput.writeln('Error: File not found: $filePath');
    return 1;
  }
  if (entityType == FileSystemEntityType.directory) {
    errorOutput.writeln('Error: Path is a directory: $filePath');
    return 1;
  }

  final String content;
  try {
    content = File(filePath).readAsStringSync(encoding: utf8);
  } on FileSystemException catch (e) {
    errorOutput.writeln('Error: ${e.message}');
    return 1;
  } on FormatException catch (e) {
    errorOutput.writeln('Error: ${e.message}');
    return 1;
  } catch (e) {
    errorOutput.writeln('Error: $e');
    return 2;
  }

  final lines = const LineSplitter().convert(content);
  final pickedLine = pickRandomLine(lines, seed: seed);
  if (pickedLine == null) {
    errorOutput.writeln('Error: File is empty');
    return 1;
  }

  output.writeln(formatLine(pickedLine, truncate: truncate, wrap: wrap));
  return 0;
}

/// Picks one random non-empty line from [lines], or returns null if none exist.
String? pickRandomLine(List<String> lines, {int? seed}) {
  final validLines = <String>[];
  for (final line in lines) {
    final cleaned = line.replaceAll(RegExp(r'[\r\n]+$'), '');
    if (cleaned.trim().isNotEmpty) {
      validLines.add(cleaned);
    }
  }

  if (validLines.isEmpty) {
    return null;
  }
  if (validLines.length == 1) {
    return validLines.first;
  }

  final index = Random(seed).nextInt(validLines.length);
  return validLines[index];
}

/// Formats [line] by applying optional [truncate] and [wrap] limits.
String formatLine(String line, {int? truncate, int? wrap}) {
  var text = line;
  var wasTruncated = false;

  if (truncate != null && text.length > truncate) {
    text = text.substring(0, truncate);
    wasTruncated = true;
  }

  // Only wrap when wrap is smaller than truncate (otherwise wrap is ignored).
  if (wrap != null && (truncate == null || wrap < truncate)) {
    text = _wrapText(text, wrap);
  }

  return wasTruncated ? '$text…' : text;
}

String _wrapText(String text, int width) {
  if (width <= 0 || text.isEmpty) {
    return text;
  }

  final chunks = <String>[];
  for (var i = 0; i < text.length; i += width) {
    final end = (i + width < text.length) ? i + width : text.length;
    chunks.add(text.substring(i, end));
  }
  return chunks.join('\n');
}

int? _parsePositiveInt(ArgResults results, String name, StringSink err) {
  final value = int.tryParse(results.option(name) ?? '');
  if (value == null || value <= 0) {
    err.writeln('Error: Invalid value for --$name: must be a positive integer');
    return null;
  }
  return value;
}

ArgParser _buildParser() {
  return ArgParser()
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Print this usage information.',
    )
    ..addFlag(
      'version',
      abbr: 'v',
      negatable: false,
      help: 'Print the tool version.',
    )
    ..addOption('seed', help: 'Random seed for deterministic line selection.')
    ..addOption(
      'truncate',
      abbr: 't',
      help: 'Truncate line after specified number of characters.',
    )
    ..addOption(
      'wrap',
      abbr: 'w',
      help: 'Wrap line after specified number of characters.',
    );
}

void _printUsage(StringSink sink, ArgParser parser) {
  sink.writeln('Usage: stray [flags] <file-path>');
  sink.writeln(parser.usage);
}
