/// Metal Shading Language port of `simulate` in package:hemotrace. Keep the two
/// in step: the tests compare their results statistically.
const kernelSource = r'''
#include <metal_stdlib>
using namespace metal;

// Field order must match packParams in Dart. 4-byte members only.
struct Params {
  uint mode;          // 0 finger, 1 slab
  uint seed;
  uint firstPhoton;
  uint maxSteps;
  float nRel, maxPath, g;
  float mus[5];
  float radius, epidermisInner, dermisInner;
  float boneX, boneR;
  float artery[4];    // x1, y1, x2, y2
  float arteryR;
  float thickness;    // negative: semi-infinite
  float ledAngle;
  float detectorHalfLength, detectorOffset;
};

constant float NUDGE = 2e-5f;

struct Rng {
  uint a, b, c, d;

  static uint mix(thread uint &x) {
    x += 0x9E3779B9u;
    uint z = x;
    z = (z ^ (z >> 16)) * 0x85EBCA6Bu;
    z = (z ^ (z >> 13)) * 0xC2B2AE35u;
    return z ^ (z >> 16);
  }

  Rng(uint seed, uint photon) {
    uint x = seed ^ (photon * 0x9E3779B9u);
    a = mix(x); b = mix(x); c = mix(x); d = mix(x);
  }

  float next() {
    uint result = rotate(b * 5u, 7u) * 9u;
    uint t = b << 9;
    c ^= a; d ^= b; b ^= c; a ^= d; c ^= t;
    d = rotate(d, 11u);
    return (float(result >> 8) + 0.5f) / 16777216.0f;
  }
};

static bool inside(float2 p, float2 centre, float r) {
  return length_squared(p - centre) < r * r;
}

static uint regionAt(float2 p, constant Params &u) {
  if (inside(p, float2(u.artery[0], u.artery[1]), u.arteryR) ||
      inside(p, float2(u.artery[2], u.artery[3]), u.arteryR)) return 4;
  if (inside(p, float2(u.boneX, 0), u.boneR)) return 3;
  float r = length(p);
  if (r >= u.epidermisInner) return 0;
  if (r >= u.dermisInner) return 1;
  return 2;
}

static void wall(float2 p, float2 d, float a, float2 centre, float r,
                 thread float &best) {
  float2 o = p - centre;
  float b = dot(o, d);
  float disc = b * b - a * (dot(o, o) - r * r);
  if (disc <= 0) return;
  float root = sqrt(disc);
  float t = (-b - root) / a;
  if (t <= 1e-5f) t = (-b + root) / a;
  if (t > 1e-5f && t < best) best = t;
}

static float fresnel(float cosI, float n) {
  if (n == 1) return 0;
  float sinT2 = n * n * (1 - cosI * cosI);
  if (sinT2 >= 1) return 1;
  float cosT = sqrt(1 - sinT2);
  float rs = (n * cosI - cosT) / (n * cosI + cosT);
  float rp = (cosI - n * cosT) / (cosI + n * cosT);
  return (rs * rs + rp * rp) / 2;
}

kernel void trace(constant Params &u [[buffer(0)]],
                  device float *records [[buffer(1)]],
                  device atomic_uint *count [[buffer(2)]],
                  uint id [[thread_position_in_grid]]) {
  Rng rng(u.seed, u.firstPhoton + id);
  float3 p = float3(0), d = float3(0, 0, 1);
  uint region = 0;

  if (u.mode == 0) {
    float2 n = -float2(cos(u.ledAngle), sin(u.ledAngle));
    p.xy = -n * u.radius;
    float s = sqrt(rng.next()) / u.nRel;
    float c = sqrt(1 - s * s);
    float phi = 2 * M_PI_F * rng.next();
    float2 t = float2(-n.y, n.x);
    d = float3(n * c + t * s * cos(phi), s * sin(phi));
    p.xy += n * NUDGE;
    region = regionAt(p.xy, u);
  }

  float path[5] = {0, 0, 0, 0, 0};
  float total = 0, depth = 0;
  float tau = -log(rng.next());

  for (uint step = 0; step < u.maxSteps; step++) {
    float mus = u.mus[region];
    float sScatter = tau / mus;
    float sWall = 1e30f;
    if (u.mode == 0) {
      float a = dot(d.xy, d.xy);
      if (a >= 1e-12f) {
        wall(p.xy, d.xy, a, float2(0), u.radius, sWall);
        wall(p.xy, d.xy, a, float2(0), u.epidermisInner, sWall);
        wall(p.xy, d.xy, a, float2(0), u.dermisInner, sWall);
        wall(p.xy, d.xy, a, float2(u.boneX, 0), u.boneR, sWall);
        wall(p.xy, d.xy, a, float2(u.artery[0], u.artery[1]), u.arteryR, sWall);
        wall(p.xy, d.xy, a, float2(u.artery[2], u.artery[3]), u.arteryR, sWall);
      }
    } else {
      if (d.z < 0) sWall = -p.z / d.z;
      if (d.z > 0 && u.thickness >= 0) sWall = (u.thickness - p.z) / d.z;
    }

    bool hit = sWall < sScatter;
    float s = hit ? sWall : sScatter;
    p += d * s;
    path[region] += s;
    total += s;
    depth = max(depth, u.mode == 0 ? u.radius - length(p.xy) : p.z);
    if (total > u.maxPath) return;

    if (!hit) {
      float xi = rng.next();
      float cosT;
      if (u.g == 0) {
        cosT = 2 * xi - 1;
      } else {
        float k = (1 - u.g * u.g) / (1 - u.g + 2 * u.g * xi);
        cosT = clamp((1 + u.g * u.g - k * k) / (2 * u.g), -1.0f, 1.0f);
      }
      float sinT = sqrt(max(0.0f, 1 - cosT * cosT));
      float phi = 2 * M_PI_F * rng.next();
      float cp = cos(phi), sp = sin(phi);
      float3 v;
      if (fabs(d.z) > 0.99999f) {
        v = float3(sinT * cp, sinT * sp, d.z > 0 ? cosT : -cosT);
      } else {
        float den = sqrt(1 - d.z * d.z);
        v = float3(sinT * (d.x * d.z * cp - d.y * sp) / den + d.x * cosT,
                   sinT * (d.y * d.z * cp + d.x * sp) / den + d.y * cosT,
                   -sinT * cp * den + d.z * cosT);
      }
      d = normalize(v);
      tau = -log(rng.next());
      continue;
    }

    tau -= s * mus;
    bool outer = false;
    float3 normal = float3(0);
    if (u.mode == 0) {
      float r = length(p.xy);
      if (r > u.radius - 10 * NUDGE && dot(p.xy, d.xy) > 0) {
        outer = true;
        normal.xy = p.xy / r;
      }
    } else {
      outer = true;
      normal.z = d.z < 0 ? -1 : 1;
    }

    if (outer) {
      float cosI = clamp(dot(d, normal), 0.0f, 1.0f);
      if (rng.next() >= fresnel(cosI, u.nRel)) {
        if (u.mode == 1 || fabs(p.z - u.detectorOffset) <= u.detectorHalfLength) {
          uint slot = atomic_fetch_add_explicit(count, 1, memory_order_relaxed);
          device float *out = records + slot * 8;
          for (uint k = 0; k < 5; k++) out[k] = path[k];
          out[5] = depth;
          out[6] = u.mode == 1 ? (normal.z < 0 ? 0.0f : 1.0f) : atan2(p.y, p.x);
          out[7] = p.z;
        }
        return;
      }
      d -= 2 * dot(d, normal) * normal;
    }
    p += d * NUDGE;
    if (u.mode == 0) region = regionAt(p.xy, u);
  }
}
''';
