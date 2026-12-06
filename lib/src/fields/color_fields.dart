import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// An immutable RGB/RGBA color answer independent of Nocterm's UI color type.
final class RgbColor {
  const RgbColor(this.red, this.green, this.blue, {this.alpha})
    : assert(red >= 0 && red <= 255),
      assert(green >= 0 && green <= 255),
      assert(blue >= 0 && blue <= 255),
      assert(alpha == null || (alpha >= 0 && alpha <= 255));

  /// Red channel, 0 through 255.
  final int red;

  /// Green channel, 0 through 255.
  final int green;

  /// Blue channel, 0 through 255.
  final int blue;

  /// Optional alpha channel, 0 through 255. Null means alpha was not supplied.
  final int? alpha;

  /// Canonical lowercase hex serialization.
  ///
  /// Opaque colors without supplied alpha serialize as `#rrggbb`; colors with
  /// supplied alpha serialize as `#rrggbbaa`, preserving the alpha channel.
  String toHex() {
    String channel(int value) => value.toRadixString(16).padLeft(2, '0');
    final rgb = '${channel(red)}${channel(green)}${channel(blue)}';
    final alphaValue = alpha;
    return alphaValue == null ? '#$rgb' : '#$rgb${channel(alphaValue)}';
  }

  /// Parses a bounded CSS-inspired color notation, returning null when invalid.
  ///
  /// Accepted forms are `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`,
  /// `rgb(r,g,b)`, `rgba(r,g,b,a)`, `hsl(h,s%,l%)`, `hsla(h,s%,l%,a)`, and
  /// CSS named colors. Parsing normalizes letter case and whitespace.
  static RgbColor? tryParse(String input) {
    final value = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (value.isEmpty) return null;
    if (value.startsWith('#')) return _parseHex(value);
    final namedHex = _cssNamedColors[value];
    if (namedHex != null) return _parseHex(namedHex);
    return _parseFunction(value);
  }

  /// Parses a color or throws [FormatException] when invalid.
  static RgbColor parse(String input) {
    final color = tryParse(input);
    if (color == null) {
      throw FormatException('Invalid color', input);
    }
    return color;
  }

  static RgbColor? _parseFunction(String value) {
    final match = RegExp(r'^(rgba?|hsla?)\(([^)]+)\)$').firstMatch(value);
    if (match == null) return null;
    final kind = match.group(1)!;
    final parts = match.group(2)!.split(',');
    final expectedLength = kind.endsWith('a') ? 4 : 3;
    if (parts.length != expectedLength) return null;
    final alpha = parts.length == 4 ? _parseAlpha(parts[3]) : null;
    if (parts.length == 4 && alpha == null) return null;

    if (kind.startsWith('rgb')) {
      final channels = <int>[];
      for (final part in parts.take(3)) {
        final channel = int.tryParse(part);
        if (channel == null || channel < 0 || channel > 255) return null;
        channels.add(channel);
      }
      return RgbColor(
        channels[0],
        channels[1],
        channels[2],
        alpha: parts.length == 4 ? alpha : null,
      );
    }

    if (!parts[1].endsWith('%') || !parts[2].endsWith('%')) return null;
    final hue = double.tryParse(parts[0]);
    final saturation = double.tryParse(
      parts[1].substring(0, parts[1].length - 1),
    );
    final lightness = double.tryParse(
      parts[2].substring(0, parts[2].length - 1),
    );
    if (hue == null ||
        saturation == null ||
        lightness == null ||
        saturation < 0 ||
        saturation > 100 ||
        lightness < 0 ||
        lightness > 100) {
      return null;
    }

    final h = (hue % 360) / 360;
    final s = saturation / 100;
    final l = lightness / 100;
    double hueToRgb(double p, double q, double t) {
      var turn = t;
      if (turn < 0) turn += 1;
      if (turn > 1) turn -= 1;
      if (turn < 1 / 6) return p + (q - p) * 6 * turn;
      if (turn < 1 / 2) return q;
      if (turn < 2 / 3) return p + (q - p) * (2 / 3 - turn) * 6;
      return p;
    }

    if (s == 0) {
      final gray = (l * 255).round();
      return RgbColor(
        gray,
        gray,
        gray,
        alpha: parts.length == 4 ? alpha : null,
      );
    }
    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    return RgbColor(
      (hueToRgb(p, q, h + 1 / 3) * 255).round(),
      (hueToRgb(p, q, h) * 255).round(),
      (hueToRgb(p, q, h - 1 / 3) * 255).round(),
      alpha: parts.length == 4 ? alpha : null,
    );
  }

