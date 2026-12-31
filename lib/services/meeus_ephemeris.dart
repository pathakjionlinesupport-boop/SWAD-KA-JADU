// Meeus Ch. 25/47 Sun and Moon geocentric position series.
// Adapted from moon_sighting by Aric Camarata (MIT); see
// third_party/licenses/moon_sighting_LICENSE.txt.
import 'dart:math' as math;

typedef _Vec3 = (double, double, double);
const double _j2000 = 2451545.0;
const double _daysPerJulianCentury = 36525.0;
const double _deg2rad = math.pi / 180.0;
const double _auKm = 149597870.7;

/// Geocentric ecliptic longitudes derived from the Sun/Moon position vectors.
/// UTC-to-TT uses TAI-UTC = 37 seconds (current leap-second offset) + 32.184s.
({double moon, double sun}) eclipticSunMoonLongitudes(DateTime date) {
  final jdUtc = date.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;
  final jdTt = jdUtc + 69.184 / 86400.0;
  final t = (jdTt - _j2000) / _daysPerJulianCentury;
  final vectors = _moonSunVectors(jdTt);
  final obliquity = (23.439291111 -
          0.013004167 * t -
          0.0000001638 * t * t +
          0.0000005036 * t * t * t) *
      _deg2rad;
  double longitude(_Vec3 vector) {
    final eclipticY =
        vector.$2 * math.cos(obliquity) + vector.$3 * math.sin(obliquity);
    final value = math.atan2(eclipticY, vector.$1) / _deg2rad;
    return (value % 360 + 360) % 360;
  }
  return (
    moon: longitude(vectors.moonGCRS),
    sun: longitude(vectors.sunGCRS),
  );
}

