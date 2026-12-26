import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class TrailProgress {
  TrailProgress({
    required this.completed,
    required this.found,
    required this.hints,
    required this.adsRemoved,
    required this.timerEnabled,
  });

  final bool completed;
  final Set<String> found;
  final int hints;
  final bool adsRemoved;
  final bool timerEnabled;
}

class TrailProgressStore {
  Future<TrailProgress> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('trail.found');
    final found = raw == null
        ? <String>{}
        : (jsonDecode(raw) as List<dynamic>).cast<String>().toSet();
    return TrailProgress(
      completed: prefs.getBool('trail.completed') ?? false,
      found: found,
      hints: prefs.getInt('trail.hints') ?? 0,
      adsRemoved: prefs.getBool('trail.adsRemoved') ?? false,
      timerEnabled: prefs.getBool('trail.timer') ?? false,
    );
  }

  Future<void> saveFound(Set<String> found) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('trail.found', jsonEncode(found.toList()));
  }

  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('trail.completed', true);
    await prefs.remove('trail.found');
  }

  Future<void> clearFound() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('trail.found');
  }

  Future<void> setHints(int hints) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('trail.hints', hints);
  }

  Future<void> setAdsRemoved(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('trail.adsRemoved', value);
  }

  Future<void> setTimerEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('trail.timer', value);
  }
}
