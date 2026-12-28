import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_math_fork/flutter_math.dart';

enum MathSegmentKind { text, latex }

class MathTextSegment {
  const MathTextSegment({
    required this.kind,
    required this.content,
    this.displayMode = false,
  });

  final MathSegmentKind kind;
  final String content;
  final bool displayMode;
}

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

  static const Set<String> _knownTexCommands = <String>{
    'frac', 'dfrac', 'tfrac', 'cfrac',
    'sqrt', 'vec', 'overrightarrow', 'overleftarrow', 'overline', 'widehat', 'widetilde', 'hat', 'bar', 'dot', 'ddot',
    'int', 'iint', 'oint', 'sum', 'prod', 'lim', 'limsup', 'liminf',
    'log', 'ln', 'lg', 'sin', 'cos', 'tan', 'cot', 'arcsin', 'arccos', 'arctan',
    'alpha', 'beta', 'gamma', 'delta', 'Delta', 'epsilon', 'varepsilon', 'zeta', 'eta',
    'theta', 'vartheta', 'iota', 'kappa', 'lambda', 'Lambda', 'mu', 'nu', 'xi', 'Xi',
    'pi', 'Pi', 'rho', 'sigma', 'Sigma', 'tau', 'upsilon', 'phi', 'varphi', 'Phi',
    'chi', 'psi', 'Psi', 'omega', 'Omega',
    'pm', 'mp', 'times', 'div', 'cdot', 'ast', 'star', 'circ', 'bullet',
    'leq', 'le', 'geq', 'ge', 'neq', 'ne', 'approx', 'equiv', 'sim', 'simeq', 'propto',
    'perp', 'parallel', 'angle', 'triangle', 'infty', 'partial', 'nabla', 'forall', 'exists',
    'in', 'notin', 'subset', 'subseteq', 'supset', 'supseteq', 'cup', 'cap', 'setminus', 'emptyset',
    'rightarrow', 'to', 'leftarrow', 'leftrightarrow', 'Rightarrow', 'Leftarrow', 'Leftrightarrow', 'iff',
    'uparrow', 'downarrow', 'rightleftharpoons', 'xrightarrow', 'xleftarrow',
    'mathrm', 'mathbf', 'mathit', 'mathcal', 'mathbb', 'text', 'textbf', 'textit',
    'binom', 'choose', 'left', 'right',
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
    r'\to': '→',
    r'\leftarrow': '←',
    r'\uparrow': '↑',
    r'\downarrow': '↓',
    r'\varepsilon': 'ε',
    r'\varphi': 'φ',
    r'\lambda': 'λ',
    r'\Lambda': 'Λ',
    r'\Omega': 'Ω',
    r'\omega': 'ω',
    r'\Delta': 'Δ',
    r'\delta': 'δ',
    r'\alpha': 'α',
    r'\beta': 'β',
    r'\gamma': 'γ',
    r'\theta': 'θ',
    r'\sigma': 'σ',
    r'\Sigma': 'Σ',
    r'\infty': '∞',
    r'\times': '×',
    r'\div': '÷',
    r'\cdot': '·',
    r'\perp': '⊥',
    r'\parallel': '∥',
    r'\angle': '∠',
    r'\triangle': '△',
    r'\subset': '⊂',
    r'\subseteq': '⊆',
    r'\cup': '∪',
    r'\cap': '∩',
    r'\in': '∈',
    r'\notin': '∉',
    r'\emptyset': '∅',
    r'\pi': 'π',
    r'\mu': 'μ',
    r'\phi': 'φ',
    r'\int': '∫',
    r'\sum': '∑',
    r'\prod': '∏',
    r'\le': '≤',
    r'\ge': '≥',
    r'\ne': '≠',
    r'\pm': '±',
    r'\mp': '∓',
  };

  static const Map<String, String> _unicodeSubToDigit = <String, String>{
    '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
    '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
  };

  static const Map<String, String> _unicodeSupToCaret = <String, String>{
    '⁰': '^{0}', '¹': '^{1}', '²': '^{2}', '³': '^{3}', '⁴': '^{4}',
    '⁵': '^{5}', '⁶': '^{6}', '⁷': '^{7}', '⁸': '^{8}', '⁹': '^{9}',
    '⁺': '^{+}', '⁻': '^{-}',
  };

  static ({String content, int nextIndex})? _readBraced(
    String src,
    int openBraceIdx,
  ) {
    if (openBraceIdx >= src.length || src[openBraceIdx] != '{') return null;
    int depth = 0;
    for (int i = openBraceIdx; i < src.length; i++) {
      if (src[i] == r'\' && i + 1 < src.length) {
        i += 1;
        continue;
      }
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

  static ({String content, int nextIndex})? _readBracketed(
    String src,
    int openBracketIdx,
  ) {
    if (openBracketIdx >= src.length || src[openBracketIdx] != '[') return null;
    int depth = 0;
    for (int i = openBracketIdx; i < src.length; i++) {
      if (src[i] == '[') {
        depth += 1;
      } else if (src[i] == ']') {
        depth -= 1;
        if (depth == 0) {
          return (
            content: src.substring(openBracketIdx + 1, i),
            nextIndex: i + 1,
          );
        }
      }
    }
    return null;
  }

  static String _normalizeUnicodeInChemCandidate(String raw) {
    final StringBuffer buf = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      final String ch = raw[i];
      if (_unicodeSubToDigit.containsKey(ch)) {
        buf.write(_unicodeSubToDigit[ch]);
      } else if (_unicodeSupToCaret.containsKey(ch)) {
        buf.write(_unicodeSupToCaret[ch]!.replaceAll('{', '').replaceAll('}', ''));
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  static bool isValidChemicalFormula(String rawToken) {
    final String trimmed = rawToken.trim();
    if (trimmed.contains('_') || trimmed.contains(r'\')) return false;
    final String clean = _normalizeUnicodeInChemCandidate(trimmed);
    if (clean.length < 2 || clean.length > 32) return false;
    if (clean.toLowerCase() == 'ph') return true;
    if (!RegExp(r'[0-9]').hasMatch(clean) && !RegExp(r'\^[+-]').hasMatch(clean)) {
      return false;
    }
    if (RegExp(r'^[0-9]+$').hasMatch(clean)) return false;

    final String core =
        clean.replaceFirst(RegExp(r'(?:\^?\{?[0-9]*[+-]\}?)$'), '');
    if (core.isEmpty || !RegExp(r'^[A-Z(\[]').hasMatch(core)) return false;

    int i = 0;
    int elements = 0;
    while (i < core.length) {
      final String ch = core[i];
      final int cu = ch.codeUnitAt(0);
      if ('()[]·.'.contains(ch) || (cu >= 48 && cu <= 57)) {
        i += 1;
        continue;
      }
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

  static String chemicalTokenToLatex(String rawToken) {
    final String clean = _normalizeUnicodeInChemCandidate(rawToken.trim());
    final RegExpMatch? ionMatch = RegExp(
      r'^([A-Za-z0-9()\[\].·]+?)(?:\^\{?([0-9]*[+-])\}?|([2-9][+-]))$',
    ).firstMatch(clean);
    final String body = ionMatch != null ? ionMatch.group(1)! : clean;
    final String charge = ionMatch != null
        ? (ionMatch.group(2) ?? ionMatch.group(3) ?? '')
        : '';
    final String formattedBody = body.replaceAllMapped(
      RegExp(r'([A-Za-z)\]])([0-9]+)'),
      (Match m) => '${m.group(1)}_{${m.group(2)}}',
    );
    if (charge.isNotEmpty) {
      return '\\mathrm{$formattedBody}^{$charge}';
    }
    return '\\mathrm{$formattedBody}';
  }

  static String toCanonicalLatex(String rawTex) {
    String tex = rawTex.trim();
    if (tex.isEmpty) return tex;

    final StringBuffer normalizedBuf = StringBuffer();
    for (int i = 0; i < tex.length; i++) {
      final String ch = tex[i];
      if (_unicodeSubToDigit.containsKey(ch)) {
        normalizedBuf.write('_{${_unicodeSubToDigit[ch]}}');
      } else if (_unicodeSupToCaret.containsKey(ch)) {
        normalizedBuf.write(_unicodeSupToCaret[ch]);
      } else {
        normalizedBuf.write(ch);
      }
    }
    tex = normalizedBuf.toString();

    tex = tex
        .replaceAll('<=>', r' \Leftrightarrow ')
        .replaceAll('=>', r' \Rightarrow ')
        .replaceAll('->', r' \rightarrow ')
        .replaceAll('>=', r' \geq ')
        .replaceAll('<=', r' \leq ')
        .replaceAll('!=', r' \neq ')
        .replaceAll('≠', r' \neq ')
        .replaceAll('≤', r' \leq ')
        .replaceAll('≥', r' \geq ')
        .replaceAll('≈', r' \approx ')
        .replaceAll('±', r' \pm ')
        .replaceAll('×', r' \times ')
        .replaceAll('÷', r' \div ')
        .replaceAll('∞', r' \infty ')
        .replaceAll('⇌', r' \rightleftharpoons ')
        .replaceAll('⇔', r' \Leftrightarrow ')
        .replaceAll('⇒', r' \Rightarrow ')
        .replaceAll('→', r' \rightarrow ')
        .replaceAll('π', r'\pi ')
        .replaceAll('Δ', r'\Delta ')
        .replaceAll('Ω', r'\Omega ')
        .replaceAll('λ', r'\lambda ')
        .replaceAll('φ', r'\varphi ')
        .replaceAll('α', r'\alpha ')
        .replaceAll('β', r'\beta ')
        .replaceAll('γ', r'\gamma ')
        .replaceAll('θ', r'\theta ')
        .replaceAll('μ', r'\mu ')
        .replaceAll('°', r'^{\circ}')
        .replaceAllMapped(
          RegExp(r'\b(alpha|beta|gamma|omega)\b'),
          (Match m) => '\\${m.group(1)} ',
        );

    tex = tex.replaceAllMapped(
      RegExp(r'√\(([^()]+)\)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );
    tex = tex.replaceAllMapped(
      RegExp(r'√([0-9A-Za-z]+)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );
    tex = tex.replaceAllMapped(
      RegExp(r'\bsqrt\(([^()]+)\)'),
      (Match m) => '\\sqrt{${m.group(1)}}',
    );
    tex = tex.replaceAllMapped(
      RegExp(r'(?<!\\)%'),
      (_) => r'\%',
    );
    return tex.trim();
  }

  static int? _consumeBareTexExpression(String src, int backslashIdx) {
    if (backslashIdx >= src.length || src[backslashIdx] != r'\') return null;
    int i = backslashIdx + 1;
    final int cmdStart = i;
    while (i < src.length) {
      final int cu = src.codeUnitAt(i);
      if ((cu >= 65 && cu <= 90) || (cu >= 97 && cu <= 122)) {
        i += 1;
      } else {
        break;
      }
    }
    if (i == cmdStart) return null;
    final String cmd = src.substring(cmdStart, i);

    if (cmd == 'begin') {
      while (i < src.length && src[i] == ' ') {
        i += 1;
      }
      final ({String content, int nextIndex})? env = _readBraced(src, i);
      if (env == null) return null;
      final String endTag = '\\end{${env.content}}';
      final int endPos = src.indexOf(endTag, env.nextIndex);
      if (endPos == -1) return null;
      return endPos + endTag.length;
    }

    if (!_knownTexCommands.contains(cmd)) return null;

    int consumeArgsAndScripts(int pos) {
      int cur = pos;
      while (cur < src.length) {
        int ws = cur;
        while (ws < src.length && src[ws] == ' ') {
          ws += 1;
        }
        if (ws < src.length && src[ws] == '[') {
          final ({String content, int nextIndex})? br = _readBracketed(src, ws);
          if (br != null) {
            cur = br.nextIndex;
            continue;
          }
        }
        if (ws < src.length && src[ws] == '{') {
          final ({String content, int nextIndex})? arg = _readBraced(src, ws);
          if (arg != null) {
            cur = arg.nextIndex;
            continue;
          }
        }
        if (ws < src.length && (src[ws] == '^' || src[ws] == '_')) {
          int sc = ws + 1;
          while (sc < src.length && src[sc] == ' ') {
            sc += 1;
          }
          if (sc < src.length && src[sc] == '{') {
            final ({String content, int nextIndex})? arg = _readBraced(src, sc);
            if (arg != null) {
              cur = arg.nextIndex;
              continue;
            }
          } else if (sc < src.length && src[sc] == r'\') {
            final int? subCmd = _consumeBareTexExpression(src, sc);
            if (subCmd != null) {
              cur = subCmd;
              continue;
            }
          } else if (sc < src.length) {
            final RegExpMatch? tok =
                RegExp(r'^(-?\d+|[A-Za-z])').firstMatch(src.substring(sc));
            if (tok != null) {
              cur = sc + tok.group(0)!.length;
              continue;
            }
          }
        }
        break;
      }
      return cur;
    }

    i = consumeArgsAndScripts(i);

    while (i < src.length) {
      int ws = i;
      while (ws < src.length && src[ws] == ' ') {
        ws += 1;
      }
      if (ws < src.length && src.startsWith(r'\,', ws)) {
        i = ws + 2;
        continue;
      }
      if (ws < src.length && src[ws] == r'\') {
        final int? nextCmdEnd = _consumeBareTexExpression(src, ws);
        if (nextCmdEnd != null) {
          i = nextCmdEnd;
          continue;
        }
      }
      break;
    }
    return i;
  }

  static String _wrapBareTexRunsInProse(String prose) {
    if (!prose.contains(r'\')) return prose;
    final StringBuffer out = StringBuffer();
    int i = 0;
    while (i < prose.length) {
      if (prose[i] == r'\') {
        final int? endIdx = _consumeBareTexExpression(prose, i);
        if (endIdx != null && endIdx > i) {
          out.write('\$${prose.substring(i, endIdx)}\$');
          i = endIdx;
          continue;
        }
      }
      out.write(prose[i]);
      i += 1;
    }
    return out.toString();
  }

  static String _preprocessSingleLineAutoLatex(String prose) {
    if (prose.isEmpty) return prose;
    final String trimmedWhole = prose.trim();

    // Phương án chọn hoặc biểu thức độc lập dạng phân số thuần (VD: "-3/5", "A. -3/5", "3a/2")
    final RegExpMatch? optFracMatch = RegExp(
      r'^([A-E]\.\s*)?(-?(?:[0-9]+|[0-9]*[a-zA-Z]))\s*/\s*([0-9]+|[0-9]*[a-zA-Z])$',
    ).firstMatch(trimmedWhole);
    if (optFracMatch != null) {
      final String prefix = optFracMatch.group(1) ?? '';
      final String rawNum = optFracMatch.group(2)!;
      final String rawDen = optFracMatch.group(3)!;
      final String sign = rawNum.startsWith('-') ? '-' : '';
      final String cleanNum = rawNum.startsWith('-') ? rawNum.substring(1) : rawNum;
      return '$prefix\$$sign\\frac{$cleanNum}{$rawDen}\$';
    }

    String s = _wrapBareTexRunsInProse(prose);

    final List<String> protectedBlocks = <String>[];
    String protect(String texExpr) {
      final int idx = protectedBlocks.length;
      protectedBlocks.add(texExpr);
      return '\uE000$idx\uE001';
    }

    s = s.replaceAllMapped(
      RegExp(r'\$([^$\n]+)\$'),
      (Match m) => protect(m.group(1)!),
    );

    // Số viết dạng khoa học: 3.10^8, 3·10^8, 2,5.10^-4, 6,02·10^{23}
    s = s.replaceAllMapped(
      RegExp(
        r'(\d+(?:[.,]\d+)?)\s*[.·×]\s*10\s*\^\s*(?:\{([^{}]+)\}|(-?\d+))',
      ),
      (Match m) {
        final String mantissa = m.group(1)!.replaceAll(',', '{,}');
        final String expPart = m.group(2) ?? m.group(3) ?? '0';
        return protect('$mantissa \\cdot 10^{$expPart}');
      },
    );

    // Tọa độ điểm không gian / mặt phẳng: M(1; 2; 3), A(2; 1; 5), I(-2; 3)
    s = s.replaceAllMapped(
      RegExp(
        r'\b([A-Z])\s*\(\s*(-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2})\s*\)',
      ),
      (Match m) {
        final String pt = m.group(1)!;
        final String coords = m
            .group(2)!
            .split(';')
            .map((String c) => c.trim().replaceAll(',', '{,}'))
            .join(r';\,');
        return protect('$pt($coords)');
      },
    );

    // Mặt phẳng tọa độ chuẩn: (Oxy), (Oyz), (Oxz)
    s = s.replaceAllMapped(
      RegExp(r'\((Oxy|Oyz|Oxz)\)'),
      (Match m) => protect('(${m.group(1)})'),
    );

    // Ký hiệu hình học: △ABC, ∠ABC, SA ⊥ (ABCD), AB ⊥ CD, d ∥ (P), góc 60°
    s = s.replaceAllMapped(
      RegExp(r'[△∆]\s*([A-Z]{3})\b'),
      (Match m) => protect('\\triangle ${m.group(1)}'),
    );
    s = s.replaceAllMapped(
      RegExp(r'∠\s*([A-Z]{3})\b'),
      (Match m) => protect('\\widehat{${m.group(1)}}'),
    );
    s = s.replaceAllMapped(
      RegExp(
        r'\b([A-Z]{1,2}|\([A-Z]{3,4}\))\s*([⊥∥])\s*([A-Z]{1,2}|\([A-Z]{3,4}\))',
      ),
      (Match m) {
        final String op = m.group(2) == '⊥' ? r'\perp' : r'\parallel';
        return protect('${m.group(1)} $op ${m.group(3)}');
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'(\d+(?:[.,]\d+)?)\s*°(?!\s*[CFK]\b)'),
      (Match m) =>
          protect('${m.group(1)!.replaceAll(',', '{,}')}^{\\circ}'),
    );

    // Độ dài / trị tuyệt đối: |v|, |AB|, |x - 1| (không ăn xuyên dòng hoặc dấu ngăn ' | ')
    s = s.replaceAllMapped(
      RegExp(r'(^|[\s(=+\-])\|([A-Za-z0-9+\-*/^ ]{1,12})\|(?=$|[\s).,;=+\-?!])'),
      (Match m) => '${m.group(1)}${protect('|${m.group(2)!.trim()}|')}',
    );

    // Phân số đứng ngay sau dấu "=" (không theo sau bởi từ đếm đời thường): "= 1/2", "= -3/5"
    s = s.replaceAllMapped(
      RegExp(
        r'(=\s*)(-?\d+)\s*/\s*(\d+)(?!\s*(?:câu|ý|ngày|sáng|người|vé|điểm|vững|lỗi|phút|giờ|thành|bạn)\b)',
      ),
      (Match m) {
        final String rawNum = m.group(2)!;
        final String rawDen = m.group(3)!;
        final String sign = rawNum.startsWith('-') ? '-' : '';
        final String cleanNum =
            rawNum.startsWith('-') ? rawNum.substring(1) : rawNum;
        return '${m.group(1)}${protect('$sign\\frac{$cleanNum}{$rawDen}')}';
      },
    );

    s = s.replaceAllMapped(
      RegExp(
        r'\b(véc-tơ|vectơ)(\s+(?:chỉ phương|pháp tuyến|đơn vị|vận tốc|gia tốc|lực|cảm ứng từ|điện trường|độ dịch chuyển))?\s+([A-Z]{2}|[a-zA-Z])(\s*=\s*\(\s*-?\d+(?:[.,]\d+)?(?:\s*;\s*-?\d+(?:[.,]\d+)?){1,2}\s*\))?(?=\s*(?:=|\(|,|;|\.|\s|$))',
        caseSensitive: false,
      ),
      (Match m) {
        final String sym = m.group(3)!;
        final String cmd = (sym.length == 2 && sym == sym.toUpperCase())
            ? '\\overrightarrow{$sym}'
            : '\\vec{$sym}';
        final String? rawTuple = m.group(4);
        if (rawTuple != null && rawTuple.trim().isNotEmpty) {
          final String inner = rawTuple
              .substring(rawTuple.indexOf('(') + 1, rawTuple.lastIndexOf(')'))
              .split(';')
              .map((String c) => c.trim().replaceAll(',', '{,}'))
              .join(r';\,');
          return '${m.group(1)}${m.group(2) ?? ''} ${protect('$cmd = ($inner)')}';
        }
        return '${m.group(1)}${m.group(2) ?? ''} ${protect(cmd)}';
      },
    );

    // Ký hiệu chữ cái Hy Lạp đứng độc lập trong câu (VD: "đường thẳng Δ", "góc α", "chu kỳ T = 2π")
    const Map<String, String> standaloneGreekTex = <String, String>{
      'Δ': r'\Delta',
      'π': r'\pi',
      'Ω': r'\Omega',
      'α': r'\alpha',
      'β': r'\beta',
      'γ': r'\gamma',
      'ω': r'\omega',
      'φ': r'\varphi',
      'λ': r'\lambda',
      'μ': r'\mu',
      'θ': r'\theta',
    };
    s = s.replaceAllMapped(
      RegExp(r'(^|[\s(,;:=+\-*/0-9])([ΔπΩαβγωφλμθ])(?=$|[\s).,;:=+\-*/?!])'),
      (Match m) {
        final String? texSym = standaloneGreekTex[m.group(2)!];
        if (texSym == null) return m.group(0)!;
        return '${m.group(1)}${protect(texSym)}';
      },
    );

    String normalizeInnerToTex(String expr) {
      String out = expr.trim();
      const Map<String, String> supMap = <String, String>{
        '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4',
        '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9',
        '⁺': '+', '⁻': '-', 'ⁿ': 'n',
      };
      const Map<String, String> subMap = <String, String>{
        '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
        '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
        'ₙ': 'n', 'ₓ': 'x',
      };
      out = out.replaceAllMapped(
        RegExp(r'[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻ⁿ]+'),
        (Match m) {
          final String mapped = m
              .group(0)!
              .split('')
              .map((String ch) => supMap[ch] ?? ch)
              .join();
          return '^{$mapped}';
        },
      );
      out = out.replaceAllMapped(
        RegExp(r'[₀₁₂₃₄₅₆₇₈₉ₙₓ]+'),
        (Match m) {
          final String mapped = m
              .group(0)!
              .split('')
              .map((String ch) => subMap[ch] ?? ch)
              .join();
          return '_{$mapped}';
        },
      );
      out = out.replaceAllMapped(
        RegExp(r'(\d*)\s*\*?\s*(?:√|\bcăn|\bsqrt)\(([^()\n]+)\)', caseSensitive: false),
        (Match m) => '${m.group(1) ?? ''}\\sqrt{${m.group(2)!.trim()}}',
      );
      out = out.replaceAllMapped(
        RegExp(r'(\d*)\s*√(\d+[A-Za-z0-9]*)'),
        (Match m) => '${m.group(1) ?? ''}\\sqrt{${m.group(2)}}',
      );
      out = out.replaceAllMapped(
        RegExp(r'\blog(?:_?\{([0-9A-Za-z]+)\}|_?([0-9A-Za-z]+))\(([^()\n]+)\)'),
        (Match m) => '\\log_{${m.group(1) ?? m.group(2)}}(${m.group(3)})',
      );
      out = out.replaceAll('+∞', r'+\infty').replaceAll('-∞', r'-\infty').replaceAll('∞', r'\infty');
      return out;
    }

    // Giới hạn viết gọn: lim(x→1), lim(x->+∞)
    s = s.replaceAllMapped(
      RegExp(r'\blim\s*\(\s*([A-Za-z])\s*(?:→|->)\s*([^()\n]+)\)', caseSensitive: false),
      (Match m) => protect('\\lim_{${m.group(1)} \\to ${normalizeInnerToTex(m.group(2)!)}}'),
    );

    // Phân số ngoặc vuông / tròn chứa căn thức hoặc đa thức: [căn(x² + 9) - 3] / (x² - 4x), [√(x + 3) - 2] / (x - 1)
    s = s.replaceAllMapped(
      RegExp(r'\[([^\[\]\n]{2,56})\]\s*/\s*\(([^()\n]{2,44})\)'),
      (Match m) {
        final String numTex = normalizeInnerToTex(m.group(1)!);
        final String denTex = normalizeInnerToTex(m.group(2)!);
        return protect('\\frac{$numTex}{$denTex}');
      },
    );

    // Phần nguyên dưới: ⌊log₂(N)⌋ hoặc floor(log2(4096))
    s = s.replaceAllMapped(
      RegExp(r'⌊([^⌊⌋\n]+)⌋'),
      (Match m) => protect('\\lfloor ${normalizeInnerToTex(m.group(1)!)} \\rfloor'),
    );
    s = s.replaceAllMapped(
      RegExp(r'\bfloor\(([^()\n]+(?:\([^()\n]*\)[^()\n]*)*)\)', caseSensitive: false),
      (Match m) => protect('\\lfloor ${normalizeInnerToTex(m.group(1)!)} \\rfloor'),
    );

    s = s.replaceAllMapped(
      RegExp(r'(\d*)\s*\*?\s*(?:√|\bcăn|\bsqrt)\(([^()\n]+)\)', caseSensitive: false),
      (Match m) => protect('${m.group(1) ?? ''}\\sqrt{${normalizeInnerToTex(m.group(2)!)}}'),
    );
    s = s.replaceAllMapped(
      RegExp(r'(\d*)\s*√(\d+[A-Za-z0-9]*)'),
      (Match m) => protect('${m.group(1) ?? ''}\\sqrt{${m.group(2)}}'),
    );

    s = s.replaceAllMapped(
      RegExp(
        r'(-?)\(([0-9A-Za-z+\-*/^_\s⁰¹²³⁴⁵⁶⁷⁸⁹]+)\)\s*/\s*\(([0-9A-Za-z+\-*/^_\s⁰¹²³⁴⁵⁶⁷⁸⁹]+)\)',
      ),
      (Match m) {
        final String num = normalizeInnerToTex(m.group(2)!);
        final String den = normalizeInnerToTex(m.group(3)!);
        if (!RegExp(r'[A-Za-z]').hasMatch('$num$den')) return m.group(0)!;
        return protect('${m.group(1) ?? ''}\\frac{$num}{$den}');
      },
    );
    s = s.replaceAllMapped(
      RegExp(r'(^|[\s(=+\-])(-?[A-Za-z0-9]+)\s*/\s*\(([0-9A-Za-z+\-*/^\s⁰¹²³⁴⁵⁶⁷⁸⁹]+)\)'),
      (Match m) {
        final String num = m.group(2)!.trim();
        final String den = normalizeInnerToTex(m.group(3)!);
        if (!RegExp(r'[A-Za-z]').hasMatch('$num$den')) return m.group(0)!;
        final String sign = num.startsWith('-') ? '-' : '';
        final String cleanNum = num.startsWith('-') ? num.substring(1) : num;
        return '${m.group(1)}${protect('$sign\\frac{$cleanNum}{$den}')}';
      },
    );

    s = s.replaceAllMapped(
      RegExp(r'\blog(?:_?([0-9A-Za-z]+)|([₀₁₂₃₄₅₆₇₈₉]))\(([^()\n]+)\)'),
      (Match m) {
        final String rawBase = m.group(1) ?? normalizeInnerToTex(m.group(2)!).replaceAll(RegExp(r'[_^{}]'), '');
        return protect('\\log_{$rawBase}(${normalizeInnerToTex(m.group(3)!)})');
      },
    );

    s = s.replaceAllMapped(
      RegExp(
        r'(^|[\s(,;:])([A-Z][A-Za-z0-9()\[\]₀-₉⁰-⁹⁺⁻^+-]{1,28})(?=$|[\s).,;:?!])',
      ),
      (Match m) {
        final String lead = m.group(1)!;
        final String cand = m.group(2)!;
        if (isValidChemicalFormula(cand)) {
          return '$lead${protect(chemicalTokenToLatex(cand))}';
        }
        return m.group(0)!;
      },
    );

    return s.replaceAllMapped(
      RegExp(r'\uE000(\d+)\uE001'),
      (Match m) => '\$${protectedBlocks[int.parse(m.group(1)!)]}\$',
    );
  }

  static String _preprocessProseAutoLatex(String prose) {
    if (prose.isEmpty) return prose;
    if (!prose.contains('\n')) return _preprocessSingleLineAutoLatex(prose);
    return prose
        .split('\n')
        .map(_preprocessSingleLineAutoLatex)
        .join('\n');
  }

  static String repairCorruptedLatex(String raw) {
    if (raw.isEmpty) return '';
    String s = raw;
    // 1. Khôi phục lệnh LaTeX bị JSON decode thành ký tự điều khiển (\f, \t, \b, \r)
    s = s
        .replaceAllMapped(
          RegExp(r'\f(rac|orall|lat)'),
          (Match m) => '\\f${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\t(ext|imes|o\b|an\b|heta|au|riangle|frac|extbf|extrm|op)'),
          (Match m) => '\\t${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\x08(eta|inom|egin|ar|oldsymbol|igg?)'),
          (Match m) => '\\b${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\r(ightarrow|ightleftharpoons|ight|ho|floor|ceil)'),
          (Match m) => '\\r${m.group(1)}',
        );
    // 2. Ghép lại trường hợp \f bị tách xuống dòng trong biểu thức $...$ trước "rac{"
    s = s.replaceAllMapped(
      RegExp(r'(\$[^$\n]*?)\s*\r?\n\s*(rac\s*\{)'),
      (Match m) => '${m.group(1)} \\f${m.group(2)}',
    );
    // 3. Khôi phục chuỗi đã bị mất backslash trong DB cũ (rac{, ext{, imes, ightarrow...)
    s = s
        .replaceAllMapped(
          RegExp(r'(^|[^\\A-Za-z])rac(?=\s*\{)'),
          (Match m) => '${m.group(1)}\\frac',
        )
        .replaceAllMapped(
          RegExp(r'(^|[^\\A-Za-z])ext(?=\s*\{)'),
          (Match m) => '${m.group(1)}\\text',
        )
        .replaceAllMapped(
          RegExp(r'(^|[^\\A-Za-z])imes(?=\s*[\dA-Za-z(\\-])'),
          (Match m) => '${m.group(1)}\\times ',
        )
        .replaceAllMapped(
          RegExp(r'(\d)\s*imes(?=\s*\d)'),
          (Match m) => '${m.group(1)} \\times ',
        )
        .replaceAllMapped(
          RegExp(r'(^|[^\\A-Za-z])ightarrow\b'),
          (Match m) => '${m.group(1)}\\rightarrow',
        )
        .replaceAllMapped(
          RegExp(r'(^|[^\\A-Za-z])ightleftharpoons\b'),
          (Match m) => '${m.group(1)}\\rightleftharpoons',
        );
    return s;
  }

  static List<MathTextSegment> tokenizeSegments(String rawText) {
    if (rawText.isEmpty) return const <MathTextSegment>[];
    final String repaired = repairCorruptedLatex(rawText);
    final RegExp explicitRegex = RegExp(
      r'\$\$[\s\S]+?\$\$|\\\[[\s\S]+?\\\]|\\\([\s\S]+?\\\)|\$(?!\s)[^$\n]+?(?<!\s)\$|\$[A-Za-z0-9\\][^\n$]*\$',
    );

    final List<MathTextSegment> firstPass = <MathTextSegment>[];
    int lastIdx = 0;
    for (final RegExpMatch match in explicitRegex.allMatches(repaired)) {
      if (match.start > lastIdx) {
        firstPass.add(
          MathTextSegment(
            kind: MathSegmentKind.text,
            content: repaired.substring(lastIdx, match.start),
          ),
        );
      }
      final String tok = match.group(0)!;
      if (tok.startsWith(r'$$') && tok.endsWith(r'$$')) {
        firstPass.add(
          MathTextSegment(
            kind: MathSegmentKind.latex,
            content: tok.substring(2, tok.length - 2).trim(),
            displayMode: true,
          ),
        );
      } else if (tok.startsWith(r'\[') && tok.endsWith(r'\]')) {
        firstPass.add(
          MathTextSegment(
            kind: MathSegmentKind.latex,
            content: tok.substring(2, tok.length - 2).trim(),
            displayMode: true,
          ),
        );
      } else if (tok.startsWith(r'\(') && tok.endsWith(r'\)')) {
        firstPass.add(
          MathTextSegment(
            kind: MathSegmentKind.latex,
            content: tok.substring(2, tok.length - 2).trim(),
          ),
        );
      } else {
        firstPass.add(
          MathTextSegment(
            kind: MathSegmentKind.latex,
            content: tok.substring(1, tok.length - 1).trim(),
          ),
        );
      }
      lastIdx = match.end;
    }
    if (lastIdx < repaired.length) {
      firstPass.add(
        MathTextSegment(
          kind: MathSegmentKind.text,
          content: repaired.substring(lastIdx),
        ),
      );
    }

    final List<MathTextSegment> finalSegments = <MathTextSegment>[];
    final RegExp autoDollar = RegExp(r'\$([^$\n]+)\$');
    for (final MathTextSegment seg in firstPass) {
      if (seg.kind == MathSegmentKind.latex) {
        if (seg.content.isNotEmpty) {
          finalSegments.add(seg);
        }
        continue;
      }
      final String upgraded = _preprocessProseAutoLatex(seg.content);
      int cursor = 0;
      for (final RegExpMatch m in autoDollar.allMatches(upgraded)) {
        if (m.start > cursor) {
          finalSegments.add(
            MathTextSegment(
              kind: MathSegmentKind.text,
              content: upgraded.substring(cursor, m.start),
            ),
          );
        }
        final String inner = m.group(1)!.trim();
        if (inner.isNotEmpty) {
          finalSegments.add(
            MathTextSegment(
              kind: MathSegmentKind.latex,
              content: inner,
            ),
          );
        }
        cursor = m.end;
      }
      if (cursor < upgraded.length) {
        finalSegments.add(
          MathTextSegment(
            kind: MathSegmentKind.text,
            content: upgraded.substring(cursor),
          ),
        );
      }
    }
    return finalSegments;
  }

  static bool containsFormula(String raw) {
    if (raw.isEmpty) return false;
    if (RegExp(r'[\$\\^_√△∆∠⊥∥°|ΔπΩαβγωφλμθ]|<=>|=>|->|>=\s|<=\s|!=')
        .hasMatch(raw)) {
      return true;
    }
    final List<MathTextSegment> segs = tokenizeSegments(raw);
    return segs.any((MathTextSegment s) => s.kind == MathSegmentKind.latex);
  }

  static String _replaceCommonSymbols(
    String raw, {
    required bool stripFracAndSqrt,
  }) {
    String out = raw;
    if (stripFracAndSqrt) {
      int guard = 0;
      while (out.contains(r'\frac{') && guard < 16) {
        guard += 1;
        final int idx = out.indexOf(r'\frac{');
        final ({String content, int nextIndex})? num =
            _readBraced(out, idx + 5);
        if (num == null) break;
        final ({String content, int nextIndex})? den =
            _readBraced(out, num.nextIndex);
        if (den == null) break;
        String wrap(String v) =>
            RegExp(r'^[A-Za-z0-9.]+$').hasMatch(v) ? v : '($v)';
        out =
            '${out.substring(0, idx)}${wrap(num.content)}/${wrap(den.content)}${out.substring(den.nextIndex)}';
      }
      guard = 0;
      while (out.contains(r'\sqrt{') && guard < 16) {
        guard += 1;
        final int idx = out.indexOf(r'\sqrt{');
        final ({String content, int nextIndex})? rad =
            _readBraced(out, idx + 5);
        if (rad == null) break;
        out =
            '${out.substring(0, idx)}√(${rad.content})${out.substring(rad.nextIndex)}';
      }
      out = out.replaceAllMapped(
        RegExp(r'\\sqrt\[([^\]]+)\]\{([^{}]+)\}'),
        (Match m) => 'căn bậc ${m.group(1)}(${m.group(2)})',
      );
      out = out.replaceAllMapped(
        RegExp(r'\\(?:vec|overrightarrow)\{([^{}]+)\}'),
        (Match m) => '${m.group(1)}⃗',
      );
    }

    out = out.replaceAllMapped(
      RegExp(r'\\(?:mathrm|text|mathbf|mathit|mathcal|mathbb)\{([^{}]*)\}'),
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
        .replaceAll(r'\tan', 'tan')
        .replaceAll(r'\cot', 'cot');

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
        .replaceAll('<=>', '⇔')
        .replaceAll('=>', '⇒')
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

  static List<InlineSpan> _buildProseAndScriptSpans(
    String input,
    TextStyle baseStyle,
  ) {
    final String working = _replaceCommonSymbols(
      input,
      stripFracAndSqrt: false,
    );
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp supSubPattern = RegExp(
      r'([\^_])(?:\{([^{}]+)\}|(-?\d+|[A-Za-zÀ-ỹ]+))',
    );
    int cursor = 0;
    final double baseSize = baseStyle.fontSize ?? 15;
    for (final RegExpMatch match in supSubPattern.allMatches(working)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: working.substring(cursor, match.start)));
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
    if (cursor < working.length) {
      spans.add(TextSpan(text: working.substring(cursor)));
    }
    if (spans.isEmpty && working.isNotEmpty) {
      spans.add(TextSpan(text: working));
    }
    return spans;
  }

  static Widget _buildKatexWidget(
    String rawLatex,
    TextStyle baseStyle, {
    required bool displayMode,
  }) {
    final String canonical = toCanonicalLatex(rawLatex);
    final double baseSize = baseStyle.fontSize ?? 15.5;
    final TextStyle mathTextStyle = baseStyle.copyWith(
      fontSize: displayMode ? baseSize * 1.06 : baseSize * 1.02,
      height: 1.15,
    );
    final Widget mathNode = Math.tex(
      canonical,
      mathStyle: displayMode ? MathStyle.display : MathStyle.text,
      textStyle: mathTextStyle,
      onErrorFallback: (_) => Text.rich(
        TextSpan(
          style: baseStyle,
          children: _buildProseAndScriptSpans(
            normalizeReadableSymbols(rawLatex),
            baseStyle,
          ),
        ),
      ),
    );
    final double estWidth =
        (canonical.length.clamp(2, 36) * baseSize * 0.48) + 8.0;
    final double estHeight =
        canonical.contains(r'\frac') || displayMode ? baseSize * 2.1 : baseSize * 1.35;

    return _KatexIntrinsicSafeBox(
      estimatedWidth: estWidth,
      estimatedHeight: estHeight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: displayMode ? 2 : 1,
            vertical: displayMode ? 3 : 0.5,
          ),
          child: ExcludeSemantics(child: mathNode),
        ),
      ),
    );
  }

  Widget _buildSingleLineRich(String lineText, TextStyle effectiveStyle) {
    if (lineText.isEmpty || !containsFormula(lineText)) {
      return Text(
        lineText,
        style: effectiveStyle,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    final List<MathTextSegment> segments = tokenizeSegments(lineText);
    final List<InlineSpan> spans = <InlineSpan>[];
    for (final MathTextSegment seg in segments) {
      if (seg.kind == MathSegmentKind.latex) {
        if (seg.displayMode && spans.isNotEmpty) {
          spans.add(const TextSpan(text: '\n'));
        }
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _buildKatexWidget(
              seg.content,
              effectiveStyle,
              displayMode: seg.displayMode,
            ),
          ),
        );
        if (seg.displayMode) {
          spans.add(const TextSpan(text: '\n'));
        }
      } else {
        spans.addAll(_buildProseAndScriptSpans(seg.content, effectiveStyle));
      }
    }
    return Text.rich(
      TextSpan(
        style: effectiveStyle,
        children: spans,
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle effectiveStyle =
        style ?? DefaultTextStyle.of(context).style;
    if (text.contains('\n') && maxLines == null) {
      final List<String> lines = text
          .split('\n')
          .map((String l) => l.trim())
          .where((String l) => l.isNotEmpty)
          .toList(growable: false);
      if (lines.length > 1) {
        return Semantics(
          label: normalizeReadableSymbols(text),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < lines.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i + 1 < lines.length ? 5.0 : 0.0),
                  child: _buildSingleLineRich(lines[i], effectiveStyle),
                ),
            ],
          ),
        );
      }
    }
    return Semantics(
      label: normalizeReadableSymbols(text),
      child: _buildSingleLineRich(text, effectiveStyle),
    );
  }
}

class _KatexIntrinsicSafeBox extends SingleChildRenderObjectWidget {
  const _KatexIntrinsicSafeBox({
    required this.estimatedWidth,
    required this.estimatedHeight,
    required super.child,
  });

  final double estimatedWidth;
  final double estimatedHeight;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderKatexIntrinsicSafeBox(
      estimatedWidth: estimatedWidth,
      estimatedHeight: estimatedHeight,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderKatexIntrinsicSafeBox renderObject,
  ) {
    renderObject
      ..estimatedWidth = estimatedWidth
      ..estimatedHeight = estimatedHeight;
  }
}

class _RenderKatexIntrinsicSafeBox extends RenderProxyBox {
  _RenderKatexIntrinsicSafeBox({
    required double estimatedWidth,
    required double estimatedHeight,
  })  : _estimatedWidth = estimatedWidth,
        _estimatedHeight = estimatedHeight;

  double _estimatedWidth;
  set estimatedWidth(double value) {
    if (_estimatedWidth == value) return;
    _estimatedWidth = value;
    markNeedsLayout();
  }

  double _estimatedHeight;
  set estimatedHeight(double value) {
    if (_estimatedHeight == value) return;
    _estimatedHeight = value;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    return constraints.constrain(Size(_estimatedWidth, _estimatedHeight));
  }

  @override
  double computeMinIntrinsicWidth(double height) => _estimatedWidth;

  @override
  double computeMaxIntrinsicWidth(double height) => _estimatedWidth;

  @override
  double computeMinIntrinsicHeight(double width) => _estimatedHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _estimatedHeight;
}