  static int? _parseAlpha(String value) {
    if (value.endsWith('%')) {
      final percent = double.tryParse(value.substring(0, value.length - 1));
      if (percent == null || percent < 0 || percent > 100) return null;
      return (percent / 100 * 255).round();
    }
    final alpha = double.tryParse(value);
    if (alpha == null || alpha < 0 || alpha > 1) return null;
    return (alpha * 255).round();
  }

  static RgbColor? _parseHex(String value) {
    if (!RegExp(r'^#[0-9a-f]+$').hasMatch(value)) return null;
    var hex = value.substring(1);
    if (hex.length != 3 &&
        hex.length != 4 &&
        hex.length != 6 &&
        hex.length != 8) {
      return null;
    }
    if (hex.length == 3 || hex.length == 4) {
      hex = hex.split('').map((character) => character * 2).join();
    }
    final hasAlpha = hex.length == 8;
    final rgbHex = hasAlpha ? hex.substring(0, 6) : hex;
    final rgb = int.parse(rgbHex, radix: 16);
    return RgbColor(
      (rgb >> 16) & 0xff,
      (rgb >> 8) & 0xff,
      rgb & 0xff,
      alpha: hasAlpha ? int.parse(hex.substring(6), radix: 16) : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RgbColor &&
          other.red == red &&
          other.green == green &&
          other.blue == blue &&
          other.alpha == alpha;

  @override
  int get hashCode => Object.hash(red, green, blue, alpha);

  @override
  String toString() => toHex();
}

/// The complete CSS named-color table, keyed by lowercase keyword.
const Map<String, String> _cssNamedColors = {
  'aliceblue': '#f0f8ff',
  'antiquewhite': '#faebd7',
  'aqua': '#00ffff',
  'aquamarine': '#7fffd4',
  'azure': '#f0ffff',
  'beige': '#f5f5dc',
  'bisque': '#ffe4c4',
  'black': '#000000',
  'blanchedalmond': '#ffebcd',
  'blue': '#0000ff',
  'blueviolet': '#8a2be2',
  'brown': '#a52a2a',
  'burlywood': '#deb887',
  'cadetblue': '#5f9ea0',
  'chartreuse': '#7fff00',
  'chocolate': '#d2691e',
  'coral': '#ff7f50',
  'cornflowerblue': '#6495ed',
  'cornsilk': '#fff8dc',
  'crimson': '#dc143c',
  'cyan': '#00ffff',
  'darkblue': '#00008b',
  'darkcyan': '#008b8b',
  'darkgoldenrod': '#b8860b',
  'darkgray': '#a9a9a9',
  'darkgreen': '#006400',
  'darkgrey': '#a9a9a9',
  'darkkhaki': '#bdb76b',
  'darkmagenta': '#8b008b',
  'darkolivegreen': '#556b2f',
  'darkorange': '#ff8c00',
  'darkorchid': '#9932cc',
  'darkred': '#8b0000',
  'darksalmon': '#e9967a',
  'darkseagreen': '#8fbc8f',
  'darkslateblue': '#483d8b',
  'darkslategray': '#2f4f4f',
  'darkslategrey': '#2f4f4f',
  'darkturquoise': '#00ced1',
  'darkviolet': '#9400d3',
  'deeppink': '#ff1493',
  'deepskyblue': '#00bfff',
  'dimgray': '#696969',
  'dimgrey': '#696969',
  'dodgerblue': '#1e90ff',
  'firebrick': '#b22222',
  'floralwhite': '#fffaf0',
  'forestgreen': '#228b22',
  'fuchsia': '#ff00ff',
  'gainsboro': '#dcdcdc',
  'ghostwhite': '#f8f8ff',
  'gold': '#ffd700',
  'goldenrod': '#daa520',
  'gray': '#808080',
  'green': '#008000',
  'greenyellow': '#adff2f',
  'grey': '#808080',
  'honeydew': '#f0fff0',
  'hotpink': '#ff69b4',
  'indianred': '#cd5c5c',
  'indigo': '#4b0082',
  'ivory': '#fffff0',
  'khaki': '#f0e68c',
  'lavender': '#e6e6fa',
  'lavenderblush': '#fff0f5',
  'lawngreen': '#7cfc00',
  'lemonchiffon': '#fffacd',
  'lightblue': '#add8e6',
  'lightcoral': '#f08080',
  'lightcyan': '#e0ffff',
  'lightgoldenrodyellow': '#fafad2',
  'lightgray': '#d3d3d3',
  'lightgreen': '#90ee90',
  'lightgrey': '#d3d3d3',
  'lightpink': '#ffb6c1',
  'lightsalmon': '#ffa07a',
  'lightseagreen': '#20b2aa',
  'lightskyblue': '#87cefa',
  'lightslategray': '#778899',
  'lightslategrey': '#778899',
  'lightsteelblue': '#b0c4de',
  'lightyellow': '#ffffe0',
  'lime': '#00ff00',
  'limegreen': '#32cd32',
  'linen': '#faf0e6',
  'magenta': '#ff00ff',
  'maroon': '#800000',
  'mediumaquamarine': '#66cdaa',
  'mediumblue': '#0000cd',
  'mediumorchid': '#ba55d3',
  'mediumpurple': '#9370db',
  'mediumseagreen': '#3cb371',
  'mediumslateblue': '#7b68ee',
  'mediumspringgreen': '#00fa9a',
  'mediumturquoise': '#48d1cc',
  'mediumvioletred': '#c71585',
  'midnightblue': '#191970',
  'mintcream': '#f5fffa',
  'mistyrose': '#ffe4e1',
  'moccasin': '#ffe4b5',
  'navajowhite': '#ffdead',
  'navy': '#000080',
  'oldlace': '#fdf5e6',
  'olive': '#808000',
  'olivedrab': '#6b8e23',
  'orange': '#ffa500',
  'orangered': '#ff4500',
  'orchid': '#da70d6',
  'palegoldenrod': '#eee8aa',
  'palegreen': '#98fb98',
  'paleturquoise': '#afeeee',
  'palevioletred': '#db7093',
  'papayawhip': '#ffefd5',
  'peachpuff': '#ffdab9',
  'peru': '#cd853f',
  'pink': '#ffc0cb',
  'plum': '#dda0dd',
  'powderblue': '#b0e0e6',
  'purple': '#800080',
  'rebeccapurple': '#663399',
  'red': '#ff0000',
  'rosybrown': '#bc8f8f',
  'royalblue': '#4169e1',
  'saddlebrown': '#8b4513',
  'salmon': '#fa8072',
  'sandybrown': '#f4a460',
  'seagreen': '#2e8b57',
  'seashell': '#fff5ee',
  'sienna': '#a0522d',
  'silver': '#c0c0c0',
  'skyblue': '#87ceeb',
  'slateblue': '#6a5acd',
  'slategray': '#708090',
  'slategrey': '#708090',
  'snow': '#fffafa',
  'springgreen': '#00ff7f',
  'steelblue': '#4682b4',
  'tan': '#d2b48c',
  'teal': '#008080',
  'thistle': '#d8bfd8',
  'tomato': '#ff6347',
  'turquoise': '#40e0d0',
  'violet': '#ee82ee',
  'wheat': '#f5deb3',
  'white': '#ffffff',
  'whitesmoke': '#f5f5f5',
  'yellow': '#ffff00',
  'yellowgreen': '#9acd32',
};

/// A standalone state-owning text-centric color input.
///
/// The answer is always the exact current text, including unfinished or
/// malformed color notation. The preview parses that text only for display and
/// always pairs any color swatch with canonical text and numeric channels.
///
/// ### Basic usage
///
/// ```dart
/// const ColorTextInput(label: 'accent color');
/// ```
///
/// ### Pre-filled color notation (`initialValue`)
///
/// ```dart
/// const ColorTextInput(label: 'accent color', initialValue: '#663399');
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// ColorTextInput(
///   label: 'accent color',
///   onChanged: (text) => print('Color text: $text'),
/// );
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const ColorTextInput(label: 'accent color', width: 42);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const ColorTextInput(label: 'accent color', standaloneFocused: false);
/// ```
class ColorTextInput extends StatefulFormField {
  const ColorTextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
    this.onChanged,
    this.width = 34,
  });

