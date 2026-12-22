import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hemotrace/hemotrace.dart';

import 'tracer.dart';

/// Free placement, or the optics of HeyPCB's Aura Ring as laid out on its
/// board.
enum Design { free, aura }

/// The state of the bench: where the LED and photodiodes are, whose finger it
/// is, and the photons traced so far.
///
/// Moving the LED or changing colour traces again. Everything else (skin tone,
/// oxygen, photodiode position) is recomputed from the stored paths.
class Lab extends ChangeNotifier {
  Lab(this.tracer) {
    _retrace();
  }

  final Tracer tracer;
  static const geometry = FingerGeometry();

  /// Closest a photodiode centre can sit to the LED centre, radians: half of
  /// the 2.0 mm LED plus half of the 2.6 mm photodiode.
  static const minSeparation = 2.3 / 9.45;

  Wavelength _wavelength = Wavelength.green;
  Wavelength get wavelength => _wavelength;

  double _ledAngle = 0;
  double get ledAngle => _ledAngle;

  List<double> detectors = [0.42, -0.42];
  int _selected = 0;
  int get selected => _selected;

  Design _design = Design.free;
  Design get design => _design;
  bool get isAura => _design == Design.aura;

  /// Which of the Aura's two LEDs is lit.
  int _led = 0;
  int get led => _led;

  /// The free design as it was left.
  (double, List<double>)? _saved;

  /// Photodiode size around the finger, mm.
  double get detectorWidth => isAura ? SensorLayout.auraPhotodiodeWidth : 2.6;

  ExitWindow windowOf(int i) =>
      ExitWindow.photodiode(detectors[i], width: detectorWidth);

  /// Every photodiode's signal, for the Aura table. A null entry has too few
  /// photons to mean anything.
  List<PpgSignal?> allSignals = const [];

  double _melanin = 0.05;
  double get melanin => _melanin;

  double _spo2 = 0.98;
  double get spo2 => _spo2;

  SimResult? _result;
  SimResult? get result => _result;

  List<List<double>> trails = const [];
  PpgSignal? signal;
  Sweep? curve;

  /// PI(red) / PI(infrared) at the selected photodiode.
  double? ratio;

  double photonsPerSecond = 0;
  bool get busy => _busy;
  bool _busy = false;
  String? error;

  int _generation = 0;

  // At most one trace and one path search run at a time. Requests that have
  // been overtaken by the time their turn comes are skipped, so dragging does
  // not pile up work on the GPU.
  Future<void> _traceQueue = Future.value();
  Future<void> _trailQueue = Future.value();
  bool _disposed = false;
  final Map<Wavelength, SimResult> _cache = {};
  (double, Design)? _cacheKey;

  FingerParams _params(Wavelength w) => FingerParams(
    scattering: scatteringFor(w),
    ledAngle: _ledAngle,
    detectorOffset: isAura ? SensorLayout.aura.photodiodes.first.axial : 0,
    detectorLength: isAura ? SensorLayout.auraPhotodiodeLength : 2.6,
    maxPath: 200,
  );

  Physiology get _body => Physiology(melanin: _melanin, spo2: _spo2);

  void setWavelength(Wavelength w) {
    if (w == _wavelength) return;
    _wavelength = w;
    _retrace();
  }

  void setDesign(Design d) {
    if (d == _design) return;
    _design = d;
    _selected = 0;
    signal = null;
    curve = null;
    ratio = null;
    trails = const [];
    allSignals = const [];
    if (d == Design.aura) {
      _saved = (_ledAngle, detectors);
      _placeAura(0);
      _selected = 1;
    } else {
      final (angle, pds) = _saved!;
      _ledAngle = angle;
      detectors = pds;
    }
    _retrace();
  }

  /// Lights the other LED without moving the ring.
  void setLed(int index) {
    if (!isAura || index == _led) return;
    final turn = _turn;
    _led = index;
    _placeAura(turn);
    _retrace();
  }

  /// How far the Aura ring is turned from LEDs-facing-the-palm, radians.
  double get _turn => _ledAngle - SensorLayout.aura.leds[_led].angle;

  void _placeAura(double turn) {
    _ledAngle = _wrap(turn + SensorLayout.aura.leds[_led].angle);
    detectors = [
      for (final pd in SensorLayout.aura.photodiodes) _wrap(turn + pd.angle),
    ];
  }

  void setLedAngle(double a) {
    if (isAura) {
      _placeAura(a - SensorLayout.aura.leds[_led].angle);
      _retrace();
      return;
    }
    _ledAngle = _wrap(a);
    // Dragging the LED pushes photodiodes out of its way.
    for (var i = 0; i < detectors.length; i++) {
      final from = _wrap(detectors[i] - _ledAngle);
      if (from.abs() < minSeparation - 1e-9) {
        detectors[i] = _wrap(
          _ledAngle + (from < 0 ? -minSeparation : minSeparation),
        );
      }
    }
    _retrace();
  }

