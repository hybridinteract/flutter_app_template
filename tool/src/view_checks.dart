// View-code checks for tool/check_architecture.dart: the rules in
// .claude/rules/views.md that a linter cannot see. Applies to screens and
// their widgets (lib/features/**/views/) and the shared lib/core/widgets/.
//
// - Sizes, spacing and breakpoints: no raw sizes, offsets on AppDimensions
//   constants, per-size ternaries or screen-width cutoffs.
// - Colors: no Color(...) / Colors.x (theme, AppColors).
// - Text: no letter-bearing string literals in Text or text arguments (ARB).
// - Durations: no Duration literals (AppDurations).
// - Errors: no failure.message on screen (l10n.failureMessage).
//
// Regex-based, not a parser: comments and string contents are blanked first,
// and a false positive is fixed here, never by bending the code.

/// Screens, their widgets and the shared widgets: the code that draws.
bool isViewCode(String source) =>
    (source.startsWith('features/') && source.contains('/views/')) ||
    source.startsWith('core/widgets/');

/// Every view-rule violation in [lines] as (line number, message), sorted.
List<(int, String)> viewViolations(List<String> lines) {
  final code = _Code(lines);
  final found = <(int, String)>{};
  void flag(int offset, String message) =>
      found.add((code.lineOf(offset), message));

  _rawSizes(code.blanked, flag);
  _colors(code.blanked, flag);
  _durations(code.blanked, flag);
  _texts(code, flag);
  _failureText(code.blanked, flag);

  return found.toList()..sort((a, b) => a.$1.compareTo(b.$1));
}

typedef _Flag = void Function(int offset, String message);

// ─── Sizes, spacing and breakpoints ───────────────────────────────────────

/// Literals below this are ratios, hairlines or spinner strokes, not sizes.
const _minRawSize = 3;

/// A name ending in one of these holds a size (`tileSize`, `cardWidth`).
const _sizeSuffixes =
    'Size|Width|Height|Radius|Spacing|Padding|Gap|Elevation|Extent|Indent|'
    'Thickness';

/// Size names that do not end in a suffix above.
const _sizeWords =
    'width|height|size|dimension|radius|elevation|thickness|indent|spacing|'
    'gap|padding|extent|left|top|right|bottom|start|end|horizontal|vertical';

/// Names ending in a size suffix that count items or bytes, not pixels.
final _notASize = RegExp(
  r'^_?(?:page|batch|cache|chunk|file|sample|step)Size$',
);

const _number = r'(-?\d+(?:\.\d+)?)(?![\w.])';
const _sizeName = '(\\w*(?:$_sizeSuffixes)|$_sizeWords)';

/// `width: 36`, but not `width: 36 * scale` (a proportion).
final _sizeArgument = RegExp('\\b$_sizeName\\s*:\\s*$_number(?!\\s*[*/])');

/// `this.strokeWidth = 3.0`, `final tileSize = 158.0`.
final _sizeAssignment = RegExp(
  '\\b(?:this\\.)?$_sizeName\\s*=(?!=)\\s*$_number(?!\\s*[*/])',
);

/// Constructors whose positional arguments are sizes.
final _sizeConstructor = RegExp(
  r'\b(EdgeInsets(?:Directional)?\.(?:all|fromLTRB|fromSTEB)|'
  r'Radius\.(?:circular|elliptical)|BorderRadius(?:Directional)?\.circular|'
  r'Offset|Size(?:\.\w+)?|SizedBox\.square)\s*\(',
);

/// A number literal that is not part of a name or a member access.
final _literal = RegExp(r'(?<![\w.$])(\d+(?:\.\d+)?)(?![\w.])');

/// A double in a ternary branch: `compact ? 10.0 : 12.0` (any line layout).
final _ternaryDouble = RegExp(
  r'(?<![^\s])[?:]\s+(-?\d+\.\d+)(?![\w.])',
  multiLine: true,
);

/// `AppDimensions.x + 4` / `4 - AppDimensions.x`, but not `x * 2 + ...`.
final _offsetAfterConstant = RegExp(
  r'\bAppDimensions\.(\w+)\s*[+-]\s*(\d+(?:\.\d+)?)(?![\w.])(?!\s*[*/])',
);
final _offsetBeforeConstant = RegExp(
  r'(?<![\w.$]|[*/]\s*)(\d+(?:\.\d+)?)\s*[+-]\s*AppDimensions\.(\w+)',
);

/// Count constants (not sizes) may take part in arithmetic.
final _countConstant = RegExp(r'(?:Lines|Count|Weeks)$');