  /// Initial exact color text. This seeds state rather than controlling it.
  final String initialValue;

  /// Called with exact text when it changes.
  final ValueChanged<String>? onChanged;

  /// The visible editor width in terminal cells.
  final double width;

  @override
  State<ColorTextInput> createState() => ColorTextInputState();
}

/// State for [ColorTextInput].
class ColorTextInputState extends FormFieldState<ColorTextInput> {
  late final TextEditingController _controller = TextEditingController(
    text: component.initialValue,
  );

  /// The exact current text.
  String get text => _controller.text;

  /// The parsed color used for preview, or null when the exact text is not a
  /// supported color notation.
  RgbColor? get parsedValue => RgbColor.tryParse(text);

  @override
  Object? readValue() => text;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final parsed = parsedValue;
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            focused: isFocused,
            width: component.width,
            placeholder: '#663399 or rebeccapurple',
            placeholderStyle: TextStyle(color: theme.outline),
            style: TextStyle(color: theme.onSurface),
            cursorColor: theme.primary,
            selectionColor: theme.selectionColor,
            onChanged: (_) {
              setState(() {});
              component.onChanged?.call(text);
            },
            decoration: InputDecoration(
              border: BoxBorder.all(color: theme.outlineVariant),
              focusedBorder: BoxBorder.all(
                color: theme.primary,
                style: BoxBorderStyle.bold,
              ),
              fillColor: theme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 1),
            ),
          ),
          Row(
            children: [
              Text('preview ', style: TextStyle(color: theme.onBackground)),
              Text(
                '    ',
                style: TextStyle(
                  backgroundColor: parsed == null
                      ? theme.error
                      : _terminalColor(parsed),
                ),
              ),
              Text(
                ' ${parsed?.toHex() ?? 'invalid color'}',
                style: TextStyle(
                  color: parsed == null ? theme.error : theme.onBackground,
                ),
              ),
            ],
          ),
          Text(
            ' rgb=${parsed == null ? '—' : '${parsed.red},${parsed.green},${parsed.blue}'}'
            ' alpha=${parsed == null ? '—' : parsed.alpha?.toString() ?? 'none'}',
            style: TextStyle(
              color: parsed == null ? theme.error : theme.onBackground,
            ),
          ),
        ],
      ),
    );
  }
}

