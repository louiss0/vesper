import 'dart:convert';
import 'dart:io';
import 'dart:math';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/theme_audit.dart <themes.json>');
    exitCode = 64;
    return;
  }

  Object? decoded;
  try {
    decoded = jsonDecode(File(args[0]).readAsStringSync());
  } on FormatException {
    stderr.writeln('theme audit input is not valid JSON');
    exitCode = 1;
    return;
  }
  if (decoded is! Map || decoded['themes'] is! List) {
    stderr.writeln("theme audit input must contain a top-level 'themes' list");
    exitCode = 1;
    return;
  }
  final themes = decoded['themes'] as List<Object?>;
  final failures = <String>[];
  final seenNames = <String>{};
  final seenPalettes = <String, String>{};

  for (final value in themes) {
    final theme = value as Map<String, Object?>;
    final name = theme['name'];
    if (name is String && name.isNotEmpty && !seenNames.add(name)) {
      failures.add("$name: duplicate certified ambient color theme name");
    }
    if (name is String &&
        name.isNotEmpty &&
        !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)) {
      failures.add("$name: theme name must be a lowerCamel Dart constant name");
    }
    for (final field in requiredThemeFields) {
      final fieldValue = theme[field];
      if (fieldValue is! String || fieldValue.isEmpty) {
        failures.add("$name: missing provenance metadata field '$field'");
      }
    }
    for (final field in const ['sourceUrl', 'licenseUrl']) {
      final url = theme[field];
      if (url is String && url.isNotEmpty && !isHttpUrl(url)) {
        failures.add(
          "$name: provenance URL field '$field' is malformed: '$url'",
        );
      }
    }
    final brightness = theme['brightness'];
    if (brightness != 'dark' && brightness != 'light') {
      failures.add("$name: brightness '$brightness' must be 'dark' or 'light'");
    }
    final colorsValue = theme['colors'];
    if (colorsValue is! Map) {
      failures.add("$name: missing provenance metadata object 'colors'");
      continue;
    }
    final colors = colorsValue.cast<String, Object?>();
    final backgroundColor = parseHexColor(colors['background']);
    if (backgroundColor != null &&
        (brightness == 'dark' || brightness == 'light')) {
      final backgroundIsLight =
          relativeLuminance(quantizeToAnsi256(backgroundColor)) >= 0.5;
      if ((brightness == 'light') != backgroundIsLight) {
        failures.add(
          "$name: brightness '$brightness' contradicts the background color",
        );
      }
    }
    for (final role in requiredColorRoles) {
      if (!colors.containsKey(role)) {
        failures.add("$name: missing semantic color role '$role'");
      } else if (parseHexColor(colors[role]) == null) {
        failures.add(
          "$name: semantic color role '$role' has malformed value "
          "'${colors[role]}'",
        );
      }
    }
    if (requiredColorRoles.every(
      (role) => parseHexColor(colors[role]) != null,
    )) {
      final paletteSignature = requiredColorRoles
          .map((role) {
            final color = quantizeToAnsi256(parseHexColor(colors[role])!);
            return '$role:${color.red},${color.green},${color.blue}';
          })
          .join(';');
      final existingTheme = seenPalettes[paletteSignature];
      if (existingTheme == null) {
        seenPalettes[paletteSignature] = '$name';
      } else {
        failures.add(
          '$name: duplicate palette of certified ambient color theme '
          '$existingTheme after ANSI-256 quantization',
        );
      }
    }
    final license = theme['license'];
    if (!strictPermissiveLicenses.contains(license)) {
      failures.add("$name: license '$license' is not strict permissive");
    }
    for (final pair in semanticTextPairs) {
      final foreground = parseHexColor(colors[pair.foreground]);
      final background = parseHexColor(colors[pair.background]);
      if (foreground == null || background == null) {
        continue;
      }
      final ratio = contrastRatio(
        quantizeToAnsi256(foreground),
        quantizeToAnsi256(background),
      );
      if (ratio < 4.5) {
        failures.add(
          '$name: ${pair.foreground}/${pair.background} contrast '
          '${ratio.toStringAsFixed(2)}:1 after ANSI-256 quantization '
          'is below 4.5:1',
        );
      }
    }
    for (final pair in colorVisionSemanticPairs) {
      final first = parseHexColor(colors[pair.first]);
      final second = parseHexColor(colors[pair.second]);
      if (first == null || second == null) {
        continue;
      }
      for (final simulation in colorVisionSimulations.entries) {
        final distance = deltaE2000(
          simulateColorVisionDeficiency(
            quantizeToAnsi256(first),
            simulation.value,
          ),
          simulateColorVisionDeficiency(
            quantizeToAnsi256(second),
            simulation.value,
          ),
        );
        if (distance < 10) {
          failures.add(
            '$name: ${pair.first}/${pair.second} CIEDE2000 separation '
            '${distance.toStringAsFixed(2)} under ${simulation.key} '
            'is below 10',
          );
        }
      }
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('theme audit failed:');
    for (final failure in failures) {
      stderr.writeln('- $failure');
    }
    exitCode = 1;
    return;
  }

  final count = themes.length;
  stdout.writeln(
    '$count certified ambient color theme${count == 1 ? '' : 's'} passed',
  );
}

