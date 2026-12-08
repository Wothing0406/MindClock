import 'package:flutter/widgets.dart';

class MathFormulaText extends StatelessWidget {
  const MathFormulaText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  static const Set<String> _validElements = <String>{
    'H', 'He', 'Li', 'Be', 'B', 'C', 'N', 'O', 'F', 'Ne',
    'Na', 'Mg', 'Al', 'Si', 'P', 'S', 'Cl', 'Ar', 'K', 'Ca',
    'Sc', 'Ti', 'V', 'Cr', 'Mn', 'Fe', 'Co', 'Ni', 'Cu', 'Zn',
    'Ga', 'Ge', 'As', 'Se', 'Br', 'Kr', 'Rb', 'Sr', 'Ag', 'Cd',
    'Sn', 'Sb', 'Te', 'I', 'Xe', 'Cs', 'Ba', 'Pt', 'Au', 'Hg', 'Pb',
  };

  static const Map<String, String> _latexSymbols = <String, String>{
    r'\leq': '≤',
    r'\geq': '≥',
    r'\neq': '≠',
    r'\approx': '≈',
    r'\equiv': '≡',
    r'\rightleftharpoons': '⇌',
    r'\Leftrightarrow': '⇔',
    r'\Rightarrow': '⇒',
    r'\rightarrow': '→',
    r'\leftarrow': '←',
    r'\uparrow': '↑',
    r'\downarrow': '↓',
    r'\varepsilon': 'ε',
    r'\varphi': 'φ',
    r'\lambda': 'λ',
    r'\Omega': 'Ω',
    r'\omega': 'ω',
    r'\Delta': 'Δ',
    r'\delta': 'δ',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\theta': 'θ',
    r'\sigma': 'σ',
    r'\infty': '∞',
    r'\times': '×',
    r'\cdot': '·',
    r'\perp': '⊥',
    r'\parallel': '∥',
    r'\angle': '∠',
    r'\triangle': '△',
    r'\subset': '⊂',
    r'\cup': '∪',
    r'\cap': '∩',
    r'\in': '∈',
    r'\pi': 'π',
    r'\mu': 'μ',
    r'\phi': 'φ',
    r'\int': '∫',
    r'\sum': '∑',
    r'\le': '≤',
    r'\ge': '≥',
    r'\ne': '≠',
    r'\pm': '±',
  };

  static ({String content, int nextIndex})? _readBraced(
    String src,
    int openBraceIdx,
  ) {
    if (openBraceIdx >= src.length || src[openBraceIdx] != '{') return null;
    int depth = 0;
    for (int i = openBraceIdx; i < src.length; i++) {
      if (src[i] == '{') {
        depth += 1;
      } else if (src[i] == '}') {
        depth -= 1;
        if (depth == 0) {
          return (
            content: src.substring(openBraceIdx + 1, i),
            nextIndex: i + 1,
          );
        }
      }
    }
    return null;
  }

