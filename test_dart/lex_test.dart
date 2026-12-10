import '../lib/lexicon.dart';
import '../lib/swipe.dart';

Map<String, Pt> qwerty(double u, double h) {
  const rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  final m = <String, Pt>{};
  for (int r = 0; r < rows.length; r++) {
    final off = r == 1 ? 0.5 : (r == 2 ? 1.5 : 0.0);
    for (int i = 0; i < rows[r].length; i++) {
      m[rows[r][i]] = Pt((off + i + 0.5) * u, (r + 0.5) * h);
    }
  }
  return m;
}

List<Pt> trace(String word, Map<String, Pt> c, {double noise = 0}) {
  final pts = <Pt>[];
  final letters = word.split('');
  for (int i = 0; i < letters.length - 1; i++) {
    final a = c[letters[i]]!, b = c[letters[i + 1]]!;
    for (int s = 0; s < 8; s++) {
      final t = s / 8;
      pts.add(Pt(a.x + (b.x - a.x) * t + noise * ((s * 7 % 5) - 2), a.y + (b.y - a.y) * t + noise * ((s * 3 % 5) - 2)));
    }
  }
  pts.add(c[letters.last]!);
  return pts;
}

void main() {
  final lex = Lexicon();
  print('vi words: ${lex.vi.length}, en words: ${lex.en.length}');
  print('complete "vi"   : ${lex.complete("vi", viLang: true)}');
  print('complete "viet" : ${lex.complete("viet", viLang: true)}');
  print('complete "việ"  : ${lex.complete("việ", viLang: true)}');
  print('complete "Xin"  : ${lex.complete("Xin", viLang: true)}');
  print('complete "th"   : ${lex.complete("th", viLang: false)}');
  print('next after xin  : ${lex.nextWords("xin")}');

  final c = qwerty(36, 50);
  final vi = SwipeDecoder(lex.vi);
  final en = SwipeDecoder(lex.en);
  for (final w in ['viet', 'nguoi', 'khong', 'duoc', 'chao', 'ban', 'toi', 'yeu', 'nhung']) {
    print('swipe vi $w -> ${vi.decode(trace(w, c, noise: 3), c, 36)}');
  }
  for (final w in ['hello', 'thanks', 'people', 'about']) {
    print('swipe en $w -> ${en.decode(trace(w, c, noise: 3), c, 36)}');
  }
}