/// `screenWidth < 360` or `600 <= constraints.maxWidth`.
final _sizeCutoff = RegExp(
  r'\b(\w*(?:[Ww]idth|[Hh]eight))\s*(?:[<>]=?|==)\s*(\d+(?:\.\d+)?)(?![\w.])'
  r'|(?<![\w.$])(\d+(?:\.\d+)?)\s*(?:[<>]=?|==)\s*(?:[\w.]*\.)?'
  r'(\w*(?:[Ww]idth|[Hh]eight))\b',
);

void _rawSizes(String code, _Flag flag) {
  for (final pattern in [_sizeArgument, _sizeAssignment]) {
    for (final m in pattern.allMatches(code)) {
      if (_notASize.hasMatch(m.group(1)!) || !_isSize(m.group(2)!)) continue;
      flag(m.start, 'raw size "${m.group(0)}"; name it in AppDimensions');
    }
  }

  for (final m in _sizeConstructor.allMatches(code)) {
    final args = _argumentsAt(code, m.end);
    for (final literal in _literal.allMatches(args)) {
      if (_isProportionOrOffset(args, literal.start, literal.end)) continue;
      if (!_isSize(literal.group(1)!)) continue;
      flag(
        m.end + literal.start,
        'raw size ${literal.group(1)} in ${m.group(1)}(...); '
        'name it in AppDimensions',
      );
    }
  }

  for (final m in _ternaryDouble.allMatches(code)) {
    if (!_isSize(m.group(1)!)) continue;
    flag(
      m.start,
      'per-size variant ${m.group(1)} in a ternary; name each value in '
      'AppDimensions (fooCompact / foo / fooWide)',
    );
  }

  void offset(int at, String constant, String literal) {
    if (_countConstant.hasMatch(constant) || double.parse(literal) == 0) {
      return;
    }
    flag(
      at,
      'offset $literal on AppDimensions.$constant; give the value its own '
      'named constant in AppDimensions',
    );
  }

  for (final m in _offsetAfterConstant.allMatches(code)) {
    offset(m.start, m.group(1)!, m.group(2)!);
  }
  for (final m in _offsetBeforeConstant.allMatches(code)) {
    offset(m.start, m.group(2)!, m.group(1)!);
  }

  for (final m in _sizeCutoff.allMatches(code)) {
    if (!_isSize(m.group(2) ?? m.group(3)!)) continue;
    flag(
      m.start,
      'screen-size cutoff "${m.group(0)}"; add it to ScreenBreakpoints with '
      'an isX(width) helper',
    );
  }
}

/// Whether the literal at [start, end) in [text] multiplies or divides (a
/// proportion, allowed) or offsets an AppDimensions constant (reported by the
/// offset check, so not twice).
bool _isProportionOrOffset(String text, int start, int end) {
  final before = text.substring(0, start).trimRight();
  final after = text.substring(end).trimLeft();
  return RegExp(r'[*/]$').hasMatch(before) ||
      RegExp(r'^[*/]').hasMatch(after) ||
      RegExp(r'AppDimensions\.\w+\s*[+-]$').hasMatch(before) ||
      RegExp(r'^[+-]\s*AppDimensions\.').hasMatch(after);
}

bool _isSize(String literal) => double.parse(literal).abs() >= _minRawSize;

// ─── Colors ──────────────────────────────────────────────────────────────

/// `Color(0xFF...)`, `Color.fromARGB(...)`, `Colors.red`; `Colors.transparent`
/// is not a color choice and is allowed.
final _rawColor = RegExp(
  r'\bColor(?:\.from\w+)?\s*\(|\bColors\.(?!transparent\b)\w+',
);

void _colors(String code, _Flag flag) {
  for (final m in _rawColor.allMatches(code)) {
    flag(
      m.start,
      'raw color "${m.group(0)}"; use context.colorScheme, or AppColors for '
      'a color the scheme lacks',
    );
  }
}

// ─── Durations ───────────────────────────────────────────────────────────

/// `Duration(milliseconds: 300)`; `Duration.zero` and `Duration(seconds: x)`
/// with a named value are fine.
final _rawDuration = RegExp(r'\bDuration\s*\([^)]*?\b\w+\s*:\s*(\d+)(?![\w.])');

void _durations(String code, _Flag flag) {
  for (final m in _rawDuration.allMatches(code)) {
    if (int.parse(m.group(1)!) == 0) continue;
    flag(
      m.start,
      'raw duration "${m.group(0)})"; use AppDurations (motion) or '
      'AppConstants (debounce, timeouts)',
    );
  }
}

// ─── User-facing text ────────────────────────────────────────────────────

/// Where user-facing text goes: the first argument of Text / SelectableText,
/// or a named text argument. The whole expression is checked, so a fallback
/// in a ternary or `??` is caught too.
final _textSlot = RegExp(
  r'\b(?:Text|SelectableText)\(|'
  r'\b(?:text|label|labelText|hintText|helperText|errorText|counterText|'
  r'prefixText|suffixText|tooltip|message|semanticLabel|semanticsLabel|'
  r'title|subtitle|content|actionText|confirmText|cancelText)\s*:',
);
final _interpolation = RegExp(r'\$\{[^}]*\}|\$\w+');
final _letter = RegExp(r'\p{L}', unicode: true);