  static bool isValidChemicalFormula(String rawToken) {
    final String clean = rawToken.trim();
    if (clean.length < 2 || clean.length > 30) return false;
    if (clean.contains('_') || clean.contains(r'\')) return false;
    if (!RegExp(r'[0-9]').hasMatch(clean)) return false;
    if (RegExp(r'^[0-9]+$').hasMatch(clean)) return false;

    final String core = clean.replaceFirst(RegExp(r'(?:\^?\{?[0-9]*[+-]\}?)$'), '');
    if (core.isEmpty || !RegExp(r'^[A-Z(\[]').hasMatch(core)) return false;

    int i = 0;
    int elements = 0;
    while (i < core.length) {
      final String ch = core[i];
      if ('()[]·.'.contains(ch) || (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57)) {
        i += 1;
        continue;
      }
      final int cu = ch.codeUnitAt(0);
      if (cu >= 65 && cu <= 90) {
        if (i + 1 < core.length) {
          final int nextCu = core.codeUnitAt(i + 1);
          if (nextCu >= 97 && nextCu <= 122) {
            final String two = core.substring(i, i + 2);
            if (_validElements.contains(two)) {
              elements += 1;
              i += 2;
              continue;
            }
          }
        }
        if (_validElements.contains(ch)) {
          elements += 1;
          i += 1;
          continue;
        }
        return false;
      }
      return false;
    }
    return elements >= 1;
  }

  static String _expandChemicalSubscripts(String input) {
    return input.replaceAllMapped(
      RegExp(r'(^|[\s(,;:])([A-Z][A-Za-z0-9()\[\]]{1,26})(?=$|[\s).,;:?!])'),
      (Match m) {
        final String lead = m.group(1)!;
        final String cand = m.group(2)!;
        if (!isValidChemicalFormula(cand)) return m.group(0)!;
        final String converted = cand.replaceAllMapped(
          RegExp(r'([A-Za-z)\]])([0-9]+)'),
          (Match sub) => '${sub.group(1)}_{${sub.group(2)}}',
        );
        return '$lead$converted';
      },
    );
  }

  static String _expandProseVectors(String input) {
    return input.replaceAllMapped(
      RegExp(
        r'\b(véc-tơ|vectơ)(\s+(?:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực|cảm ứng từ|điện trường))?\s+([A-Z]{2}|[a-zA-Z])(?=\s*(?:=|\(|,|;|\.|\s|$))',
        caseSensitive: false,
      ),
      (Match m) {
        final String sym = m.group(3)!;
        return '${m.group(1)}${m.group(2) ?? ''} \\vec{$sym}';
      },
    );
  }

  static String _replaceCommonSymbols(String raw, {required bool stripFracAndSqrt}) {
    String out = raw;
    if (stripFracAndSqrt) {
      int guard = 0;
      while (out.contains(r'\frac{') && guard < 12) {
        guard += 1;
        final int idx = out.indexOf(r'\frac{');
        final ({String content, int nextIndex})? num = _readBraced(out, idx + 5);
        if (num == null) break;
        final ({String content, int nextIndex})? den = _readBraced(out, num.nextIndex);
        if (den == null) break;
        String wrap(String v) =>
            RegExp(r'^[A-Za-z0-9.]+$').hasMatch(v) ? v : '($v)';
        out =
            '${out.substring(0, idx)}${wrap(num.content)}/${wrap(den.content)}${out.substring(den.nextIndex)}';
      }
      guard = 0;
      while (out.contains(r'\sqrt{') && guard < 12) {
        guard += 1;
        final int idx = out.indexOf(r'\sqrt{');
        final ({String content, int nextIndex})? rad = _readBraced(out, idx + 5);
        if (rad == null) break;
        out =
            '${out.substring(0, idx)}√(${rad.content})${out.substring(rad.nextIndex)}';
      }
      out = out.replaceAllMapped(
        RegExp(r'\\(?:vec|overrightarrow)\{([^{}]+)\}'),
        (Match m) => '${m.group(1)}⃗',
      );
    }

    out = out.replaceAllMapped(
      RegExp(r'\\(?:mathrm|text|mathbf|mathit)\{([^{}]*)\}'),
      (Match m) => m.group(1)!,
    );
    out = out
        .replaceAll(r'^\circ', '°')
        .replaceAll(r'^{\circ}', '°')
        .replaceAll(r'\circ', '°')
        .replaceAll(r'\%', '%')
        .replaceAll(r'\left', '')
        .replaceAll(r'\right', '')
        .replaceAll(r'\,', ' ')
        .replaceAll(r'\;', ' ')
        .replaceAll(r'\quad', ' ')
        .replaceAll(r'\lim', 'lim')
        .replaceAll(r'\log', 'log')
        .replaceAll(r'\ln', 'ln')
        .replaceAll(r'\sin', 'sin')
        .replaceAll(r'\cos', 'cos')
        .replaceAll(r'\tan', 'tan');

    for (final MapEntry<String, String> entry in _latexSymbols.entries) {
      out = out.replaceAll(entry.key, entry.value);
    }

    if (stripFracAndSqrt) {
      out = out.replaceAllMapped(
        RegExp(r'\bsqrt\(([^()]+)\)'),
        (Match m) => '√(${m.group(1)})',
      );
    }

    out = out
        .replaceAll('->', '→')
        .replaceAll('>=', '≥')
        .replaceAll('<=', '≤')
        .replaceAll('!=', '≠')
        .replaceAll(r'\[', '')
        .replaceAll(r'\]', '')
        .replaceAll(r'\(', '')
        .replaceAll(r'\)', '')
        .replaceAll(r'$', '');
    return out;
  }

  static String normalizeReadableSymbols(String raw) {
    return _replaceCommonSymbols(raw, stripFracAndSqrt: true);
  }

  static List<InlineSpan> _buildLeafSpans(String input, TextStyle baseStyle) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp supSubPattern = RegExp(
      r'([\^_])(?:\{([^{}]+)\}|(-?\d+|[A-Za-z]))',
    );
    int cursor = 0;
    final double baseSize = baseStyle.fontSize ?? 15;
    for (final RegExpMatch match in supSubPattern.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: input.substring(cursor, match.start)));
      }
      final String scriptText = match.group(2) ?? match.group(3) ?? '';
      final bool isSub = match.group(1) == '_';
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.top,
          child: Transform.translate(
            offset: Offset(0, baseSize * (isSub ? 0.22 : -0.22)),
            child: Text(
              scriptText,
              style: baseStyle.copyWith(
                fontSize: baseSize * 0.72,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor)));
    }
    if (spans.isEmpty && input.isNotEmpty) {
      spans.add(TextSpan(text: input));
    }
    return spans;
  }

  static List<InlineSpan> _buildRichMathSpans(
    String rawInput,
    TextStyle baseStyle, {
    int depth = 0,
  }) {
    String working = _replaceCommonSymbols(
      _expandChemicalSubscripts(_expandProseVectors(rawInput)),
      stripFracAndSqrt: depth >= 3,
    );
    if (depth >= 3) {
      return _buildLeafSpans(working, baseStyle);
    }

    working = working.replaceAllMapped(
      RegExp(r'\bsqrt\(([^()]+)\)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );
    working = working.replaceAllMapped(
      RegExp(r'√\(([^()]+)\)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );
    working = working.replaceAllMapped(
      RegExp(r'√([0-9]+[A-Za-z0-9]*)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );

    final List<InlineSpan> out = <InlineSpan>[];
    final double baseSize = baseStyle.fontSize ?? 15;
    final Color inkColor = baseStyle.color ?? const Color(0xFF2B2118);
    int i = 0;
    int plainStart = 0;

    void flushPlain(int end) {
      if (end > plainStart) {
        out.addAll(_buildLeafSpans(working.substring(plainStart, end), baseStyle));
      }
    }

    while (i < working.length) {
      if (working.startsWith(r'\frac{', i)) {
        final ({String content, int nextIndex})? num = _readBraced(working, i + 5);
        final ({String content, int nextIndex})? den =
            num != null ? _readBraced(working, num.nextIndex) : null;
        if (num != null && den != null) {
          flushPlain(i);
          final TextStyle subStyle = baseStyle.copyWith(
            fontSize: baseSize * 0.84,
            height: 1.15,
          );
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text.rich(
                        TextSpan(
                          style: subStyle,
                          children: _buildRichMathSpans(
                            num.content,
                            subStyle,
                            depth: depth + 1,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Container(
                        height: 1.25,
                        constraints: const BoxConstraints(minWidth: 12),
                        color: inkColor,
                      ),
                      Text.rich(
                        TextSpan(
                          style: subStyle,
                          children: _buildRichMathSpans(
                            den.content,
                            subStyle,
                            depth: depth + 1,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          i = den.nextIndex;
          plainStart = i;
          continue;
        }
      }

      if (working.startsWith(r'\sqrt{', i)) {
        final ({String content, int nextIndex})? rad = _readBraced(working, i + 5);
        if (rad != null) {
          flushPlain(i);
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '√',
                    style: baseStyle.copyWith(
                      fontSize: baseSize * 1.06,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.only(top: 1, left: 1, right: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: inkColor, width: 1.25),
                      ),
                    ),
                    child: Text.rich(
                      TextSpan(
                        style: baseStyle.copyWith(height: 1.1),
                        children: _buildRichMathSpans(
                          rad.content,
                          baseStyle,
                          depth: depth + 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          i = rad.nextIndex;
          plainStart = i;
          continue;
        }
      }

      if (working.startsWith(r'\vec{', i) ||
          working.startsWith(r'\overrightarrow{', i)) {
        final int braceOffset = working.startsWith(r'\vec{', i) ? 4 : 15;
        final ({String content, int nextIndex})? vecArg =
            _readBraced(working, i + braceOffset);
        if (vecArg != null) {
          flushPlain(i);
          out.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '→',
                      style: baseStyle.copyWith(
                        fontSize: baseSize * 0.68,
                        fontWeight: FontWeight.w800,
                        height: 0.7,
                      ),
                    ),
                    Text(
                      vecArg.content,
                      style: baseStyle.copyWith(height: 1.05),
                    ),
                  ],
                ),
              ),
            ),
          );
          i = vecArg.nextIndex;
          plainStart = i;
          continue;
        }
      }

      i += 1;
    }

    flushPlain(working.length);
    if (out.isEmpty) {
      out.add(TextSpan(text: working));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle effectiveStyle =
        style ?? DefaultTextStyle.of(context).style;
    return Semantics(
      label: normalizeReadableSymbols(text),
      child: Text.rich(
        TextSpan(
          style: effectiveStyle,
          children: _buildRichMathSpans(text, effectiveStyle),
        ),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow ?? TextOverflow.clip,
      ),
    );
  }
}