Color _terminalColor(RgbColor color) =>
    Color.fromARGB(color.alpha ?? 255, color.red, color.green, color.blue);

/// One labeled color choice in a palette.
final class ColorSwatch {
  const ColorSwatch(this.name, this.color);

  /// Human-readable swatch name rendered next to the color.
  final String name;

  /// The typed color emitted when this swatch is chosen.
  final RgbColor color;

  /// Canonical lowercase hex text for the swatch.
  String get hex => color.toHex();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorSwatch && other.name == name && other.color == color;

  @override
  int get hashCode => Object.hash(name, color);

  @override
  String toString() => '$name ($hex)';
}

/// A small terminal-safe default palette.
const defaultColorSwatches = <ColorSwatch>[
  ColorSwatch('red', RgbColor(255, 0, 0)),
  ColorSwatch('orange', RgbColor(255, 128, 0)),
  ColorSwatch('yellow', RgbColor(255, 255, 0)),
  ColorSwatch('green', RgbColor(0, 128, 0)),
  ColorSwatch('cyan', RgbColor(0, 255, 255)),
  ColorSwatch('blue', RgbColor(0, 0, 255)),
  ColorSwatch('purple', RgbColor(128, 0, 128)),
  ColorSwatch('magenta', RgbColor(255, 0, 255)),
  ColorSwatch('white', RgbColor(255, 255, 255)),
  ColorSwatch('gray', RgbColor(128, 128, 128)),
  ColorSwatch('black', RgbColor(0, 0, 0)),
  ColorSwatch('rebeccapurple', RgbColor(102, 51, 153)),
];

/// A standalone keyboard-navigable color palette input.
///
/// Arrow keys move through the swatch grid. Enter or Space chooses the
/// highlighted swatch and emits its typed [RgbColor]. Every color cell and the
/// selected preview pair color with readable names, canonical hex, and numeric
/// channels rather than relying on color alone.
///
/// ### Basic usage
///
/// ```dart
/// const ColorPaletteInput(label: 'brand color');
/// ```
///
/// ### Pre-selected color (`initialValue`)
///
/// ```dart
/// const ColorPaletteInput(
///   label: 'brand color',
///   initialValue: RgbColor(102, 51, 153),
/// );
/// ```
///
/// ### Custom palette grid (`swatches`, `columns`, `width`)
///
/// [swatches] supplies the choices, [columns] sets the grid column count
/// (and Up/Down stride), and [width] sets the total grid width divided across
/// columns:
///
/// ```dart
/// const ColorPaletteInput(
///   label: 'status color',
///   swatches: [
///     ColorSwatch('ok', RgbColor(0, 160, 80)),
///     ColorSwatch('warn', RgbColor(220, 160, 0)),
///     ColorSwatch('error', RgbColor(210, 50, 50)),
///     ColorSwatch('info', RgbColor(40, 120, 220)),
///   ],
///   columns: 2,
///   width: 40,
/// );
/// ```
///
/// ### Change notifications (`onChanged`)
///
/// ```dart
/// ColorPaletteInput(
///   label: 'brand color',
///   onChanged: (color) => print('Selected: ${color.toHex()}'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const ColorPaletteInput(label: 'brand color', standaloneFocused: false);
/// ```
class ColorPaletteInput extends StatefulFormField {
  const ColorPaletteInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue,
    this.swatches = defaultColorSwatches,
    this.columns = 3,
    this.onChanged,
    this.width = 48,
  }) : assert(columns > 0);

  /// Initial typed color. This seeds state rather than controlling it.
  final RgbColor? initialValue;

  /// The palette choices in display order.
  final List<ColorSwatch> swatches;

  /// Number of grid columns used for arrow navigation and rendering.
  final int columns;

  /// Called when a swatch is chosen.
  final ValueChanged<RgbColor>? onChanged;

  /// The visible palette width in terminal cells.
  final double width;

  @override
  State<ColorPaletteInput> createState() => ColorPaletteInputState();
}