void _texts(_Code code, _Flag flag) {
  for (final slot in _textSlot.allMatches(code.blanked)) {
    final end = _expressionEnd(code.blanked, slot.end);
    final expression = code.withStrings.substring(slot.end, end);
    for (final literal in _stringLiteral.allMatches(expression)) {
      final text = literal.group(0)!;
      if (!_letter.hasMatch(text.replaceAll(_interpolation, ''))) continue;
      flag(
        slot.end + literal.start,
        'hardcoded text $text; add an ARB key and read it with context.l10n',
      );
    }
  }
}

/// End of the expression starting at [start]: the first top-level `,`, `;`
/// or closing bracket.
int _expressionEnd(String code, int start) {
  var depth = 0;
  for (var i = start; i < code.length; i++) {
    final char = code[i];
    if ('([{'.contains(char)) {
      depth++;
    } else if (')]}'.contains(char)) {
      if (depth == 0) return i;
      depth--;
    } else if ((char == ',' || char == ';') && depth == 0) {
      return i;
    }
  }
  return code.length;
}

/// `failure.message` / `state.failure?.message`: English text for logs.
final _failureMessage = RegExp(r'\b[fF]ailure[!?]?\.message\b');

void _failureText(String code, _Flag flag) {
  for (final m in _failureMessage.allMatches(code)) {
    flag(
      m.start,
      'shows "${m.group(0)}" (English, for logs); use '
      'l10n.failureMessage(failure, fallback: ...)',
    );
  }
}

// ─── Source handling ─────────────────────────────────────────────────────

final _lineComment = RegExp(r'^\s*//');
final _stringLiteral = RegExp(r'''r?'(?:\\.|[^'\\])*'|r?"(?:\\.|[^"\\])*"''');

/// A file with comments removed, in two same-length forms: [blanked] (string
/// contents replaced by spaces) and [withStrings] (strings kept).
class _Code {
  _Code(List<String> lines) {
    final blanked = <String>[];
    final withStrings = <String>[];
    var inBlockComment = false;
    for (final line in lines) {
      var keep = true;
      if (inBlockComment) {
        if (line.contains('*/')) inBlockComment = false;
        keep = false;
      } else if (_lineComment.hasMatch(line)) {
        keep = false;
      } else if (line.trimLeft().startsWith('/*')) {
        inBlockComment = !line.contains('*/');
        keep = false;
      }
      if (!keep) {
        blanked.add('');
        withStrings.add('');
        continue;
      }
      final code = _blankInterpolations(line);
      final noStrings = code.replaceAllMapped(
        _stringLiteral,
        (m) => "'${' ' * (m.group(0)!.length - 2)}'",
      );
      final comment = noStrings.indexOf('//');
      final end = comment == -1 ? code.length : comment;
      blanked.add(noStrings.substring(0, end));
      withStrings.add(code.substring(0, end));
    }
    this.blanked = blanked.join('\n');
    this.withStrings = withStrings.join('\n');
    _lineStarts = [0];
    for (var i = 0; i < this.blanked.length; i++) {
      if (this.blanked.codeUnitAt(i) == 0x0A) _lineStarts.add(i + 1);
    }
  }

  late final String blanked;
  late final String withStrings;
  late final List<int> _lineStarts;

  /// 1-based line of [offset] (the same in both forms).
  int lineOf(int offset) {
    var line = 0;
    while (line + 1 < _lineStarts.length && _lineStarts[line + 1] <= offset) {
      line++;
    }
    return line + 1;
  }
}

/// [line] with every `${...}` interpolation replaced by spaces (same length),
/// so quotes nested inside one do not end its string early.
String _blankInterpolations(String line) {
  final out = StringBuffer();
  var i = 0;
  while (i < line.length) {
    if (line.startsWith(r'${', i)) {
      var depth = 0;
      var j = i + 1;
      for (; j < line.length; j++) {
        if (line[j] == '{') depth++;
        if (line[j] == '}' && --depth == 0) break;
      }
      final end = j < line.length ? j + 1 : line.length;
      out.write(' ' * (end - i));
      i = end;
    } else {
      out.write(line[i++]);
    }
  }
  return out.toString();
}

/// The text between the `(` that ends at [start] and its matching `)`.
String _argumentsAt(String code, int start) {
  var depth = 1;
  for (var i = start; i < code.length; i++) {
    final char = code[i];
    if (char == '(') depth++;
    if (char == ')' && --depth == 0) return code.substring(start, i);
  }
  return code.substring(start);
}
