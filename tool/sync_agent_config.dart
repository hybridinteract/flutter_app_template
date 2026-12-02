// Keeps the Antigravity agent config in sync with the Claude Code config.
//
// Source of truth: CLAUDE.md, .claude/rules/, .claude/skills/, .claude/settings.json
// Generated:       GEMINI.md, .agent/rules/, .agent/skills/, .agents/hooks.json
//
// Antigravity's formats differ from Claude Code's: a rule needs `trigger:`
// frontmatter (Claude's `paths:` becomes `trigger: glob` + `globs:`), and
// hooks live in `.agents/hooks.json` with Antigravity's tool names.
//
// Usage:
//   dart run tool/sync_agent_config.dart          # regenerate the mirror
//   dart run tool/sync_agent_config.dart --check  # exit 1 if out of sync (/code-quality-check)
import 'dart:convert';
import 'dart:io';

const _generatedNotice =
    '<!-- Generated from CLAUDE.md by tool/sync_agent_config.dart. '
    'Do not edit; edit CLAUDE.md and re-run the script. -->';

void main(List<String> args) {
  final check = args.contains('--check');
  if (!File('CLAUDE.md').existsSync()) {
    stderr.writeln('Run from the project root (CLAUDE.md not found).');
    exit(2);
  }

  final expected = <String, String>{};

  // GEMINI.md from CLAUDE.md.
  final claude = File('CLAUDE.md').readAsStringSync().replaceAll('\r\n', '\n');
  final body = claude.replaceFirst(RegExp(r'^# .*\n'), '');
  expected['GEMINI.md'] = _toAgent(
    '# GEMINI.md - Antigravity Agent Guidelines\n$_generatedNotice\n$body',
  );

  // .agent/** from .claude/** (rules, skills). Antigravity silently drops a
  // rule without its own `trigger:` frontmatter, so each rule's Claude
  // `paths:` header becomes `trigger: glob` + `globs:`.
  for (final entry in ['rules', 'skills']) {
    final dir = Directory('.claude/$entry');
    if (!dir.existsSync()) continue;
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      final relative = file.path
          .replaceAll(r'\', '/')
          .substring('.claude/'.length);
      final text = _toAgent(_normalize(file.readAsStringSync()));
      expected['.agent/$relative'] = entry == 'rules'
          ? _toAntigravityRule(text, relative)
          : text;
    }
  }

  // .agents/hooks.json from .claude/settings.json: Antigravity reads hooks
  // only there, in its own shape and with its own tool names.
  final settings = File('.claude/settings.json');
  if (settings.existsSync()) {
    expected['.agents/hooks.json'] = _toAntigravityHooks(
      settings.readAsStringSync(),
    );
  }

  // Files in .agent/rules|skills that no longer exist in .claude are stale,
  // and so is the old .agent/settings.json, which Antigravity never read.
  final stale = <String>[
    if (File('.agent/settings.json').existsSync()) '.agent/settings.json',
  ];
  for (final entry in ['rules', 'skills']) {
    final dir = Directory('.agent/$entry');
    if (!dir.existsSync()) continue;
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      if (!expected.containsKey(path)) stale.add(path);
    }
  }

  final outOfSync = <String>[
    for (final MapEntry(key: path, value: content) in expected.entries)
      if (!File(path).existsSync() ||
          _normalize(File(path).readAsStringSync()) != _normalize(content))
        path,
  ];

  if (check) {
    if (outOfSync.isEmpty && stale.isEmpty) {
      stdout.writeln('Agent config is in sync (${expected.length} files).');
      return;
    }
    stderr.writeln(
      'Agent config is out of sync. Run: dart run tool/sync_agent_config.dart',
    );
    for (final path in [...outOfSync, ...stale]) {
      stderr.writeln('  $path');
    }
    exit(1);
  }

  for (final path in outOfSync) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync(expected[path]!);
    stdout.writeln('updated  $path');
  }
  for (final path in stale) {
    File(path).deleteSync();
    stdout.writeln('removed  $path');
  }
  stdout.writeln('Done: ${outOfSync.length} updated, ${stale.length} removed.');
}

/// Points Claude-specific paths at the Antigravity equivalents.
///
/// Lines that describe the sync itself ("generated from .claude/...") are kept
/// verbatim so the mirror still names the real source of truth.
String _toAgent(String text) => text
    .split('\n')
    .map(
      (line) => line.contains('sync_agent_config') || line.contains('generated')
          ? line
          : line
                .replaceAll('.claude/', '.agent/')
                .replaceAll('CLAUDE.md', 'GEMINI.md'),
    )
    .join('\n');

String _normalize(String text) => text.replaceAll('\r\n', '\n');

/// A Claude rule's frontmatter (`paths:` and a list of globs) as
/// Antigravity's: `trigger: glob`, the same globs on one line, and the
/// rule's title as its description. A rule with no `paths:` is always on.
String _toAntigravityRule(String text, String path) {
  final match = RegExp(r'^---\n([\s\S]*?)\n---\n').firstMatch(text);
  final body = match == null ? text : text.substring(match.end);
  final globs = match == null
      ? <String>[]
      : [
          for (final line in match.group(1)!.split('\n'))
            if (line.trimLeft().startsWith('- '))
              line.trimLeft().substring(2).trim().replaceAll('"', ''),
        ];
  final title = RegExp(r'^# (.+)$', multiLine: true).firstMatch(body);
  final description = title?.group(1)?.trim() ?? path;

  final header = globs.isEmpty
      ? 'trigger: always_on\ndescription: $description'
      : 'trigger: glob\nglobs: "${globs.join(', ')}"\n'
            'description: $description';
  return '---\n$header\n---\n$body';
}

/// Claude's tool names in a hook matcher, as Antigravity's edit tools.
/// Claude's `Edit` matcher also matches `MultiEdit`, so it maps to both.
const _antigravityTools = {
  'Edit': ['replace_file_content', 'multi_replace_file_content'],
  'MultiEdit': ['multi_replace_file_content'],
  'Write': ['write_to_file'],
  'Bash': ['run_command'],
};

/// `.claude/settings.json`'s hooks in Antigravity's `.agents/hooks.json`
/// shape: one named entry, each event's groups with their matchers mapped
/// to Antigravity's tool names. Commands are kept as they are.
String _toAntigravityHooks(String claudeSettings) {
  final settings = jsonDecode(claudeSettings) as Map<String, dynamic>;
  final hooks = (settings['hooks'] as Map<String, dynamic>?) ?? {};
  final events = <String, dynamic>{};
  for (final MapEntry(key: event, value: groups) in hooks.entries) {
    events[event] = [
      for (final group in (groups as List).cast<Map<String, dynamic>>())
        {
          if (group['matcher'] case final String matcher)
            'matcher': {
              for (final tool in matcher.split('|'))
                ...(_antigravityTools[tool] ?? [tool]),
            }.join('|'),
          'hooks': group['hooks'],
        },
    ];
  }
  const encoder = JsonEncoder.withIndent('  ');
  return '${encoder.convert({'project': events})}\n';
}