const requiredThemeFields = [
  'name',
  'sourceName',
  'brightness',
  'license',
  'sourceUrl',
  'licenseUrl',
];

const strictPermissiveLicenses = {
  'MIT',
  'MIT OR Apache-2.0',
  'Apache-2.0',
  'BSD-1-Clause',
  'BSD-2-Clause',
  'BSD-3-Clause',
  '0BSD',
  'ISC',
  'Zlib',
  'CC0-1.0',
  'Unlicense',
};

const requiredColorRoles = [
  'background',
  'onBackground',
  'surface',
  'onSurface',
  'primary',
  'onPrimary',
  'secondary',
  'onSecondary',
  'error',
  'onError',
  'success',
  'onSuccess',
  'warning',
  'onWarning',
  'outline',
  'outlineVariant',
  'selectionColor',
];

const semanticTextPairs = [
  (foreground: 'onBackground', background: 'background'),
  (foreground: 'onSurface', background: 'surface'),
  (foreground: 'onPrimary', background: 'primary'),
  (foreground: 'onSecondary', background: 'secondary'),
  (foreground: 'onError', background: 'error'),
  (foreground: 'onSuccess', background: 'success'),
  (foreground: 'onWarning', background: 'warning'),
  (foreground: 'primary', background: 'background'),
  (foreground: 'primary', background: 'surface'),
  (foreground: 'secondary', background: 'background'),
  (foreground: 'secondary', background: 'surface'),
  (foreground: 'error', background: 'background'),
  (foreground: 'error', background: 'surface'),
  (foreground: 'success', background: 'background'),
  (foreground: 'success', background: 'surface'),
  (foreground: 'warning', background: 'background'),
  (foreground: 'warning', background: 'surface'),
  (foreground: 'outline', background: 'background'),
  (foreground: 'outline', background: 'surface'),
];

const colorVisionSemanticPairs = [
  (first: 'error', second: 'success'),
  (first: 'error', second: 'warning'),
  (first: 'error', second: 'primary'),
  (first: 'success', second: 'warning'),
  (first: 'success', second: 'primary'),
  (first: 'warning', second: 'primary'),
  (first: 'primary', second: 'outline'),
  (first: 'success', second: 'outline'),
];

const colorVisionSimulations = {
  'protanopia': [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  'deuteranopia': [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ],
  'tritanopia': [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ],
};

class RgbColor {
  const RgbColor(this.red, this.green, this.blue);

  final int red;
  final int green;
  final int blue;
}

bool isHttpUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

RgbColor? parseHexColor(Object? value) {
  if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    return null;
  }
  return RgbColor(
    int.parse(value.substring(1, 3), radix: 16),
    int.parse(value.substring(3, 5), radix: 16),
    int.parse(value.substring(5, 7), radix: 16),
  );
}

