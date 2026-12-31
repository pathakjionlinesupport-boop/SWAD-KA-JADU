import 'dart:math' as math;

double _norm(double value) => (value % 360.0 + 360.0) % 360.0;
double _sinDeg(double value) => math.sin(value * math.pi / 180.0);

/// Geocentric apparent ecliptic longitudes using the principal Meeus
/// solar and lunar periodic terms. Values are tropical degrees.
({double moon, double sun}) eclipticSunMoonLongitudes(DateTime date) {
  final utc = date.toUtc();
  final jd = utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
  final t = (jd - 2451545.0) / 36525.0;
  final t2 = t * t, t3 = t2 * t, t4 = t3 * t;
  final l0 = _norm(280.46646 + 36000.76983 * t + 0.0003032 * t2);
  final m = _norm(357.52911 + 35999.05029 * t - 0.0001537 * t2 + t3 / 24490000.0);
  final c = (1.914602 - 0.004817 * t - 0.000014 * t2) * _sinDeg(m)
      + (0.019993 - 0.000101 * t) * _sinDeg(2 * m)
      + 0.000289 * _sinDeg(3 * m);
  final omega = 125.04 - 1934.136 * t;
  final sun = _norm(l0 + c - 0.00569 - 0.00478 * _sinDeg(omega));

  final lp = _norm(218.3164477 + 481267.88123421 * t - 0.0015786 * t2 + t3 / 538841.0 - t4 / 65194000.0);
  final d = _norm(297.8501921 + 445267.1114034 * t - 0.0018819 * t2 + t3 / 545868.0 - t4 / 113065000.0);
  final lunarM = _norm(357.5291092 + 35999.0502909 * t - 0.0001536 * t2 + t3 / 24490000.0);
  final mp = _norm(134.9633964 + 477198.8675055 * t + 0.0087414 * t2 + t3 / 69699.0 - t4 / 14712000.0);
  final f = _norm(93.2720950 + 483202.0175233 * t - 0.0036539 * t2 - t3 / 3526000.0 + t4 / 863310000.0);
  final e = 1.0 - 0.002516 * t - 0.0000074 * t2;
  final correction = 6.289 * _sinDeg(mp)
      + 1.274 * _sinDeg(2 * d - mp)
      + 0.658 * _sinDeg(2 * d)
      + 0.214 * _sinDeg(2 * mp)
      - 0.186 * e * _sinDeg(lunarM)
      - 0.114 * _sinDeg(2 * f)
      + 0.059 * _sinDeg(2 * d - 2 * mp)
      + 0.057 * e * _sinDeg(2 * d - lunarM - mp)
      + 0.053 * _sinDeg(2 * d + mp)
      + 0.046 * e * _sinDeg(2 * d - lunarM)
      + 0.041 * e * _sinDeg(mp - lunarM)
      - 0.035 * _sinDeg(d)
      - 0.031 * e * _sinDeg(mp + lunarM)
      - 0.015 * _sinDeg(2 * f - 2 * d)
      - 0.011 * _sinDeg(2 * d - 4 * mp);
  return (moon: _norm(lp + correction), sun: sun);
}
