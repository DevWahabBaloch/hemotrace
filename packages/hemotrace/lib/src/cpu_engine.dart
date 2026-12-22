import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry.dart';
import 'params.dart';
import 'rng.dart';

/// Floats per recorded photon: 5 path lengths, max depth, exit, z.
///
/// `exit` is the angle around the finger in radians, or for slabs 0
/// (reflected) and 1 (transmitted).
const int recordStride = 8;

class SimResult {
  const SimResult(this.launched, this.records);

  final int launched;

  /// [recordStride] floats per detected photon.
  final Float32List records;

  int get detected => records.length ~/ recordStride;

  static SimResult merge(List<SimResult> parts) {
    final total = parts.fold(0, (n, p) => n + p.records.length);
    final out = Float32List(total);
    var at = 0;
    for (final p in parts) {
      out.setAll(at, p.records);
      at += p.records.length;
    }
    return SimResult(parts.fold(0, (n, p) => n + p.launched), out);
  }
}

/// Splits the work over [workers] isolates. The result is independent of the
/// worker count, apart from record order.
Future<SimResult> simulateParallel(
  SimParams params,
  int photons, {
  int seed = 1,
  required int workers,
}) async {
  final per = photons ~/ workers;
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      _spawn(params, w == workers - 1 ? photons - per * w : per, seed, per * w),
  ]);
  return SimResult.merge(parts);
}

Future<SimResult> _spawn(SimParams p, int n, int seed, int first) =>
    Isolate.run(() => simulate(p, n, seed: seed, firstPhoton: first));

/// Reference implementation. The Metal kernel follows it step by step.
///
/// If [trail] is given it receives x, y, z of every vertex of every photon,
/// for drawing; use it with small photon counts only.
SimResult simulate(
  SimParams params,
  int photons, {
  int seed = 1,
  int firstPhoton = 0,
  List<List<double>>? trail,
}) {
  final records = <double>[];
  final finger = params is FingerParams ? _FingerScene(params) : null;
  final slab = params is SlabParams ? params : null;
  final g = params.g;
  final n = params.refractiveIndex;
  final path = Float64List(regionCount);

  for (var i = 0; i < photons; i++) {
    final rng = PhotonRng(seed, firstPhoton + i);
    double x = 0, y = 0, z = 0, dx = 0, dy = 0, dz = 1;
    var region = 0;
    if (finger != null) {
      final a = finger.p.ledAngle;
      final nx = -math.cos(a), ny = -math.sin(a);
      x = -nx * finger.p.geometry.radius;
      y = -ny * finger.p.geometry.radius;
      // Lambertian emitter in air, refracted into the tissue.
      final sin = math.sqrt(rng.next()) / n;
      final cos = math.sqrt(1 - sin * sin);
      final phi = 2 * math.pi * rng.next();
      final tx = -ny, ty = nx;
      dx = nx * cos + tx * sin * math.cos(phi);
      dy = ny * cos + ty * sin * math.cos(phi);
      dz = sin * math.sin(phi);
      x += nx * _nudge;
      y += ny * _nudge;
      region = finger.p.geometry.regionAt(x, y).index;
    }
    path.fillRange(0, regionCount, 0);
    var total = 0.0, depth = 0.0;
    var tau = -math.log(rng.next());
    final points = trail == null ? null : <double>[x, y, z];

    for (var step = 0; step < params.maxSteps; step++) {
      final mus = finger != null
          ? finger.p.scattering[region]
          : slab!.scattering;
      final sScatter = tau / mus;

      // Distance to the nearest boundary along the ray.
      var sWall = double.infinity;
      if (finger != null) {
        sWall = finger.distance(x, y, dx, dy);
      } else {
        if (dz < 0) sWall = -z / dz;
        if (dz > 0 && slab!.thickness.isFinite) {
          sWall = (slab.thickness - z) / dz;
        }
      }

      final hit = sWall < sScatter;
      final s = hit ? sWall : sScatter;
      x += dx * s;
      y += dy * s;
      z += dz * s;
      path[region] += s;
      total += s;
      points?.addAll([x, y, z]);
      if (finger != null) {
        depth = math.max(
          depth,
          finger.p.geometry.radius - math.sqrt(x * x + y * y),
        );
      } else {
        depth = math.max(depth, z);
      }
      if (total > params.maxPath) break;

      if (!hit) {
        // Henyey–Greenstein scattering.
        final xi = rng.next();
        final double cosT;
        if (g == 0) {
          cosT = 2 * xi - 1;
        } else {
          final k = (1 - g * g) / (1 - g + 2 * g * xi);
          cosT = ((1 + g * g - k * k) / (2 * g)).clamp(-1.0, 1.0);
        }
        final sinT = math.sqrt(1 - cosT * cosT);
        final phi = 2 * math.pi * rng.next();
        final cp = math.cos(phi), sp = math.sin(phi);
        final double ux, uy, uz;
        if (dz.abs() > 0.99999) {
          ux = sinT * cp;
          uy = sinT * sp;
          uz = dz > 0 ? cosT : -cosT;
        } else {
          final den = math.sqrt(1 - dz * dz);
          ux = sinT * (dx * dz * cp - dy * sp) / den + dx * cosT;
          uy = sinT * (dy * dz * cp + dx * sp) / den + dy * cosT;
          uz = -sinT * cp * den + dz * cosT;
        }
        final len = math.sqrt(ux * ux + uy * uy + uz * uz);
        dx = ux / len;
        dy = uy / len;
        dz = uz / len;
        tau = -math.log(rng.next());
        continue;
      }

      tau -= s * mus;
      var outer = false;
      double nx = 0, ny = 0, nz = 0;
      if (finger != null) {
        final r = math.sqrt(x * x + y * y);
        final radius = finger.p.geometry.radius;
        if (r > radius - 10 * _nudge && x * dx + y * dy > 0) {
          outer = true;
          nx = x / r;
          ny = y / r;
        }
      } else {
        outer = true;
        nz = dz < 0 ? -1 : 1;
      }

      if (outer) {
        final cosI = (dx * nx + dy * ny + dz * nz).clamp(0.0, 1.0);
        if (rng.next() >= _fresnel(cosI, n)) {
          // Escaped.
          if (finger == null) {
            records.addAll([...path, depth, nz < 0 ? 0 : 1, 0]);
          } else if ((z - finger.p.detectorOffset).abs() <=
              finger.p.detectorLength / 2) {
            records.addAll([...path, depth, math.atan2(y, x), z]);
          }
          break;
        }
        final d = 2 * (dx * nx + dy * ny + dz * nz);
        dx -= d * nx;
        dy -= d * ny;
        dz -= d * nz;
      }
      x += dx * _nudge;
      y += dy * _nudge;
      z += dz * _nudge;
      if (finger != null) region = finger.p.geometry.regionAt(x, y).index;
    }
    if (points != null) trail!.add(points);
  }
  return SimResult(photons, Float32List.fromList(records));
}