  /// Turns the whole ring, LED and photodiodes together.
  void rotateRing(double delta) {
    if (isAura) {
      setLedAngle(_ledAngle + delta);
      return;
    }
    for (var i = 0; i < detectors.length; i++) {
      detectors[i] = _wrap(detectors[i] + delta);
    }
    setLedAngle(_ledAngle + delta);
  }

  /// Photodiodes are kept off the LED: dragging onto it stops at its edge.
  void setDetector(int index, double angle) {
    // The Aura's optics are soldered down: moving one turns the whole ring.
    if (isAura) {
      _selected = index;
      rotateRing(_wrap(angle - detectors[index]));
      return;
    }
    final from = _wrap(angle - _ledAngle);
    detectors[index] = from.abs() >= minSeparation
        ? _wrap(angle)
        : _wrap(_ledAngle + (from < 0 ? -minSeparation : minSeparation));
    _selected = index;
    _analyse();
  }

  void select(int index) {
    _selected = index;
    _analyse();
    unawaited(_updateTrails(_generation));
  }

  /// Call when a photodiode drag ends, to redraw its paths.
  void refreshTrails() => unawaited(_updateTrails(_generation));

  void setMelanin(double v) {
    _melanin = v;
    _analyse();
  }

  void setSpo2(double v) {
    _spo2 = v;
    _analyse();
  }

  void _retrace() {
    final generation = ++_generation;
    if (_cacheKey != (_ledAngle, _design)) {
      _cache.clear();
      _cacheKey = (_ledAngle, _design);
    }
    _busy = true;
    error = null;
    notifyListeners();
    unawaited(_updateTrails(generation));
    _traceQueue = _traceQueue.then((_) => _trace(generation));
  }

  Future<void> _trace(int generation) async {
    if (_stale(generation)) return;
    try {
      // The colour on screen first, then red and infrared for the ratio.
      for (final w in {_wavelength, Wavelength.red, Wavelength.infrared}) {
        await _accumulate(w, generation);
        if (_stale(generation)) return;
      }
      _busy = false;
      notifyListeners();
    } catch (e) {
      if (_stale(generation)) return;
      _busy = false;
      error = '$e';
      notifyListeners();
    }
  }

  Future<void> _accumulate(Wavelength w, int generation) async {
    var total = _cache[w];
    final params = _params(w);
    var round = (total?.launched ?? 0) ~/ tracer.batch;
    while ((total?.launched ?? 0) < tracer.target) {
      final watch = Stopwatch()..start();
      // A different seed per batch and colour keeps the streams apart.
      final part = await tracer.trace(
        params,
        tracer.batch,
        1 + w.index * 1000 + round++,
      );
      if (_stale(generation)) return;
      photonsPerSecond = part.launched / watch.elapsedMicroseconds * 1e6;
      total = total == null ? part : SimResult.merge([total, part]);
      _cache[w] = total;
      _analyse();
    }
    _analyse();
  }

  Future<void> _updateTrails(int generation) =>
      _trailQueue = _trailQueue.then((_) async {
        if (_stale(generation)) return;
        final window = windowOf(_selected);
        try {
          final found = await tracer.trails(_params(_wavelength), window);
          if (_stale(generation)) return;
          trails = found;
          notifyListeners();
        } catch (e) {
          if (_stale(generation)) return;
          error = '$e';
          notifyListeners();
        }
      });

  void _analyse() {
    final current = _cache[_wavelength];
    _result = current;
    if (current == null) {
      notifyListeners();
      return;
    }
    final body = _body;
    final dia = absorptionFor(_wavelength, body, systole: false);
    final sys = absorptionFor(_wavelength, body, systole: true);
    final window = windowOf(_selected);
    signal = ppgSignal(current, window, diastole: dia, systole: sys);
    if (isAura) {
      allSignals = [
        for (var i = 0; i < detectors.length; i++)
          _enough(ppgSignal(current, windowOf(i), diastole: dia, systole: sys)),
      ];
    } else {
      curve = sweep(current, diastole: dia, systole: sys);
    }
    ratio = _ratio(window, body);
    notifyListeners();
  }

  static PpgSignal? _enough(PpgSignal s) => s.diastole.photons < 100 ? null : s;

  double? _ratio(ExitWindow window, Physiology body) {
    double? index(Wavelength w) {
      final r = _cache[w];
      if (r == null) return null;
      final s = ppgSignal(
        r,
        window,
        diastole: absorptionFor(w, body, systole: false),
        systole: absorptionFor(w, body, systole: true),
      );
      // Too few photons would give a number that means nothing.
      return s.diastole.photons < 300 ? null : s.perfusionIndex;
    }

    final red = index(Wavelength.red), ir = index(Wavelength.infrared);
    if (red == null || ir == null || ir <= 0) return null;
    return red / ir;
  }

  bool _stale(int generation) => _disposed || generation != _generation;

  static double _wrap(double a) => math.atan2(math.sin(a), math.cos(a));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
