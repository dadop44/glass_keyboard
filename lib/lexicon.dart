// Word lists, suggestions and next-word hints. Pure Dart.
import 'vi_engine.dart';

/// Common Vietnamese syllables / words, roughly by frequency.
const String _viWords = '''
là và của có không được một những người trong này cho các với để đã tôi bạn anh em chị ông bà cô chú mình chúng ta họ nó ai gì nào đâu sao thế vậy rồi đang sẽ vẫn còn cũng chỉ mới lại ra vào lên xuống đi đến về tới từ khi lúc ngày tháng năm giờ phút giây hôm nay mai qua sáng trưa chiều tối đêm tuần thứ hai ba bốn sáu bảy tám chín mười trăm nghìn ngàn triệu tỷ đầu cuối giữa trên dưới trước sau ngoài bên cạnh gần xa nhiều ít hơn nhất rất quá lắm khá hơi thật thực sự việc điều cái con chiếc quyển cuốn bài tờ cây quả trái
xin chào cảm ơn lỗi tạm biệt chúc mừng vui buồn yêu thương nhớ ghét giận sợ lo mệt đói khát ngủ ăn uống chơi làm học đọc viết nói nghe nhìn thấy biết hiểu nghĩ muốn cần phải nên thể giúp lấy mua bán gửi nhận đưa mang mở đóng tìm gặp hẹn chờ đợi chạy đứng ngồi nằm ở sống chết sinh lớn nhỏ to bé cao thấp dài ngắn nặng nhẹ nhanh chậm tốt xấu đẹp hay dở đúng sai khó dễ cũ trẻ già nóng lạnh mát ấm vâng dạ ạ nhé nha nhỉ à ừ ơi thôi đừng hãy ok oke haha hihi hehe
gia đình bố mẹ má trai gái vợ chồng bè thầy giáo viên học sinh sinh trường lớp công ty tiền lương nhà phòng cửa đường phố làng quê nước thành thủ đô việt nam hà nội sài gòn đà nẵng huế cần thơ hải phòng nha trang đà lạt vũng tàu phú quốc hội an
xe máy ô tô bay tàu điện thoại tính mạng tin nhắn thư ảnh phim nhạc sách báo cơm phở bún bánh mì thịt cá gà heo bò rau cà phê trà sữa bia rượu muối ngọt chua cay mặn đắng quần áo giày dép mũ túi bàn ghế giường tủ đèn quạt tivi
thời gian bây hiện tại tương lai quá khứ luôn thường thỉnh thoảng bao nhiêu mấy tại vì nếu thì mà nhưng hoặc cùng nhau ngay lập tức
kinh doanh thị trường tế chính phủ pháp luật xã văn hóa giáo dục sức khỏe bệnh viện bác sĩ thuốc đau mạnh yếu toàn nguy hiểm
thế giới quốc tổ chức hoạt động kiện chương trình dự án kế hoạch kết vấn đề câu hỏi trả lời ý kiến nghĩa lý nguyên nhân mục đích phương pháp cách thức
sân ga bến khách sạn hàng quán chợ siêu ngân mưa nắng gió bão trời mây sông biển núi rừng hoa lá cỏ
đỏ cam vàng xanh lục lam tím hồng nâu đen trắng xám xuân hạ thu đông
chưa thường chương trình hứa gửi giữ chữ sư tư nhưng mừng dưới trước sức tức ước ưu hừ
muốn thích cảm thấy giống khác cùng chung riêng tất cả mọi mỗi vài số lần lượt bằng theo như thành phần đầu tiên thứ nhất
bắt đầu kết thúc tiếp tục dừng thay đổi phát triển thành công thất bại cố gắng nỗ lực quan trọng cần thiết đặc biệt bình thường
hạnh phúc may mắn sức khỏe bình an thành đạt tốt lành mới vui vẻ
đây đó kia đấy ấy này nọ chỗ nơi hướng phía trái phải trong ngoài
hỏi đáp nhờ cảm kiếm thử xem coi cười khóc hát múa bơi leo nhảy bước đi
sớm muộn kịp lâu mãi mới vừa suốt luôn ngay thêm bớt hết xong
điện máy bảo hành tài khoản mật khẩu đăng nhập đăng ký tải xuống cập nhật cài đặt ứng dụng trang web
hôm qua ngày mai tuần sau tháng trước năm nay năm ngoái
ông bà nội ngoại cậu dì chú bác cô anh em họ con cháu
quá tuyệt vời hoàn hảo kinh khủng tệ chán thú vị hấp dẫn dễ thương xinh đáng yêu
''';