/// State for [ColorPaletteInput].
class ColorPaletteInputState extends FormFieldState<ColorPaletteInput> {
  late RgbColor? _selected;
  late int _highlightedIndex;

  /// The currently highlighted swatch index.
  int get highlightedIndex => _highlightedIndex;

  /// The selected typed color, or null before a selection exists.
  RgbColor? get value => _selected;

  @override
  Object? readValue() => _selected;

  @override
  void initState() {
    super.initState();
    _selected = component.initialValue;
    final initialIndex = component.swatches.indexWhere(
      (swatch) => swatch.color == component.initialValue,
    );
    _highlightedIndex = initialIndex == -1 ? 0 : initialIndex;
  }

  bool _handleKey(KeyboardEvent event) {
    if (component.swatches.isEmpty) return false;
    var delta = 0;
    if (event.logicalKey == LogicalKey.arrowLeft) delta = -1;
    if (event.logicalKey == LogicalKey.arrowRight) delta = 1;
    if (event.logicalKey == LogicalKey.arrowUp) delta = -component.columns;
    if (event.logicalKey == LogicalKey.arrowDown) delta = component.columns;
    if (delta != 0) {
      setState(
        () => _highlightedIndex =
            (_highlightedIndex + delta + component.swatches.length) %
            component.swatches.length,
      );
      return true;
    }
    if (event.logicalKey == LogicalKey.enter ||
        event.logicalKey == LogicalKey.space) {
      final color = component.swatches[_highlightedIndex].color;
      setState(() => _selected = color);
      component.onChanged?.call(color);
      return true;
    }
    return false;
  }

  Component _swatchCell(BuildContext context, int index, TuiThemeData theme) {
    final swatch = component.swatches[index];
    final highlighted = isFocused && index == _highlightedIndex;
    final selected = swatch.color == _selected;
    return Container(
      width: component.width / component.columns,
      padding: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: highlighted ? theme.selectionColor : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                highlighted
                    ? '>'
                    : selected
                    ? '•'
                    : ' ',
                style: TextStyle(color: theme.primary),
              ),
              Text('■', style: TextStyle(color: _terminalColor(swatch.color))),
              Expanded(
                child: Text(
                  ' ${swatch.name}',
                  style: TextStyle(color: theme.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            ' ${swatch.hex}',
            style: TextStyle(color: theme.outline),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final selected = _selected;
    final rows =
        (component.swatches.length + component.columns - 1) ~/
        component.columns;
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: _handleKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: component.width,
              decoration: BoxDecoration(
                color: theme.surface,
                border: BoxBorder.all(
                  color: isFocused ? theme.primary : theme.outlineVariant,
                  style: isFocused
                      ? BoxBorderStyle.bold
                      : BoxBorderStyle.rounded,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var row = 0; row < rows; row++)
                    Row(
                      children: [
                        for (
                          var column = 0;
                          column < component.columns;
                          column++
                        )
                          if (row * component.columns + column <
                              component.swatches.length)
                            _swatchCell(
                              context,
                              row * component.columns + column,
                              theme,
                            ),
                      ],
                    ),
                ],
              ),
            ),
            Row(
              children: [
                Text('selected ', style: TextStyle(color: theme.onBackground)),
                Text(
                  '    ',
                  style: TextStyle(
                    backgroundColor: selected == null
                        ? theme.surface
                        : _terminalColor(selected),
                  ),
                ),
                Text(
                  ' ${selected?.toHex() ?? 'none'}',
                  style: TextStyle(color: theme.onBackground),
                ),
              ],
            ),
            Text(
              ' rgb=${selected == null ? '—' : '${selected.red},${selected.green},${selected.blue}'}'
              ' alpha=${selected == null ? '—' : selected.alpha?.toString() ?? 'none'}',
              style: TextStyle(color: theme.onBackground),
            ),
          ],
        ),
      ),
    );
  }
}