({_Vec3 moonGCRS, _Vec3 sunGCRS}) _moonSunVectors(double jdTT) {
  final t = (jdTT - _j2000) / _daysPerJulianCentury;

  // Sun (Meeus Ch. 25)
  final l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
  final mSun = 357.52911 + 35999.05029 * t - 0.0001537 * t * t;
  final mSunRad = (mSun % 360) * _deg2rad;
  final eSun = 0.016708634 - 0.000042037 * t - 0.0000001267 * t * t;

  final c =
      (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(mSunRad) +
      (0.019993 - 0.000101 * t) * math.sin(2 * mSunRad) +
      0.000289 * math.sin(3 * mSunRad);

  final sunLonDeg = l0 + c;
  final nuRad = mSunRad + c * _deg2rad;
  final rAU = (1.000001018 * (1 - eSun * eSun)) / (1 + eSun * math.cos(nuRad));
  final rKm = rAU * _auKm;

  final omega = (125.04 - 1934.136 * t) * _deg2rad;
  final sunLonApp = sunLonDeg - 0.00569 - 0.00478 * math.sin(omega);
  final sunLonRad = sunLonApp * _deg2rad;

  final eps =
      (23.439291111 -
          0.013004167 * t -
          0.0000001638 * t * t +
          0.0000005036 * t * t * t) *
      _deg2rad;

  final sunGCRS = (
    rKm * math.cos(sunLonRad),
    rKm * math.sin(sunLonRad) * math.cos(eps),
    rKm * math.sin(sunLonRad) * math.sin(eps),
  );

  // Moon (Meeus Ch. 47)
  final lp =
      218.3164477 +
      481267.88123421 * t -
      0.0015786 * t * t +
      (t * t * t) / 538841 -
      (t * t * t * t) / 65194000;
  final d =
      297.8501921 +
      445267.1114034 * t -
      0.0018819 * t * t +
      (t * t * t) / 545868 -
      (t * t * t * t) / 113065000;
  final m =
      357.5291092 +
      35999.0502909 * t -
      0.0001536 * t * t +
      (t * t * t) / 24490000;
  final mp =
      134.9633964 +
      477198.8675055 * t +
      0.0087414 * t * t +
      (t * t * t) / 69699 -
      (t * t * t * t) / 14712000;
  final f =
      93.272095 +
      483202.0175233 * t -
      0.0036539 * t * t -
      (t * t * t) / 3526000 +
      (t * t * t * t) / 863310000;

  final a1 = (119.75 + 131.849 * t) * _deg2rad;
  final a2 = (53.09 + 479264.29 * t) * _deg2rad;
  final a3 = (313.45 + 481266.484 * t) * _deg2rad;

  final dR = (d % 360) * _deg2rad;
  final mR = (m % 360) * _deg2rad;
  final mpR = (mp % 360) * _deg2rad;
  final fR = (f % 360) * _deg2rad;

  final e = 1 - 0.002516 * t - 0.0000074 * t * t;

  // Longitude and distance: 30 terms from Meeus Table 47.A
  // [d, m, mp, f, Sl (1e-6 deg), Sr (1e-3 km)]
  const ld = <(int, int, int, int, int, int)>[
    (0, 0, 1, 0, 6288774, -20905355),
    (2, 0, -1, 0, 1274027, -3699111),
    (2, 0, 0, 0, 658314, -2955968),
    (0, 0, 2, 0, 213618, -569925),
    (0, 1, 0, 0, -185116, 48888),
    (0, 0, 0, 2, -114332, -3149),
    (2, 0, -2, 0, 58793, 246158),
    (2, -1, -1, 0, 57066, -152138),
    (2, 0, 1, 0, 53322, -170733),
    (2, -1, 0, 0, 45758, -204586),
    (0, 1, -1, 0, -40923, -129620),
    (1, 0, 0, 0, -34720, 108743),
    (0, 1, 1, 0, -30383, 104755),
    (2, 0, 0, -2, 15327, 10321),
    (0, 0, 1, 2, -12528, 0),
    (0, 0, 1, -2, 10980, 79661),
    (4, 0, -1, 0, 10675, -34782),
    (0, 0, 3, 0, 10034, -23210),
    (4, 0, -2, 0, 8548, -21636),
    (2, 1, -1, 0, -7888, 24208),
    (2, 1, 0, 0, -6766, 30824),
    (1, 0, -1, 0, -5163, -8379),
    (1, 1, 0, 0, 4987, -16675),
    (2, -1, 1, 0, 4036, -12831),
    (2, 0, 2, 0, 3994, -10445),
    (4, 0, 0, 0, 3861, -11650),
    (2, 0, -3, 0, 3665, 14403),
    (0, 1, -2, 0, -2689, -7003),
    (2, 0, -1, 2, -2602, 0),
    (2, -1, -2, 0, 2390, 10056),
  ];

  var sl = 0.0;
  var sr = 0.0;
  for (final (di, mi, mpi, fi, slc, src) in ld) {
    final arg = di * dR + mi * mR + mpi * mpR + fi * fR;
    final eCorr =
        mi.abs() == 2
            ? e * e
            : mi.abs() == 1
            ? e
            : 1.0;
    sl += slc * eCorr * math.sin(arg);
    sr += src * eCorr * math.cos(arg);
  }

  sl +=
      3958 * math.sin(a1) +
      1962 * math.sin((lp - f) * _deg2rad) +
      318 * math.sin(a2);

  // Latitude: 20 terms from Meeus Table 47.B
  const fb = <(int, int, int, int, int)>[
    (0, 0, 0, 1, 5128122),
    (0, 0, 1, 1, 280602),
    (0, 0, 1, -1, 277693),
    (2, 0, 0, -1, 173237),
    (2, 0, -1, 1, 55413),
    (2, 0, -1, -1, 46271),
    (2, 0, 0, 1, 32573),
    (0, 0, 2, 1, 17198),
    (2, 0, 1, -1, 9266),
    (0, 0, 2, -1, 8822),
    (2, -1, 0, -1, 8216),
    (2, 0, -2, -1, 4324),
    (2, 0, 1, 1, 4200),
    (2, 1, 0, -1, -3359),
    (2, -1, -1, 1, 2463),
    (2, -1, 0, 1, 2211),
    (2, -1, -1, -1, 2065),
    (0, 1, -1, -1, -1870),
    (4, 0, -1, -1, 1828),
    (0, 1, 0, 1, -1794),
  ];

  var sb = 0.0;
  for (final (di, mi, mpi, fi, sbc) in fb) {
    final arg = di * dR + mi * mR + mpi * mpR + fi * fR;
    final eCorr =
        mi.abs() == 2
            ? e * e
            : mi.abs() == 1
            ? e
            : 1.0;
    sb += sbc * eCorr * math.sin(arg);
  }

  sb +=
      -2235 * math.sin(lp * _deg2rad) +
      382 * math.sin(a3) +
      175 * math.sin(a1 - fR) +
      175 * math.sin(a1 + fR) +
      127 * math.sin((lp - mp) * _deg2rad) -
      115 * math.sin((lp + mp) * _deg2rad);

  final moonLonDeg = lp + sl * 1e-6;
  final moonLatDeg = sb * 1e-6;
  final moonDistKm = 385000.56 + sr * 0.001;

  final moonLonRad = moonLonDeg * _deg2rad;
  final moonLatRad = moonLatDeg * _deg2rad;

  final moonGCRS = (
    moonDistKm * math.cos(moonLatRad) * math.cos(moonLonRad),
    moonDistKm *
        (math.cos(eps) * math.cos(moonLatRad) * math.sin(moonLonRad) -
            math.sin(eps) * math.sin(moonLatRad)),
    moonDistKm *
        (math.sin(eps) * math.cos(moonLatRad) * math.sin(moonLonRad) +
            math.cos(eps) * math.sin(moonLatRad)),
  );

  return (moonGCRS: moonGCRS, sunGCRS: sunGCRS);
}

