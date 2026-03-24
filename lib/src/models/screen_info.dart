import 'rect.dart';

class ScreenInfo {
  final int width;
  final int height;
  final double density;
  final double scaledDensity;
  final int densityDpi;

  const ScreenInfo({
    required this.width,
    required this.height,
    required this.density,
    required this.scaledDensity,
    required this.densityDpi,
  });

  factory ScreenInfo.fromMap(Map<String, dynamic> map) {
    return ScreenInfo(
      width: map['width'] as int? ?? 0,
      height: map['height'] as int? ?? 0,
      density: (map['density'] as num?)?.toDouble() ?? 1.0,
      scaledDensity: (map['scaledDensity'] as num?)?.toDouble() ?? 1.0,
      densityDpi: map['densityDpi'] as int? ?? 160,
    );
  }

  double dpToPx(double dp) => dp * density;
  double pxToDp(double px) => px / density;
  double spToPx(double sp) => sp * scaledDensity;
  double pxToSp(double px) => px / scaledDensity;

  Map<String, dynamic> toMap() {
    return {
      'width': width,
      'height': height,
      'density': density,
      'scaledDensity': scaledDensity,
      'densityDpi': densityDpi,
    };
  }

  @override
  String toString() =>
      'ScreenInfo(width: $width, height: $height, density: $density)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScreenInfo &&
          width == other.width &&
          height == other.height &&
          density == other.density;

  @override
  int get hashCode => width.hashCode ^ height.hashCode ^ density.hashCode;
}