double contrastRatio(RgbColor first, RgbColor second) {
  final firstLuminance = relativeLuminance(first);
  final secondLuminance = relativeLuminance(second);
  final lighter = firstLuminance > secondLuminance
      ? firstLuminance
      : secondLuminance;
  final darker = firstLuminance > secondLuminance
      ? secondLuminance
      : firstLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

double relativeLuminance(RgbColor color) {
  return 0.2126 * linearChannel(color.red) +
      0.7152 * linearChannel(color.green) +
      0.0722 * linearChannel(color.blue);
}

double linearChannel(int value) {
  final channel = value / 255.0;
  if (channel <= 0.04045) {
    return channel / 12.92;
  }
  return pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

int linearToSrgbByte(double value) {
  final channel = value.clamp(0.0, 1.0).toDouble();
  final encoded = channel <= 0.0031308
      ? 12.92 * channel
      : 1.055 * pow(channel, 1 / 2.4) - 0.055;
  return (encoded * 255).round().clamp(0, 255).toInt();
}

RgbColor simulateColorVisionDeficiency(
  RgbColor color,
  List<List<double>> matrix,
) {
  final linear = [
    linearChannel(color.red),
    linearChannel(color.green),
    linearChannel(color.blue),
  ];
  final channels = [
    for (final row in matrix)
      linearToSrgbByte(
        row[0] * linear[0] + row[1] * linear[1] + row[2] * linear[2],
      ),
  ];
  return RgbColor(channels[0], channels[1], channels[2]);
}

class LabColor {
  const LabColor(this.lightness, this.a, this.b);

  final double lightness;
  final double a;
  final double b;
}

LabColor labColor(RgbColor color) {
  final red = linearChannel(color.red);
  final green = linearChannel(color.green);
  final blue = linearChannel(color.blue);
  var x = red * 0.4124564 + green * 0.3575761 + blue * 0.1804375;
  var y = red * 0.2126729 + green * 0.7151522 + blue * 0.0721750;
  var z = red * 0.0193339 + green * 0.1191920 + blue * 0.9503041;
  x /= 0.95047;
  z /= 1.08883;

  double pivot(double value) {
    return value > 0.008856
        ? pow(value, 1 / 3).toDouble()
        : 7.787 * value + 16 / 116;
  }

  final fx = pivot(x);
  final fy = pivot(y);
  final fz = pivot(z);
  return LabColor(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}

double deltaE2000(RgbColor first, RgbColor second) {
  return deltaE2000Lab(labColor(first), labColor(second));
}

double deltaE2000Lab(LabColor firstLab, LabColor secondLab) {
  final meanLightness = (firstLab.lightness + secondLab.lightness) / 2;
  final firstChroma = sqrt(firstLab.a * firstLab.a + firstLab.b * firstLab.b);
  final secondChroma = sqrt(
    secondLab.a * secondLab.a + secondLab.b * secondLab.b,
  );
  final meanChroma = (firstChroma + secondChroma) / 2;
  final chromaPower = pow(meanChroma, 7).toDouble();
  final g = 0.5 * (1 - sqrt(chromaPower / (chromaPower + pow(25, 7))));
  final firstAPrime = (1 + g) * firstLab.a;
  final secondAPrime = (1 + g) * secondLab.a;
  final firstChromaPrime = sqrt(
    firstAPrime * firstAPrime + firstLab.b * firstLab.b,
  );
  final secondChromaPrime = sqrt(
    secondAPrime * secondAPrime + secondLab.b * secondLab.b,
  );
  final meanChromaPrime = (firstChromaPrime + secondChromaPrime) / 2;
  final firstHue = huePrime(firstAPrime, firstLab.b);
  final secondHue = huePrime(secondAPrime, secondLab.b);
  final lightnessDifference = secondLab.lightness - firstLab.lightness;
  final chromaDifference = secondChromaPrime - firstChromaPrime;
  final hueDifference = huePrimeDifference(
    firstHue,
    secondHue,
    firstChromaPrime,
    secondChromaPrime,
  );
  final hueDistance =
      2 *
      sqrt(firstChromaPrime * secondChromaPrime) *
      sin(radians(hueDifference / 2));
  final meanHue = meanHuePrime(
    firstHue,
    secondHue,
    firstChromaPrime,
    secondChromaPrime,
  );
  final t =
      1 -
      0.17 * cos(radians(meanHue - 30)) +
      0.24 * cos(radians(2 * meanHue)) +
      0.32 * cos(radians(3 * meanHue + 6)) -
      0.20 * cos(radians(4 * meanHue - 63));
  final deltaTheta = 30 * exp(-pow((meanHue - 275) / 25, 2));
  final meanChromaPower = pow(meanChromaPrime, 7).toDouble();
  final chromaRotation =
      2 * sqrt(meanChromaPower / (meanChromaPower + pow(25, 7)));
  final lightnessWeight =
      1 +
      (0.015 * pow(meanLightness - 50, 2)) /
          sqrt(20 + pow(meanLightness - 50, 2));
  final chromaWeight = 1 + 0.045 * meanChromaPrime;
  final hueWeight = 1 + 0.015 * meanChromaPrime * t;
  final rotationTerm = -sin(radians(2 * deltaTheta)) * chromaRotation;
  final lightnessTerm = lightnessDifference / lightnessWeight;
  final chromaTerm = chromaDifference / chromaWeight;
  final hueTerm = hueDistance / hueWeight;
  return sqrt(
    lightnessTerm * lightnessTerm +
        chromaTerm * chromaTerm +
        hueTerm * hueTerm +
        rotationTerm * chromaTerm * hueTerm,
  );
}

double huePrime(double a, double b) {
  if (a == 0 && b == 0) {
    return 0;
  }
  final hue = atan2(b, a) * 180 / pi;
  return hue < 0 ? hue + 360 : hue;
}

double huePrimeDifference(
  double firstHue,
  double secondHue,
  double firstChroma,
  double secondChroma,
) {
  if (firstChroma * secondChroma == 0) {
    return 0;
  }
  final difference = secondHue - firstHue;
  if (difference.abs() <= 180) {
    return difference;
  }
  return secondHue <= firstHue ? difference + 360 : difference - 360;
}

double meanHuePrime(
  double firstHue,
  double secondHue,
  double firstChroma,
  double secondChroma,
) {
  if (firstChroma * secondChroma == 0) {
    return firstHue + secondHue;
  }
  if ((firstHue - secondHue).abs() <= 180) {
    return (firstHue + secondHue) / 2;
  }
  return firstHue + secondHue < 360
      ? (firstHue + secondHue + 360) / 2
      : (firstHue + secondHue - 360) / 2;
}

double radians(double degrees) => degrees * pi / 180;

RgbColor quantizeToAnsi256(RgbColor color) {
  final red = linearChannel(color.red);
  final green = linearChannel(color.green);
  final blue = linearChannel(color.blue);
  var bestIndex = 16;
  var bestDistance = double.infinity;

  for (final entry in ansi256Palette) {
    final distance =
        pow(red - entry.red, 2) +
        pow(green - entry.green, 2) +
        pow(blue - entry.blue, 2);
    if (distance < bestDistance) {
      bestDistance = distance.toDouble();
      bestIndex = entry.index;
    }
  }

  return ansi256Color(bestIndex);
}

RgbColor ansi256Color(int index) {
  if (index >= 232) {
    final value = 8 + ((index - 232) * 10);
    return RgbColor(value, value, value);
  }
  final offset = index - 16;
  return RgbColor(
    ansiCubeValue(offset ~/ 36),
    ansiCubeValue((offset % 36) ~/ 6),
    ansiCubeValue(offset % 6),
  );
}

int ansiCubeValue(int index) => index == 0 ? 0 : 55 + (index * 40);

final ansi256Palette = [
  for (var index = 16; index < 256; index++)
    (
      index: index,
      red: linearChannel(ansi256Color(index).red),
      green: linearChannel(ansi256Color(index).green),
      blue: linearChannel(ansi256Color(index).blue),
    ),
];
