// Swipe (glide) typing decoder. Pure Dart.
//
// Vietnamese words are matched on their key skeleton (diacritics stripped), so
// a swipe over v-i-e-t yields việt, viết, viện ... ranked by dictionary order.
import 'dart:math' as math;

import 'vi_engine.dart';

class Pt {
  const Pt(this.x, this.y);
  final double x;
  final double y;
  double dist(Pt o) => math.sqrt((x - o.x) * (x - o.x) + (y - o.y) * (y - o.y));
}

double pathLength(List<Pt> p) {
  double l = 0;
  for (int i = 1; i < p.length; i++) {
    l += p[i - 1].dist(p[i]);
  }
  return l;
}

List<Pt> resample(List<Pt> p, int n) {
  if (p.isEmpty) return const [];
  if (p.length == 1) return List.filled(n, p.first);
  final total = pathLength(p);
  if (total == 0) return List.filled(n, p.first);
  final step = total / (n - 1);
  final out = <Pt>[p.first];
  double acc = 0;
  for (int i = 1; i < p.length && out.length < n; i++) {
    double seg = p[i - 1].dist(p[i]);
    while (seg > 0 && acc + seg >= step && out.length < n) {
      final t = (step - acc) / seg;
      final q = Pt(p[i - 1].x + (p[i].x - p[i - 1].x) * t, p[i - 1].y + (p[i].y - p[i - 1].y) * t);
      out.add(q);
      p = List<Pt>.from(p)..[i - 1] = q;
      seg = q.dist(p[i]);
      acc = 0;
    }
    acc += seg;
  }
  while (out.length < n) {
    out.add(p.last);
  }
  return out;
}

class _Entry {
  _Entry(this.word, this.letters, this.rank);
  final String word;
  final String letters; // skeleton without consecutive duplicates
  final int rank;
}

class SwipeDecoder {
  SwipeDecoder(List<String> words) {
    for (int i = 0; i < words.length; i++) {
      final sk = stripVi(words[i]).replaceAll(RegExp(r'[^a-z]'), '');
      final sb = StringBuffer();
      String prev = '';
      for (final ch in sk.split('')) {
        if (ch != prev) sb.write(ch);
        prev = ch;
      }
      final letters = sb.toString();
      if (letters.length >= 2) _entries.add(_Entry(words[i], letters, i));
    }
  }

  final List<_Entry> _entries = [];

  /// [centers] maps 'a'..'z' to key centre points, [keyW] is a key's width.
  List<String> decode(List<Pt> path, Map<String, Pt> centers, double keyW, {int max = 3}) {
    if (path.length < 3 || pathLength(path) < keyW * 1.2) return const [];
    final sampled = resample(path, 32);
    final start = path.first;
    final end = path.last;
    final scored = <MapEntry<String, double>>[];

    for (final e in _entries) {
      final first = centers[e.letters[0]];
      final last = centers[e.letters[e.letters.length - 1]];
      if (first == null || last == null) continue;
      if (first.dist(start) > keyW * 1.8 || last.dist(end) > keyW * 1.8) continue;

      final tpl = <Pt>[];
      bool ok = true;
      for (final ch in e.letters.split('')) {
        final c = centers[ch];
        if (c == null) {
          ok = false;
          break;
        }
        tpl.add(c);
      }
      if (!ok) continue;
      final tplLen = pathLength(tpl);
      if (tplLen < keyW * 0.5) continue;
      final ts = resample(tpl, 32);
      double sum = 0;
      for (int i = 0; i < 32; i++) {
        sum += sampled[i].dist(ts[i]);
      }
      final avg = sum / 32 / keyW;
      final ratio = (pathLength(path) / tplLen - 1).abs();
      final score = (avg + ratio * 0.4) * (1 + e.rank / 4000);
      if (score < 1.5) scored.add(MapEntry(e.word, score));
    }
    scored.sort((a, b) => a.value.compareTo(b.value));
    return scored.take(max).map((e) => e.key).toList();
  }
}