const double _nudge = 2e-5;

/// Unpolarised Fresnel reflectance for light leaving a medium of relative
/// index [n] at incidence cosine [cosI].
double _fresnel(double cosI, double n) {
  if (n == 1) return 0;
  final sinT2 = n * n * (1 - cosI * cosI);
  if (sinT2 >= 1) return 1;
  final cosT = math.sqrt(1 - sinT2);
  final rs = (n * cosI - cosT) / (n * cosI + cosT);
  final rp = (cosI - n * cosT) / (cosI + n * cosT);
  return (rs * rs + rp * rp) / 2;
}

class _FingerScene {
  _FingerScene(this.p)
    : circles = [
        Circle(0, 0, p.geometry.radius),
        Circle(0, 0, p.geometry.epidermisInner),
        Circle(0, 0, p.geometry.dermisInner),
        p.geometry.bone,
        ...p.geometry.arteries,
      ];

  final FingerParams p;
  final List<Circle> circles;

  /// Distance to the nearest cylinder wall ahead of the ray.
  double distance(double x, double y, double dx, double dy) {
    final a = dx * dx + dy * dy;
    var best = double.infinity;
    if (a < 1e-12) return best;
    for (final c in circles) {
      final ox = x - c.x, oy = y - c.y;
      final b = ox * dx + oy * dy;
      final disc = b * b - a * (ox * ox + oy * oy - c.r * c.r);
      if (disc <= 0) continue;
      final root = math.sqrt(disc);
      var t = (-b - root) / a;
      if (t <= 1e-6) t = (-b + root) / a;
      if (t > 1e-6 && t < best) best = t;
    }
    return best;
  }
}
