part of 'main.dart';

class _CollapsibleSection extends StatefulWidget {
  final String title;
  final List<Widget> children;
  final void Function(String title, bool expanded)? onExpandedChanged;
  const _CollapsibleSection({
    required this.title,
    required this.children,
    this.onExpandedChanged,
  });
  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  bool _showChildren = false;
  late final AnimationController _controller;
  late final CurvedAnimation _easeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _easeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setExpanded(bool expanded) {
    if (_isExpanded == expanded) return;
    if (expanded && defaultTargetPlatform == TargetPlatform.android) {
      setState(() {
        _isExpanded = true;
        _showChildren = false;
        _controller.forward();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isExpanded) {
          setState(() {
            _showChildren = true;
          });
        }
      });
    } else {
      setState(() {
        _isExpanded = expanded;
        _showChildren = expanded;
        if (expanded) {
          _controller.forward();
        } else {
          _controller.reverse();
        }
      });
    }
    widget.onExpandedChanged?.call(widget.title, _isExpanded);
  }

  void _toggleExpanded() => _setExpanded(!_isExpanded);
  void _expand() => _setExpanded(true);
  void _collapse() => _setExpanded(false);

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      final hintText = _isExpanded
          ? MaterialLocalizations.of(context).collapsedHint
          : MaterialLocalizations.of(context).expandedHint;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            container: true,
            label: widget.title,
            hint: hintText,
            expanded: _isExpanded,
            onTap: _toggleExpanded,
            onExpand: !_isExpanded ? _expand : null,
            onCollapse: _isExpanded ? _collapse : null,
            child: Focus(
              canRequestFocus: true,
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent &&
                    (event.logicalKey == LogicalKeyboardKey.enter ||
                        event.logicalKey == LogicalKeyboardKey.space)) {
                  _toggleExpanded();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: InkWell(
                onTap: _toggleExpanded,
                canRequestFocus: false,
                excludeFromSemantics: true,
                child: Row(
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    ExcludeSemantics(
                      child: Icon(
                        _isExpanded ? Icons.expand_less : Icons.expand_more,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeIn,
            switchOutCurve: Curves.easeIn,
            child: _showChildren
                ? Column(
                    key: const ValueKey('expanded'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: widget.children,
                  )
                : const SizedBox.shrink(key: ValueKey('collapsed')),
          ),
        ],
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            container: true,
            label: widget.title,
            expanded: _isExpanded,
            onTap: _toggleExpanded,
            onExpand: !_isExpanded ? _expand : null,
            onCollapse: _isExpanded ? _collapse : null,
            child: Focus(
              canRequestFocus: true,
              includeSemantics: false,
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent &&
                    (event.logicalKey == LogicalKeyboardKey.enter ||
                        event.logicalKey == LogicalKeyboardKey.space)) {
                  _toggleExpanded();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: InkWell(
                onTap: _toggleExpanded,
                excludeFromSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ExcludeSemantics(
                          child: Text(
                            widget.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      ExcludeSemantics(
                        child: Icon(
                          _isExpanded ? Icons.expand_less : Icons.expand_more,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeIn,
            switchOutCurve: Curves.easeIn,
            child: _showChildren
                ? Column(
                    key: const ValueKey('expanded'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: widget.children,
                  )
                : const SizedBox.shrink(key: ValueKey('collapsed')),
          ),
        ],
      );
    }

    final hintText = _isExpanded
        ? MaterialLocalizations.of(context).collapsedHint
        : MaterialLocalizations.of(context).expandedHint;

    return Semantics(
      button: true,
      container: true,
      label: widget.title,
      hint: hintText,
      expanded: _isExpanded,
      explicitChildNodes: true,
      child: Focus(
        canRequestFocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.space)) {
            _toggleExpanded();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: TextButton(
          onPressed: _toggleExpanded,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            alignment: Alignment.centerLeft,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.zero,
                child: Row(
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          widget.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Icon(
                      _isExpanded ? Icons.expand_less : Icons.expand_more,
                      semanticLabel: '',
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeIn,
                switchOutCurve: Curves.easeIn,
                child: _showChildren
                    ? Column(
                        key: const ValueKey('expanded'),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.children,
                      )
                    : const SizedBox.shrink(key: ValueKey('collapsed')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodicText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final double overlineThickness;
  final double overlineHeight;

  const _PeriodicText(
    this.text, {
    this.style,
    this.textAlign,
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final text = this.text.replaceAll('.', ',');
    final re = RegExp(r'(\d+)([.,])(\d*)\((\d+)\)');
    final spans = <InlineSpan>[];
    var lastEnd = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, m.start)));
      }
      final intPart = m.group(1)!;
      final sep = m.group(2)!;
      final nonRepeating = m.group(3) ?? '';
      final period = m.group(4)!;
      spans.add(TextSpan(text: '$intPart$sep$nonRepeating'));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: _OverlinePeriod(
            period: period,
            style: style,
            thicknessFactor: overlineThickness,
            heightFactor: overlineHeight,
          ),
        ),
      );
      lastEnd = m.end;
    }
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
    );
  }
}

/// Periodická část s čárou vykreslenou jako rámeček nad textem.
///
/// Na rozdíl od [TextDecoration.overline] umožňuje nastavit jak tloušťku,
/// tak i odstup čáry od číslic. Čára se záměrně kreslí přes celou šířku
/// periody (stejně jako původní `overline`), zarovnání a písmo se dědí.
class _OverlinePeriod extends StatelessWidget {
  final String period;
  final TextStyle? style;
  final double thicknessFactor;
  final double heightFactor;

  const _OverlinePeriod({
    required this.period,
    this.style,
    this.thicknessFactor = 1.0,
    this.heightFactor = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(style);
    final fontSize = baseStyle.fontSize ?? 14.0;
    final color =
        baseStyle.color ??
        DefaultTextStyle.of(context).style.color ??
        Theme.of(context).colorScheme.onSurface;
    final barThickness = (fontSize * 0.075 * thicknessFactor).clamp(1.0, 8.0);
    final gap = (fontSize * 0.14 * heightFactor).clamp(1.0, fontSize * 0.6);
    // Rezerva nad textem uvnitř layoutu: čára byla vykreslena nad horní hranu
    // widgetu (záporný offset ve Stacku) a předci s ořezem (scroll, řádky,
    // ConstrainedBox) ji ořízli – proto nebyla vidět. Padding posune text níž
    // a čára zůstane uvnitř vlastního boxu. Škáluje s písmem (gap/bar se
    // odvozují od fontSize, tedy i od systémového textScaleru a zoomů).
    return Padding(
      padding: EdgeInsets.only(top: gap + barThickness),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Text(period, style: baseStyle),
          Positioned(
            top: -(gap + barThickness),
            left: 0,
            right: 0,
            child: Container(height: barThickness, color: color),
          ),
        ],
      ),
    );
  }
}

/// Spočítá přesnou svislou rezervu nad segmentovou buňkou pro periodickou čáru
/// podle stejného vzorce pro svislou pozici `y`, jaký používají paintery.
double computeSegmentOverlineReserve(
  double segSize,
  double overlineThickness,
  double overlineHeight,
) {
  final thickness = segSize * 0.15;
  final overlineExtra = (overlineThickness - 1.0).clamp(0.0, 3.0);
  final barStroke = thickness * 0.75 * overlineThickness;
  final rawY =
      -thickness * 0.20 * overlineExtra -
      thickness * 1.0 * (overlineHeight - 1.0);
  final minY = -(barStroke / 2 + 1.0);
  final maxY = -(thickness * 2.0 + 6.0);
  final y = rawY.clamp(maxY, minY);
  return (-y) + barStroke / 2 + 1.0;
}

class CustomSegmentDisplay extends StatelessWidget {
  final String value;
  final double size;
  final int characterCount;
  final double characterSpacing;
  final bool isSixteenSegment;
  final Color enabledColor;
  final Color disabledColor;
  final double overlineThickness;
  final double overlineHeight;
  final bool enableThousandGrouping;
  final double thousandGroupGap;

  const CustomSegmentDisplay({
    super.key,
    required this.value,
    this.size = 24,
    this.characterCount = 16,
    this.characterSpacing = 8,
    this.isSixteenSegment = false,
    this.enabledColor = Colors.redAccent,
    this.disabledColor = const Color(0x30FF5252),
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
    this.enableThousandGrouping = false,
    this.thousandGroupGap = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    // Rozklad na znaky a informaci o tečce
    List<_SegmentCharData> chars = [];
    int valIdx = 0;
    while (chars.length < characterCount && valIdx < value.length) {
      String char = value[valIdx];
      bool hasDot = false;
      bool overline = false;
      if (valIdx + 1 < value.length && value[valIdx + 1] == '.') {
        hasDot = true;
        valIdx++;
      }
      if (valIdx + 1 < value.length && value[valIdx + 1] == '\u0305') {
        overline = true;
        valIdx++;
      }
      chars.add(_SegmentCharData(char, hasDot, overline));
      valIdx++;
    }

    // Doplnění mezerami
    while (chars.length < characterCount) {
      chars.add(_SegmentCharData(' ', false, false));
    }

    final gapAfterIndices = enableThousandGrouping && thousandGroupGap > 0
        ? _computeThousandGaps(chars)
        : const <int>{};

    // Rezerva nad periodickými číslicemi: paintery kreslí periodickou čáru
    // nad horní hranu buňky (záporné y) a vykreslování mimo hranice
    // CustomPaint je nespolehlivé (může se tiše oříznout) – proto čára
    // nebyla na výsledkovém displeji vidět. Buňky s periodou dostanou horní
    // padding, takže čára leží uvnitř vlastního boxu. Velikost samotných
    // číslic se nemění, zarovnání drží spodní hrana (end).
    final overlineReserve = computeSegmentOverlineReserve(
      size,
      overlineThickness,
      overlineHeight,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(characterCount, (index) {
        final hasOverline = chars[index].overline;
        final topPad = hasOverline ? overlineReserve : 0.0;
        final hasGroupGap = gapAfterIndices.contains(index);
        final groupGap = hasGroupGap ? thousandGroupGap : 0.0;
        final cellWidth = size * 1.5;
        final separatorDotSize = (size * 0.14).clamp(2.0, 4.0);
        return Padding(
          padding: EdgeInsets.only(
            right: index == characterCount - 1
                ? 0
                : characterSpacing + groupGap,
          ),
          child: SizedBox(
            width: cellWidth + (hasGroupGap ? characterSpacing + groupGap : 0),
            height: size * 1.8 + topPad,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(top: topPad),
                  child: SizedBox(
                    width: cellWidth,
                    height: size * 1.8,
                    child: CustomPaint(
                      painter: isSixteenSegment
                          ? _CustomSixteenSegmentPainter(
                              chars[index].char,
                              chars[index].hasDot,
                              chars[index].overline,
                              enabledColor,
                              disabledColor,
                              overlineThickness,
                              overlineHeight,
                            )
                          : _CustomSevenSegmentPainter(
                              chars[index].char,
                              chars[index].hasDot,
                              chars[index].overline,
                              enabledColor,
                              disabledColor,
                              overlineThickness,
                              overlineHeight,
                            ),
                    ),
                  ),
                ),
                if (hasGroupGap)
                  Positioned(
                    left:
                        cellWidth +
                        characterSpacing / 2 +
                        groupGap / 2 -
                        separatorDotSize / 2,
                    top: topPad + size * 0.06,
                    child: ExcludeSemantics(
                      child: Container(
                        width: separatorDotSize,
                        height: separatorDotSize,
                        decoration: BoxDecoration(
                          color: enabledColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Set<int> _computeThousandGaps(List<_SegmentCharData> chars) {
    final gaps = <int>{};
    int i = 0;
    while (i < chars.length) {
      final startsNumber =
          RegExp(r'\d').hasMatch(chars[i].char) ||
          (chars[i].char == '-' &&
              i + 1 < chars.length &&
              RegExp(r'\d').hasMatch(chars[i + 1].char));
      if (!startsNumber) {
        i++;
        continue;
      }
      if (chars[i].char == '-') i++;
      final digits = <int>[];
      while (i < chars.length && RegExp(r'\d').hasMatch(chars[i].char)) {
        digits.add(i);
        final hasDot = chars[i].hasDot;
        i++;
        // Desetinná tečka je připojena k poslední číslici celé části (hasDot),
        // proto zde sběr celé části ukončíme a desetinné číslice přeskočíme níže.
        if (hasDot) {
          break;
        }
      }
      if (digits.length > 3) {
        for (int p = 0; p < digits.length - 1; p++) {
          if ((digits.length - p - 1) % 3 == 0) gaps.add(digits[p]);
        }
      }
      // A decimal point is attached to the preceding segment character.
      if (i > 0 && chars[i - 1].hasDot) {
        while (i < chars.length && RegExp(r'\d').hasMatch(chars[i].char)) i++;
      }
      if (i < chars.length && (chars[i].char == 'E' || chars[i].char == 'e')) {
        i++;
        if (i < chars.length && (chars[i].char == '+' || chars[i].char == '-'))
          i++;
        while (i < chars.length && RegExp(r'\d').hasMatch(chars[i].char)) i++;
      }
    }
    return gaps;
  }
}

class _SegmentCharData {
  final String char;
  final bool hasDot;
  final bool overline;
  _SegmentCharData(this.char, this.hasDot, this.overline);
}

class _CustomSevenSegmentPainter extends CustomPainter {
  final String char;
  final bool showDot;
  final bool overline;
  final Color enabledColor;
  final Color disabledColor;
  final double overlineThickness;
  final double overlineHeight;

  _CustomSevenSegmentPainter(
    this.char,
    this.showDot,
    this.overline,
    this.enabledColor,
    this.disabledColor, [
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
  ]);

  static const Map<String, List<bool>> _map = {
    '0': [true, true, true, true, true, true, false],
    '1': [false, true, true, false, false, false, false],
    '2': [true, true, false, true, true, false, true],
    '3': [true, true, true, true, false, false, true],
    '4': [false, true, true, false, false, true, true],
    '5': [true, false, true, true, false, true, true],
    '6': [true, false, true, true, true, true, true],
    '7': [true, true, true, false, false, false, false],
    '8': [true, true, true, true, true, true, true],
    '9': [true, true, true, true, false, true, true],
    '-': [false, false, false, false, false, false, true],
    '(': [false, false, false, false, true, true, false],
    ')': [false, true, true, false, false, false, false],
    'E': [true, false, false, true, true, true, true],
    'R': [false, false, false, false, true, false, true],
    'H': [false, true, true, false, true, true, true],
    'A': [true, true, true, false, true, true, true],
    'C': [true, false, false, true, true, true, false],
    'B': [false, false, true, true, true, true, true],
    'Y': [false, true, true, true, false, true, true],
    '°': [true, true, false, false, false, true, true],
    "'": [false, false, false, false, false, true, false],
    'ⁿ': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ], // Symbolicky prázdné nebo specifické
    '∛': [
      true,
      false,
      false,
      true,
      true,
      true,
      true,
    ], // Symbolicky jako root s horním segmentem
    '√': [false, false, false, true, true, true, false],
    '.': [false, false, false, false, false, false, false],
    '_': [false, false, false, true, false, false, false],
    ';': [
      false,
      false,
      true,
      true,
      false,
      false,
      false,
    ], // Jako spodní tečka a čárka
    ':': [false, false, true, true, false, false, false],
    ' ': [false, false, false, false, false, false, false],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final segments = _map[char.toUpperCase()] ?? List.filled(7, false);
    final w = size.width / 1.5; // Číslice zabírá 2/3 šířky
    final h = size.height;
    final thickness = w * 0.15;

    void draw(int index, Offset p1, Offset p2) {
      final paint = Paint()
        ..color = segments[index] ? enabledColor : disabledColor
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, paint);
    }

    draw(0, Offset(thickness, 0), Offset(w - thickness, 0)); // a
    draw(1, Offset(w, thickness), Offset(w, h / 2 - thickness / 2)); // b
    draw(2, Offset(w, h / 2 + thickness / 2), Offset(w, h - thickness)); // c
    draw(3, Offset(thickness, h), Offset(w - thickness, h)); // d
    draw(4, Offset(0, h / 2 + thickness / 2), Offset(0, h - thickness)); // e
    draw(5, Offset(0, thickness), Offset(0, h / 2 - thickness / 2)); // f
    draw(6, Offset(thickness, h / 2), Offset(w - thickness, h / 2)); // g

    // Čárka nad periodou (overline) – zvednuta nad segment a a ztenčena, aby 4 nevypadala jako 9
    if (overline) {
      final overlineExtra = (overlineThickness - 1.0).clamp(0.0, 3.0);
      final barStroke = thickness * 0.75 * overlineThickness;
      // Výška čáry: při 1.0 stejné chování jako dříve, vyšší hodnota čáru
      // zvedne, nižší přiblíží. Clamp garantuje min. 1px mezeru nad
      // segmentem (žádné překrytí číslic) a max. rozumný odstup.
      final rawY =
          -thickness * 0.20 * overlineExtra -
          thickness * 1.0 * (overlineHeight - 1.0);
      final minY = -(barStroke / 2 + 1.0);
      final maxY = -(thickness * 2.0 + 6.0);
      final y = rawY.clamp(maxY, minY);
      final barPaint = Paint()
        ..color = enabledColor
        ..strokeWidth = barStroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), barPaint);
    }

    // Decimální tečka (DP) - celá uvnitř plátna
    final dotRadius = thickness * 1.1;
    final dotPaint = Paint()..color = showDot ? enabledColor : disabledColor;
    canvas.drawCircle(
      Offset(w + thickness * 1.5, h - dotRadius - thickness * 0.1),
      dotRadius,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _CustomSixteenSegmentPainter extends CustomPainter {
  final String char;
  final bool showDot;
  final bool overline;
  final Color enabledColor;
  final Color disabledColor;
  final double overlineThickness;
  final double overlineHeight;

  _CustomSixteenSegmentPainter(
    this.char,
    this.showDot,
    this.overline,
    this.enabledColor,
    this.disabledColor, [
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
  ]);

  // A1, A2, B, C, D2, D1, E, F, G2, G1, H, I, J, K, L, M
  static const Map<String, List<bool>> _map = {
    '0': [
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
    ],
    '1': [
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '2': [
      true,
      true,
      true,
      false,
      true,
      true,
      true,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '3': [
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '4': [
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '5': [
      true,
      true,
      false,
      true,
      true,
      true,
      false,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '6': [
      true,
      true,
      false,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '7': [
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '8': [
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '9': [
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'A': [
      true,
      true,
      true,
      true,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'B': [
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      true,
      false,
      false,
      true,
      false,
      false,
      true,
      false,
    ],
    'C': [
      true,
      true,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'D': [
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      false,
      true,
      false,
    ],
    'E': [
      true,
      true,
      false,
      false,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'F': [
      true,
      true,
      false,
      false,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'H': [
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'I': [
      true,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      false,
      true,
      false,
    ],
    'J': [
      false,
      false,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'K': [
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
    ],
    'L': [
      false,
      false,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'M': [
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      false,
      true,
      false,
      false,
      false,
    ],
    'N': [
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      false,
      false,
      false,
      false,
      true,
    ],
    'O': [
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'P': [
      true,
      true,
      true,
      false,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '(': [
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    ')': [
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'Q': [
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
    ],
    'R': [
      true,
      true,
      true,
      false,
      false,
      false,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
    ],
    'S': [
      true,
      true,
      false,
      true,
      true,
      true,
      false,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'T': [
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      false,
      true,
      false,
    ],
    'U': [
      false,
      false,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'V': [
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
    ],
    'W': [
      false,
      false,
      true,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      true,
    ],
    'X': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      true,
      true,
      false,
      true,
    ],
    'Y': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      true,
      false,
      true,
      false,
    ],
    'Z': [
      true,
      true,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
    ],
    '-': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '°': [
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    'ⁿ': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
    ],
    '∛': [
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    '√': [
      false,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      true,
    ],
    "'": [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      false,
      false,
    ],
    '"': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
      true,
      false,
      false,
      false,
    ],
    '_': [
      false,
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
    ';': [
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
    ], // Symbolicky jako spodní čárka a tečka
    ':': [
      false,
      false,
      false,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      true,
      false,
    ],
    ' ': [
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final segments = _map[char.toUpperCase()] ?? List.filled(16, false);
    final w = size.width / 1.5; // Číslice zabírá 2/3 šířky
    final h = size.height;
    final thickness = w * 0.12;

    void draw(int index, Offset p1, Offset p2) {
      final paint = Paint()
        ..color = segments[index] ? enabledColor : disabledColor
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, paint);
    }

    // A1, A2, B, C, D2, D1, E, F, G2, G1, H, I, J, K, L, M
    draw(0, Offset(thickness, 0), Offset(w / 2 - thickness / 4, 0)); // A1
    draw(1, Offset(w / 2 + thickness / 4, 0), Offset(w - thickness, 0)); // A2
    draw(2, Offset(w, thickness), Offset(w, h / 2 - thickness / 2)); // B
    draw(3, Offset(w, h / 2 + thickness / 2), Offset(w, h - thickness)); // C
    draw(4, Offset(w / 2 + thickness / 4, h), Offset(w - thickness, h)); // D2
    draw(5, Offset(thickness, h), Offset(w / 2 - thickness / 4, h)); // D1
    draw(6, Offset(0, h / 2 + thickness / 2), Offset(0, h - thickness)); // E
    draw(7, Offset(0, thickness), Offset(0, h / 2 - thickness / 2)); // F
    draw(
      8,
      Offset(w / 2 + thickness / 4, h / 2),
      Offset(w - thickness, h / 2),
    ); // G2
    draw(
      9,
      Offset(thickness, h / 2),
      Offset(w / 2 - thickness / 4, h / 2),
    ); // G1
    draw(
      10,
      Offset(thickness, thickness),
      Offset(w / 2 - thickness / 2, h / 2 - thickness / 2),
    ); // H
    draw(
      11,
      Offset(w / 2, thickness),
      Offset(w / 2, h / 2 - thickness / 2),
    ); // I
    draw(
      12,
      Offset(w - thickness, thickness),
      Offset(w / 2 + thickness / 2, h / 2 - thickness / 2),
    ); // J
    draw(
      13,
      Offset(thickness, h - thickness),
      Offset(w / 2 - thickness / 2, h / 2 + thickness / 2),
    ); // K
    draw(
      14,
      Offset(w / 2, h - thickness),
      Offset(w / 2, h / 2 + thickness / 2),
    ); // L
    draw(
      15,
      Offset(w - thickness, h - thickness),
      Offset(w / 2 + thickness / 2, h / 2 + thickness / 2),
    ); // M

    // Čárka nad periodou (overline) – zvednuta a ztenčena
    if (overline) {
      final overlineExtra = (overlineThickness - 1.0).clamp(0.0, 3.0);
      final barStroke = thickness * 0.75 * overlineThickness;
      final rawY =
          -thickness * 0.20 * overlineExtra -
          thickness * 1.0 * (overlineHeight - 1.0);
      final minY = -(barStroke / 2 + 1.0);
      final maxY = -(thickness * 2.0 + 6.0);
      final y = rawY.clamp(maxY, minY);
      final barPaint = Paint()
        ..color = enabledColor
        ..strokeWidth = barStroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), barPaint);
    }

    // Decimální tečka (DP) - celá uvnitř plátna
    final dotRadius = thickness * 1.1;
    final dotPaint = Paint()..color = showDot ? enabledColor : disabledColor;
    canvas.drawCircle(
      Offset(w + thickness * 1.5, h - dotRadius - thickness * 0.1),
      dotRadius,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class CustomDotMatrixDisplay extends StatelessWidget {
  final String text;
  final double ledSize;
  final double ledSpacing;
  final Color enabledColor;
  final Color disabledColor;
  final double overlineThickness;
  final double overlineHeight;
  final double thousandGroupGap;
  final bool enableThousandGrouping;

  const CustomDotMatrixDisplay({
    super.key,
    required this.text,
    this.ledSize = 3.0,
    this.ledSpacing = 1.0,
    this.enabledColor = Colors.redAccent,
    this.disabledColor = const Color(0x30FF5252),
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
    this.thousandGroupGap = 0,
    this.enableThousandGrouping = true,
  });

  // Exponent parsing helpers
  bool _isDigitExp(String c) =>
      c.length == 1 && c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;

  int? _findExponentEnd(List<({String char, bool overline})> items, int start) {
    final n = items.length;
    if (start >= n) return null;
    // Skip leading '_' for check but return inclusive range that includes them
    int s = start;
    while (s < n && items[s].char == '_') s++;
    if (s >= n) return null;
    final c = items[s].char;
    if (c == '(') {
      // Najdi odpovídající ')', jednoduché bez vnoření (exponent typicky "(-2)" nebo "(1+2)")
      int depth = 0;
      for (int k = s; k < n; k++) {
        if (items[k].char == '_') continue;
        if (items[k].char == '(') depth++;
        if (items[k].char == ')') {
          depth--;
          if (depth == 0) return k;
        }
      }
      return null;
    } else if (c == '-') {
      int k = s + 1;
      while (k < n && items[k].char == '_') k++;
      if (k >= n) return null;
      if (items[k].char == '(') {
        int depth = 0;
        for (int t = k; t < n; t++) {
          if (items[t].char == '_') continue;
          if (items[t].char == '(') depth++;
          if (items[t].char == ')') {
            depth--;
            if (depth == 0) return t;
          }
        }
        return null;
      } else if (_isDigitExp(items[k].char)) {
        int end = k;
        int j = k + 1;
        while (j < n) {
          final cj = items[j].char;
          if (cj == '_') {
            j++;
            continue;
          }
          if (_isDigitExp(cj) || cj == '.' || cj == ',') {
            end = j;
            j++;
          } else
            break;
        }
        // zahrnout případnou periodu "(digits)" za číslem např. "3.(3)" v exponentu – vzácné, ale povolíme
        if (j < n && items[j].char == '(') {
          int p = j + 1;
          while (p < n && items[p].char == '_') p++;
          int digitsStart = p;
          while (p < n && _isDigitExp(items[p].char)) p++;
          while (p < n && items[p].char == '_') p++;
          if (p < n && items[p].char == ')' && p > digitsStart) {
            end = p;
          }
        }
        return end;
      }
      return null;
    } else if (_isDigitExp(c)) {
      int end = s;
      int j = s + 1;
      while (j < n) {
        final cj = items[j].char;
        if (cj == '_') {
          j++;
          continue;
        }
        if (_isDigitExp(cj) || cj == '.' || cj == ',') {
          end = j;
          j++;
        } else
          break;
      }
      if (j < n && items[j].char == '(') {
        int p = j + 1;
        while (p < n && items[p].char == '_') p++;
        int digitsStart = p;
        while (p < n && _isDigitExp(items[p].char)) p++;
        while (p < n && items[p].char == '_') p++;
        if (p < n && items[p].char == ')' && p > digitsStart) {
          end = p;
        }
      }
      return end;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final items = <({String char, bool overline})>[];
    for (final unit in text.split('')) {
      if (unit == '\u0305') {
        if (items.isNotEmpty) {
          items[items.length - 1] = (char: items.last.char, overline: true);
        }
      } else {
        items.add((char: unit, overline: false));
      }
    }

    final Set<int> gapAfterIndices =
        (enableThousandGrouping && thousandGroupGap > 0)
        ? _computeThousandGaps(items)
        : const <int>{};

    // Detekce exponentů: najdi '^' a k nim platný exponent rozsah
    final Set<int> exponentIndices = {};
    final Set<int> caretSkip =
        {}; // indexy '^' které se nevykreslí (nahrazeny superscriptem)
    final n = items.length;
    for (int i = 0; i < n; i++) {
      if (items[i].char != '^') continue;
      // Najdi start za '^' přes '_'
      int start = i + 1;
      while (start < n && items[start].char == '_') start++;
      if (start >= n) continue;
      final end = _findExponentEnd(items, start);
      if (end != null) {
        // Limit délky exponentu (6 znaků bez '_' ) – jinak fallback lineární
        int digitCount = 0;
        for (int k = start; k <= end; k++) {
          if (items[k].char != '_') digitCount++;
        }
        if (digitCount > 8) continue;
        // Označ exponent a caret
        caretSkip.add(i);
        for (int k = start; k <= end; k++) {
          exponentIndices.add(k);
        }
        // Pokračuj za koncem – nehledat překrývající exponenty uvnitř
        i = end;
      }
    }

    // Sestav children s ohledem na exponent styling
    final double expLedSize = ledSize * 0.58;
    final double expLedSpacing = ledSpacing * 0.6;
    // Odsazení exponentu nad baseline: cca 30% výšky buňky
    final double expOffsetY = -(ledSize * 8 + ledSpacing * 7) * 0.32;

    // Najdi poslední vykreslený index (ne skip)
    int lastVisible = -1;
    for (int i = n - 1; i >= 0; i--) {
      if (!caretSkip.contains(i)) {
        lastVisible = i;
        break;
      }
    }

    final children = <Widget>[];
    for (int idx = 0; idx < n; idx++) {
      if (caretSkip.contains(idx)) continue; // '^' nahrazen
      final item = items[idx];
      final isExp = exponentIndices.contains(idx);
      final isLast = idx == lastVisible;
      final extra = (!isExp && gapAfterIndices.contains(idx))
          ? thousandGroupGap
          : 0.0;
      final rightMargin = isLast
          ? 0.0
          : (isExp ? expLedSpacing * 2 : ledSpacing * 2) + extra;

      Widget cell;
      if (isExp) {
        // Zmenšená buňka posunutá vzhůru
        cell = Transform.translate(
          offset: Offset(0, expOffsetY),
          child: CustomPaint(
            size: Size(
              expLedSize * 5 + expLedSpacing * 4,
              expLedSize * 8 + expLedSpacing * 7,
            ),
            painter: _CustomDotMatrixPainter(
              item.char,
              item.overline,
              expLedSize,
              expLedSpacing,
              enabledColor,
              disabledColor,
              overlineThickness,
              overlineHeight,
            ),
          ),
        );
      } else {
        cell = CustomPaint(
          size: Size(
            ledSize * 5 + ledSpacing * 4,
            ledSize * 8 + ledSpacing * 7,
          ),
          painter: _CustomDotMatrixPainter(
            item.char,
            item.overline,
            ledSize,
            ledSpacing,
            enabledColor,
            disabledColor,
            overlineThickness,
            overlineHeight,
          ),
        );
      }

      children.add(
        Container(
          margin: EdgeInsets.only(right: rightMargin),
          child: cell,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: children,
    );
  }

  // Delegates to pure helper in thousand_grouping.dart to keep
  // presentation logic testable. Keeping a local wrapper avoids
  // importing that file as part of main.dart via `part` issues.
  Set<int> _computeThousandGaps(List<({String char, bool overline})> items) {
    // Inline copy of computeThousandGapIndicesForItems logic to avoid
    // extra import cycle (widgets.dart is part of main.dart).
    final gaps = <int>{};
    final n = items.length;

    bool isDigit(String c) {
      if (c.length != 1) return false;
      final code = c.codeUnitAt(0);
      return code >= 0x30 && code <= 0x39;
    }

    bool isDec(String c) => c == '.' || c == ',';

    int i = 0;
    while (i < n) {
      final ch = items[i].char;
      if (ch == '_') {
        i++;
        continue;
      }
      bool isStart = isDigit(ch);
      if (ch == '-') {
        int k = i + 1;
        while (k < n && items[k].char == '_') k++;
        if (k < n && isDigit(items[k].char)) {
          isStart = true;
        } else {
          isStart = false;
        }
      }
      if (!isStart) {
        i++;
        continue;
      }
      final intDigitIndices = <int>[];
      int j = i;
      if (items[j].char == '-') {
        j++;
        while (j < n && items[j].char == '_') j++;
      }
      while (j < n) {
        final cj = items[j].char;
        if (cj == '_') {
          j++;
          continue;
        }
        if (isDigit(cj)) {
          intDigitIndices.add(j);
          j++;
        } else if (isDec(cj)) {
          break;
        } else {
          break;
        }
      }
      final L = intDigitIndices.length;
      if (L > 3) {
        for (int p = 0; p < L - 1; p++) {
          if ((L - p - 1) % 3 == 0) {
            gaps.add(intDigitIndices[p]);
          }
        }
      }
      if (j < n && isDec(items[j].char)) {
        j++;
        while (j < n) {
          final cj = items[j].char;
          if (cj == '_') {
            j++;
            continue;
          }
          if (isDigit(cj)) {
            j++;
          } else {
            break;
          }
        }
      }
      if (j < n && (items[j].char == 'E' || items[j].char == 'e')) {
        int k = j + 1;
        while (k < n && items[k].char == '_') k++;
        if (k < n && (items[k].char == '+' || items[k].char == '-')) k++;
        while (k < n) {
          if (items[k].char == '_') {
            k++;
            continue;
          }
          if (isDigit(items[k].char)) {
            k++;
          } else {
            break;
          }
        }
        j = k;
      }
      if (j < n && items[j].char == '(') {
        int k = j + 1;
        while (k < n) {
          final cj = items[k].char;
          if (cj == '_') {
            k++;
            continue;
          }
          if (isDigit(cj)) {
            k++;
          } else {
            break;
          }
        }
        if (k < n && items[k].char == ')') k++;
        j = k;
      }
      if (j <= i) {
        i++;
      } else {
        i = j;
      }
    }
    return gaps;
  }
}

class _CustomDotMatrixPainter extends CustomPainter {
  final String char;
  final bool overline;
  final double ledSize;
  final double ledSpacing;
  final Color enabledColor;
  final Color disabledColor;
  final double overlineThickness;
  final double overlineHeight;

  _CustomDotMatrixPainter(
    this.char,
    this.overline,
    this.ledSize,
    this.ledSpacing,
    this.enabledColor,
    this.disabledColor, [
    this.overlineThickness = 1.0,
    this.overlineHeight = 1.0,
  ]);

  static const Map<String, List<int>> _font = {
    '0': [0x1F, 0x11, 0x11, 0x11, 0x1F],
    '1': [0x00, 0x12, 0x1F, 0x10, 0x00],
    '2': [0x19, 0x15, 0x15, 0x15, 0x13],
    '3': [0x11, 0x15, 0x15, 0x15, 0x1F],
    '4': [0x07, 0x04, 0x04, 0x04, 0x1F],
    '5': [0x17, 0x15, 0x15, 0x15, 0x19],
    '6': [0x1F, 0x15, 0x15, 0x15, 0x19],
    '7': [0x01, 0x01, 0x01, 0x01, 0x1F],
    '8': [0x1F, 0x15, 0x15, 0x15, 0x1F],
    '9': [0x17, 0x15, 0x15, 0x15, 0x1F],
    'A': [0x1E, 0x05, 0x05, 0x05, 0x1E],
    'B': [0x1F, 0x15, 0x15, 0x15, 0x0A],
    'C': [0x0E, 0x11, 0x11, 0x11, 0x11],
    'D': [0x1F, 0x11, 0x11, 0x11, 0x0E],
    'E': [0x1F, 0x15, 0x15, 0x15, 0x11],
    'F': [0x1F, 0x05, 0x05, 0x05, 0x01],
    'G': [0x0E, 0x11, 0x15, 0x15, 0x1D],
    'H': [0x1F, 0x04, 0x04, 0x04, 0x1F],
    'I': [0x11, 0x11, 0x1F, 0x11, 0x11],
    'J': [0x10, 0x10, 0x10, 0x11, 0x0F],
    'K': [0x1F, 0x04, 0x0A, 0x11, 0x00],
    'L': [0x1F, 0x10, 0x10, 0x10, 0x10],
    'M': [0x1F, 0x02, 0x04, 0x02, 0x1F],
    'N': [0x1F, 0x02, 0x04, 0x08, 0x1F],
    'O': [0x0E, 0x11, 0x11, 0x11, 0x0E],
    'P': [0x1F, 0x05, 0x05, 0x05, 0x02],
    'Q': [0x0E, 0x11, 0x19, 0x11, 0x2E],
    'R': [0x1F, 0x05, 0x05, 0x0D, 0x12],
    'S': [0x12, 0x15, 0x15, 0x15, 0x09],
    'T': [0x01, 0x01, 0x1F, 0x01, 0x01],
    'U': [0x0F, 0x10, 0x10, 0x10, 0x0F],
    'V': [0x07, 0x08, 0x10, 0x08, 0x07],
    'W': [0x1F, 0x08, 0x04, 0x08, 0x1F],
    'X': [0x11, 0x0A, 0x04, 0x0A, 0x11],
    'Y': [0x03, 0x04, 0x18, 0x04, 0x03],
    'Z': [0x11, 0x19, 0x15, 0x13, 0x11],
    '-': [0x04, 0x04, 0x04, 0x04, 0x04],
    '°': [0x00, 0x03, 0x03, 0x00, 0x00],
    "'": [0x00, 0x01, 0x02, 0x00, 0x00],
    '"': [0x01, 0x02, 0x00, 0x01, 0x02],
    '_': [0x10, 0x10, 0x10, 0x10, 0x10],
    ' ': [0x00, 0x00, 0x00, 0x00, 0x00],
    '.': [0x00, 0x00, 0x10, 0x00, 0x00],
    ':': [0x00, 0x00, 0x0A, 0x00, 0x00],
    ';': [0x00, 0x00, 0x14, 0x00, 0x00],
    '\u03C0': [0x12, 0x1F, 0x12, 0x1F, 0x12],
    '\u03A0': [0x12, 0x1F, 0x12, 0x1F, 0x12],
    '(': [0x00, 0x0E, 0x11, 0x00, 0x00],
    ')': [0x00, 0x00, 0x11, 0x0E, 0x00],
    '+': [0x04, 0x04, 0x1F, 0x04, 0x04],
    '*': [0x00, 0x0A, 0x04, 0x0A, 0x00],
    '/': [0x10, 0x08, 0x04, 0x02, 0x01],
    '%': [0x19, 0x05, 0x02, 0x14, 0x13],
    '^': [0x02, 0x01, 0x02, 0x00, 0x00],
    '\u00B2': [0x01, 0x05, 0x05, 0x05, 0x03],
    '\u00B3': [0x01, 0x05, 0x05, 0x05, 0x07],
    '√': [0x02, 0x04, 0x08, 0x10, 0x1E],
    '∛': [0x22, 0x24, 0x28, 0x30, 0x2E],
    'ⁿ': [0x00, 0x03, 0x01, 0x03, 0x00],
    ',': [0x00, 0x00, 0x18, 0x00, 0x00],
    '!': [0x00, 0x16, 0x16, 0x00, 0x00],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final data =
        _font[char] ??
        _font[char.toUpperCase()] ??
        [0x1F, 0x1F, 0x1F, 0x1F, 0x1F];
    final paint = Paint()..style = PaintingStyle.fill;

    for (int col = 0; col < 5; col++) {
      for (int row = 0; row < 7; row++) {
        bool enabled = (data[col] >> row) & 1 == 1;
        paint.color = enabled ? enabledColor : disabledColor;
        canvas.drawCircle(
          Offset(
            col * (ledSize + ledSpacing) + ledSize / 2,
            (row + 1) * (ledSize + ledSpacing) + ledSize / 2,
          ),
          ledSize / 2,
          paint,
        );
      }
    }

    // Čárka nad periodou (overline) – tloušťka škáluje výšku plné čáry nad 1.5×, jinak tečky.
    // Výška (overlineHeight 0.5–2.0, výchozí 1.0) posouvá čáru svisle v
    // rezervovaném horním řádku; clamp drží čáru uvnitř plátna a nad číslicemi.
    if (overline) {
      paint.color = enabledColor;
      final heightShift = (overlineHeight.clamp(0.5, 2.0) - 1.0) * ledSize;
      if (overlineThickness > 1.5) {
        final barH = ledSize * 0.9 * overlineThickness.clamp(0.8, 4.0);
        // Při extrémní tloušťce je čára vyšší než plátno (pre-existující
        // chování) – dolní mez proto nikdy nesmí přesáhnout horní mez clampu.
        final lower = math.min(barH / 2, ledSize * 1.2);
        final cy = (ledSize / 2 - heightShift).clamp(lower, ledSize * 1.2);
        final r = ledSize / 2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, cy - barH / 2, ledSize * 5 + ledSpacing * 4, barH),
            Radius.circular(r),
          ),
          paint,
        );
      } else {
        final radius = ledSize / 2 * overlineThickness.clamp(0.8, 1.5);
        final lower = math.min(radius, ledSize * 0.8);
        final cy = (ledSize / 2 - heightShift).clamp(lower, ledSize * 0.8);
        for (int col = 0; col < 5; col++) {
          canvas.drawCircle(
            Offset(col * (ledSize + ledSpacing) + ledSize / 2, cy),
            radius,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
