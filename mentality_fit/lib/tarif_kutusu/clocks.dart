import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KitchenClock {
  final String label;
  int total, left;
  int? end;
  KitchenClock(this.label, this.total, this.left, this.end);
  bool get running => end != null;
  int get remaining => end == null
      ? left
      : math.max(
          0,
          ((end! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil(),
        );
  String get text =>
      '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}';
  Map<String, dynamic> toJson() => {
    'label': label,
    'total': total,
    'left': left,
    'end': end,
  };
}

class KitchenClocks extends ChangeNotifier {
  static const key = 'tarifkutusu.clocks.v1';
  final SharedPreferences? prefs;
  final entries = <String, KitchenClock>{};
  Timer? ticker;
  KitchenClocks([this.prefs]) {
    try {
      final raw = jsonDecode(prefs?.getString(key) ?? '{}') as Map;
      for (final e in raw.entries) {
        final v = e.value;
        entries[e.key] = KitchenClock(
          v['label'],
          v['total'],
          v['left'],
          v['end'],
        );
      }
    } catch (_) {
      entries.clear();
    }
    _schedule();
  }
  void _schedule() {
    if (entries.values.any((v) => v.running)) {
      ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => refresh());
    } else {
      ticker?.cancel();
      ticker = null;
    }
  }

  void refresh() {
    bool changed = false;
    for (final v in entries.values) {
      if (v.running && v.remaining == 0) {
        v.end = null;
        v.left = 0;
        changed = true;
      }
    }
    if (changed) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      _save();
    } else {
      notifyListeners();
    }
  }

  void _save() {
    _schedule();
    prefs?.setString(key, jsonEncode(entries));
    notifyListeners();
  }

  KitchenClock get(String id, String label, int minutes) =>
      entries[id] ?? KitchenClock(label, minutes * 60, minutes * 60, null);
  void toggle(String id, KitchenClock v) {
    if (v.running) {
      v.left = v.remaining;
      v.end = null;
    } else {
      if (v.left == 0) v.left = v.total;
      v.end = DateTime.now().millisecondsSinceEpoch + 1000 * v.left;
    }
    entries[id] = v;
    _save();
  }

  void adjust(String id, KitchenClock v, int delta) {
    final change = (v.remaining + delta).clamp(1, 86400) - v.remaining;
    v.total += change;
    if (v.running) {
      v.end = v.end! + 1000 * change;
    } else {
      v.left += change;
    }
    entries[id] = v;
    _save();
  }

  void remove(String id) {
    entries.remove(id);
    _save();
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }
}
