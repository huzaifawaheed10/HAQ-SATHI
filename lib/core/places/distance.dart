import 'dart:math';

/// A place on the map.
typedef MapPoint = ({double latitude, double longitude});

/// The shortest way over the earth, through the air.
double kilometresBetween(MapPoint a, MapPoint b) {
  double half(double degrees) => sin(degrees * pi / 360);
  final h =
      pow(half(b.latitude - a.latitude), 2) +
      cos(a.latitude * pi / 180) *
          cos(b.latitude * pi / 180) *
          pow(half(b.longitude - a.longitude), 2);
  return 2 * 6371 * asin(min(1, sqrt(h)));
}