const String _enWords = '''
the be to of and a in that have I it for not on with he as you do at this but his by from they we say her she or an will my one all would there their what so up out if about who get which go me when make can like time no just him know take people into year your good some could them see other than then now look only come its over think also back after use two how our work first well way even new want because any these give day most us is are was were been has had did does am im dont cant wont thanks thank please hello hi hey yes okay ok sorry love home help need here where why very much more many going got let right great little should still such through between life being after before too both under never always something nothing everything someone anyone really maybe tomorrow today tonight morning night friend family mother father brother sister school work phone number name city country world water money food house room door car street
''';

const Map<String, List<String>> _nextVi = {
  'xin': ['chào', 'lỗi', 'cảm'],
  'cảm': ['ơn', 'thấy', 'giác'],
  'chúc': ['mừng', 'bạn', 'ngủ'],
  'tôi': ['là', 'không', 'muốn'],
  'mình': ['là', 'không', 'muốn'],
  'bạn': ['có', 'khỏe', 'là'],
  'anh': ['có', 'là', 'yêu'],
  'em': ['yêu', 'nhớ', 'là'],
  'không': ['biết', 'có', 'phải'],
  'rất': ['vui', 'tốt', 'đẹp'],
  'hôm': ['nay', 'qua', 'sau'],
  'ngày': ['mai', 'hôm', 'nay'],
  'một': ['số', 'lần', 'chút'],
  'tạm': ['biệt', 'thời', 'ổn'],
  'chào': ['bạn', 'buổi', 'mọi'],
  'buổi': ['sáng', 'chiều', 'tối'],
  'chúng': ['ta', 'tôi', 'mình'],
  'cái': ['này', 'gì', 'đó'],
  'đang': ['làm', 'ở', 'chờ'],
  'đã': ['được', 'có', 'làm'],
  'sẽ': ['được', 'có', 'làm'],
  'là': ['một', 'người', 'gì'],
  'có': ['thể', 'không', 'phải'],
  'được': ['rồi', 'không', 'nhé'],
  'ở': ['đâu', 'nhà', 'đây'],
  'đi': ['đâu', 'chơi', 'làm'],
  'về': ['nhà', 'đến', 'việc'],
  'cho': ['tôi', 'mình', 'em'],
  'của': ['bạn', 'tôi', 'mình'],
  'và': ['các', 'những', 'tôi'],
  'nhớ': ['bạn', 'anh', 'em'],
  'yêu': ['em', 'anh', 'bạn'],
  'thank': ['you', 'u', 'goodness'],
  'good': ['morning', 'night', 'luck'],
  'i': ['am', 'love', 'will'],
  'how': ['are', 'much', 'to'],
};

List<String> _parse(String s) {
  final seen = <String>{};
  final out = <String>[];
  for (final w in s.split(RegExp(r'\s+'))) {
    if (w.isEmpty) continue;
    if (seen.add(w)) out.add(w);
  }
  return out;
}

class Lexicon {
  Lexicon()
      : vi = _parse(_viWords),
        en = _parse(_enWords) {
    _viSkel = vi.map(stripVi).toList();
  }

  final List<String> vi;
  final List<String> en;
  late final List<String> _viSkel;

  static String _matchCase(String typed, String w) {
    if (typed.length > 1 && typed == typed.toUpperCase() && typed != typed.toLowerCase()) {
      return w.toUpperCase();
    }
    if (typed.isNotEmpty && typed[0] != typed[0].toLowerCase()) {
      return w[0].toUpperCase() + w.substring(1);
    }
    return w;
  }

  /// Completions for the word being typed. The typed word itself is NOT included.
  List<String> complete(String typed, {required bool viLang, Map<String, int> user = const {}, int max = 3}) {
    final t = typed.toLowerCase();
    if (t.isEmpty) return const [];
    final skel = stripVi(t);
    final marked = hasViMarks(t);
    final scored = <String, double>{};

    user.forEach((w, c) {
      if (w != t && w.startsWith(t)) scored[w] = -1000.0 - c;
    });

    final list = viLang ? vi : en;
    for (int i = 0; i < list.length; i++) {
      final w = list[i];
      if (w == t) continue;
      double? s;
      if (w.startsWith(t)) {
        s = i.toDouble();
      } else if (viLang && !marked && _viSkel[i].startsWith(skel) && skel.length >= 2) {
        s = 5000.0 + i;
      }
      if (s != null) {
        final old = scored[w];
        if (old == null || s < old) scored[w] = s;
      }
    }
    final keys = scored.keys.toList()..sort((a, b) => scored[a]!.compareTo(scored[b]!));
    return keys.take(max).map((w) => _matchCase(typed, w)).toList();
  }

  List<String> nextWords(String previous) => _nextVi[previous.toLowerCase()] ?? const [];
}
