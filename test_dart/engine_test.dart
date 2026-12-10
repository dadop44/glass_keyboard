import '../lib/vi_engine.dart';

String type(String keys, {ViMethod m = ViMethod.telex, bool old = true}) {
  final e = ViEngine(method: m, oldStyle: old);
  for (final k in keys.split('')) {
    e.feed(k);
  }
  return e.text;
}

int fails = 0;
void expectEq(String keys, String want, {ViMethod m = ViMethod.telex, bool old = true}) {
  final got = type(keys, m: m, old: old);
  if (got != want) {
    fails++;
    print('FAIL  ${m.name} "$keys": got "$got", want "$want"');
  }
}

void main() {
  // --- Telex
  expectEq('vieetj', 'việt');
  expectEq('Vieetj', 'Việt');
  expectEq('vieets', 'viết');
  expectEq('dduwowcj', 'được');
  expectEq('Dduwowcj', 'Được');
  expectEq('nguwowif', 'người');
  expectEq('hoaf', 'hòa');
  expectEq('hoaf', 'hoà', old: false);
  expectEq('thuyr', 'thủy');
  expectEq('thuyr', 'thuỷ', old: false);
  expectEq('toans', 'toán');
  expectEq('quas', 'quá');
  expectEq('giaf', 'già');
  expectEq('gif', 'gì');
  expectEq('giuwx', 'giữ');
  expectEq('muas', 'múa');
  expectEq('mias', 'mía');
  expectEq('chaof', 'chào');
  expectEq('khoong', 'không');
  expectEq('ddi', 'đi');
  expectEq('DDi', 'Đi');
  expectEq('aa', 'â');
  expectEq('aaa', 'aa');
  expectEq('ass', 'as');
  expectEq('ww', 'w');
  expectEq('w', 'ư');
  expectEq('tw', 'tư');
  expectEq('uw', 'ư');
  expectEq('ow', 'ơ');
  expectEq('aw', 'ă');
  expectEq('bieenr', 'biển');
  expectEq('tieengs', 'tiếng');
  expectEq('truwowngf', 'trường');
  expectEq('huowng', 'hương');
  expectEq('dduwowngf', 'đường');
  expectEq('luaatj', 'luật');
  expectEq('tuoori', 'tuổi');
  expectEq('nguyeenx', 'nguyễn');
  expectEq('quyeenf', 'quyền');
  expectEq('duocwj', 'dược');
  expectEq('xinf', 'xìn');
  expectEq('toi', 'toi');
  expectEq('tooi', 'tôi');
  expectEq('banj', 'bạn');
  expectEq('vaan', 'vân');
  expectEq('ddaats', 'đất');
  expectEq('nhaan', 'nhân');
  expectEq('yeeu', 'yêu');
  expectEq('yeeus', 'yếu');
  expectEq('khoes', 'khóe');
  expectEq('khoer', 'khỏe');
  expectEq('xoay', 'xoay');
  expectEq('xoays', 'xoáy');
  expectEq('loaif', 'loài');
  expectEq('hoanf', 'hoàn');
  expectEq('thuwowngf', 'thường');
  expectEq('muoons', 'muốn');
  expectEq('cuooi', 'cuôi');
  expectEq('cuoois', 'cuối');
  expectEq('thaay', 'thây');
  expectEq('ngoaif', 'ngoài');
  expectEq('Hoaf', 'Hòa');
  expectEq('HOAF', 'HÒA');
  expectEq('ddd', 'dd');
  expectEq('xes', 'xé');
  expectEq('sz', 'sz');
  expectEq('asz', 'a');
  expectEq('nghieepj', 'nghiệp');
  expectEq('uoow', 'uôw');
  // --- VNI
  expectEq('viet65', 'việt', m: ViMethod.vni);
  expectEq('d9i', 'đi', m: ViMethod.vni);
  expectEq('d9uoc75', 'được', m: ViMethod.vni);
  expectEq('to1', 'tó', m: ViMethod.vni);
  expectEq('to11', 'to1', m: ViMethod.vni);
  expectEq('a8', 'ă', m: ViMethod.vni);
  expectEq('a66', 'a6', m: ViMethod.vni);
  expectEq('Vie6t5', 'Việt', m: ViMethod.vni);
  expectEq('ngu7o7i2', 'người', m: ViMethod.vni);
  expectEq('hoa2', 'hòa', m: ViMethod.vni);

  // feed() return values
  final e = ViEngine();
  print('feed space -> ${e.feed(' ')} ; feed 1 (telex) -> ${e.feed('1')}');
  final v = ViEngine(method: ViMethod.vni);
  print('vni digit w/o vowel -> ${v.feed('1')}');
  // backspace
  final b = ViEngine();
  for (final k in 'vieetj'.split('')) {
    b.feed(k);
  }
  print('backspace: ${b.backspace()} / ${b.backspace()} / ${b.backspace()}');
  // appendComposed
  final c = ViEngine();
  c.feed('x');
  c.appendComposed('ấ');
  print('appendComposed: ${c.text}');
  print('strip: ${stripVi('Việt Nam đường')} hasMarks: ${hasViMarks('viet')} ${hasViMarks('việt')}');
  print(fails == 0 ? 'ALL OK' : '$fails FAILURES');
}
