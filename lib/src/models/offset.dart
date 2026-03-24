class Offset {
  final double x;
  final double y;

  const Offset(this.x, this.y);

  @override
  String toString() => 'Offset($x, $y)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Offset && x == other.x && y == other.y;

  @override
  int get hashCode => x.hashCode ^ y.hashCode;
}
