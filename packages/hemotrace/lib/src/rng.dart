/// xoshiro128** seeded per photon, so results do not depend on how photons are
/// split across isolates or GPU threads. The Metal kernel uses the same scheme.
class PhotonRng {
  PhotonRng(int seed, int photon) {
    var x = (seed ^ ((photon * 0x9E3779B9) & _mask)) & _mask;
    int next() {
      x = (x + 0x9E3779B9) & _mask;
      var z = x;
      z = ((z ^ (z >> 16)) * 0x85EBCA6B) & _mask;
      z = ((z ^ (z >> 13)) * 0xC2B2AE35) & _mask;
      return z ^ (z >> 16);
    }

    _a = next();
    _b = next();
    _c = next();
    _d = next();
  }

  static const _mask = 0xFFFFFFFF;
  late int _a, _b, _c, _d;

  static int _rotl(int v, int k) => ((v << k) | (v >> (32 - k))) & _mask;

  int nextUint32() {
    final result = (_rotl((_b * 5) & _mask, 7) * 9) & _mask;
    final t = (_b << 9) & _mask;
    _c ^= _a;
    _d ^= _b;
    _b ^= _c;
    _a ^= _d;
    _c ^= t;
    _d = _rotl(_d, 11);
    return result;
  }

  /// Uniform in (0, 1), never exactly 0, so `log` is always finite.
  double next() => ((nextUint32() >> 8) + 0.5) / 16777216.0;
}
