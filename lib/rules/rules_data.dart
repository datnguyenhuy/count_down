/// Nội dung luật chơi hiển thị trong menu trái.
class GameRule {
  const GameRule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.sections,
    this.note,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<RuleSection> sections;

  /// Ghi chú hiển thị nổi bật ở đầu trang (ví dụ: luật địa phương).
  final String? note;
}

class RuleSection {
  const RuleSection(this.title, this.items);

  final String title;
  final List<String> items;
}

const gameRules = <GameRule>[
  GameRule(
    id: '8ball',
    title: '8 bi',
    subtitle: 'Pool 8 bi – luật WPA',
    note:
        'Nhiều quán có luật riêng (ví dụ: bi 8 vào khi phá là thắng). '
        'Nên thống nhất trước khi chơi.',
    sections: [
      RuleSection('Chuẩn bị', [
        'Dùng bi cái và 15 bi: bi 1–7 là bi trơn, bi 9–15 là bi sọc.',
        'Xếp bi trong khung tam giác, bi 8 ở giữa hàng thứ ba.',
        'Hai góc cuối tam giác là một bi trơn và một bi sọc.',
      ]),
      RuleSection('Phá bi', [
        'Đặt bi cái trong khu vực sau vạch phá (đầu bàn).',
        'Cú phá hợp lệ khi có bi vào lỗ, hoặc ít nhất 4 bi chạm băng.',
        'Phá không hợp lệ: đối thủ chọn tự phá lại hoặc bắt người kia phá lại.',
        'Bi 8 vào khi phá không bị thua: người phá chọn đặt lại bi 8 rồi đánh tiếp, hoặc xếp lại và phá lại.',
        'Nếu bi 8 vào và lọt cả bi cái khi phá: đối thủ chọn đặt lại bi 8 và đánh với bi cái sau vạch phá, hoặc phá lại.',
      ]),
      RuleSection('Chọn nhóm bi', [
        'Sau cú phá, bàn ở trạng thái "mở" – chưa ai có nhóm.',
        'Người đầu tiên ăn hợp lệ một bi (theo bi đã gọi) sẽ nhận nhóm của bi đó (trơn hoặc sọc).',
      ]),
      RuleSection('Lượt đánh', [
        'Phải gọi bi và lỗ cho mỗi cú (trừ cú phá và cú quá rõ ràng).',
        'Ăn đúng bi đã gọi thuộc nhóm mình thì được đánh tiếp; không ăn thì đổi lượt.',
      ]),
      RuleSection('Lỗi (đối thủ được bi tự do – đặt bi cái bất kỳ đâu)', [
        'Bi cái rơi xuống lỗ hoặc văng khỏi bàn.',
        'Bi cái không chạm bi nào, hoặc chạm bi của nhóm đối phương trước.',
        'Sau va chạm không có bi nào vào lỗ và không có bi nào chạm băng.',
        'Làm bi mục tiêu văng khỏi bàn.',
        'Đánh khi bi còn đang lăn, cơ chạm bi cái hai lần, dùng tay/quần áo chạm bi.',
      ]),
      RuleSection('Thắng', [
        'Ăn hết bi nhóm mình, sau đó gọi và ăn hợp lệ bi 8.',
      ]),
      RuleSection('Thua ván ngay', [
        'Đưa bi 8 vào lỗ khi chưa ăn hết nhóm của mình.',
        'Ăn bi 8 nhưng phạm lỗi cùng cú đó (ví dụ lọt bi cái).',
        'Bi 8 vào lỗ khác với lỗ đã gọi.',
        'Làm bi 8 văng khỏi bàn.',
      ]),
    ],
  ),
  GameRule(
    id: '9ball',
    title: '9 bi',
    subtitle: 'Pool 9 bi – luật WPA',
    sections: [
      RuleSection('Chuẩn bị', [
        'Dùng bi cái và bi 1–9, xếp hình thoi.',
        'Bi 1 ở đỉnh (trên điểm đặt bi), bi 9 ở chính giữa.',
      ]),
      RuleSection('Nguyên tắc chính', [
        'Bi cái luôn phải chạm bi có số nhỏ nhất trên bàn trước tiên.',
        'Không cần gọi bi: bi nào vào lỗ sau một cú hợp lệ cũng được tính, và được đánh tiếp.',
      ]),
      RuleSection('Phá bi', [
        'Bi cái phải chạm bi 1 trước.',
        'Phải có bi vào lỗ, hoặc ít nhất 4 bi chạm băng; nếu không là lỗi.',
      ]),
      RuleSection('Push-out (đẩy bi)', [
        'Ngay sau cú phá, người đánh tiếp có thể báo "push-out".',
        'Khi push-out, bi cái không bắt buộc chạm bi hay chạm băng.',
        'Sau đó đối thủ chọn tự đánh tiếp, hoặc trả lượt lại cho người vừa push.',
      ]),
      RuleSection('Lỗi (đối thủ được bi tự do)', [
        'Lọt bi cái, bi cái văng khỏi bàn.',
        'Không chạm bi nhỏ nhất trước.',
        'Sau va chạm không có bi vào lỗ và không bi nào chạm băng.',
        'Bi mục tiêu văng khỏi bàn.',
        'Bi 9 vào lỗ trong cú phạm lỗi sẽ được đặt lại, không tính thắng.',
      ]),
      RuleSection('Thắng / thua', [
        'Thắng khi ăn hợp lệ bi 9 vào bất cứ lúc nào – kể cả khi phá hoặc ăn ké bằng bi khác.',
        'Phạm lỗi 3 lần liên tiếp thì thua ván (phải được nhắc sau lỗi thứ 2).',
      ]),
    ],
  ),
  GameRule(
    id: '10ball',
    title: '10 bi',
    subtitle: 'Pool 10 bi – luật WPA',
    sections: [
      RuleSection('Chuẩn bị', [
        'Dùng bi cái và bi 1–10, xếp tam giác.',
        'Bi 1 ở đỉnh, bi 10 ở giữa hàng thứ ba.',
      ]),
      RuleSection('Nguyên tắc chính', [
        'Bi cái phải chạm bi có số nhỏ nhất trên bàn trước tiên.',
        'Mọi cú (trừ cú phá) phải gọi bi và lỗ. Không cần báo cách ăn (băng, kết hợp…).',
        'Ăn đúng bi gọi vào đúng lỗ gọi thì được đánh tiếp.',
      ]),
      RuleSection('Bi vào không đúng gọi', [
        'Nếu bi gọi không vào, hoặc vào sai lỗ: hết lượt (không phải lỗi).',
        'Bi vào ngẫu nhiên không được lấy ra (trừ bi 10 được đặt lại).',
        'Đối thủ chọn tự đánh tiếp hoặc bắt người kia đánh tiếp từ vị trí hiện tại.',
      ]),
      RuleSection('Phá bi và push-out', [
        'Phá phải chạm bi 1 trước, có bi vào lỗ hoặc ít nhất 4 bi chạm băng.',
        'Bi 10 vào khi phá được đặt lại, không tính thắng.',
        'Ngay sau cú phá được phép push-out giống 9 bi.',
      ]),
      RuleSection('Lỗi (đối thủ được bi tự do)', [
        'Lọt bi cái, không chạm bi nhỏ nhất trước, không có bi chạm băng sau va chạm, bi văng khỏi bàn.',
      ]),
      RuleSection('Thắng / thua', [
        'Thắng khi ăn hợp lệ bi 10 đúng bi và lỗ đã gọi – có thể thắng sớm bằng cú kết hợp nếu đã gọi bi 10.',
        'Phạm lỗi 3 lần liên tiếp thì thua ván.',
      ]),
    ],
  ),
  GameRule(
    id: '369',
    title: 'Đánh đền 3-6-9',
    subtitle: 'Lối chơi phổ biến ở Việt Nam',
    note:
        'Đây là luật dân gian, mỗi quán/nhóm chơi một kiểu. Hãy thống nhất '
        'số phần của từng bi và cách đền trước khi chơi.',
    sections: [
      RuleSection('Chuẩn bị', [
        'Thường 3 người chơi (có thể 2–5 người), bốc thăm thứ tự đánh.',
        'Dùng bi 1–9 xếp hình thoi như 9 bi: bi 1 ở đỉnh, bi 9 ở giữa.',
        'Người chơi đánh lần lượt theo thứ tự cố định.',
      ]),
      RuleSection('Cách đánh', [
        'Bi cái phải chạm bi có số nhỏ nhất trên bàn trước (như 9 bi).',
        'Ăn bi hợp lệ thì được đánh tiếp, không ăn thì đến lượt người kế tiếp.',
        'Ván kết thúc khi bi 9 được ăn.',
      ]),
      RuleSection('Bi tính tiền', [
        'Chỉ bi 3, bi 6 và bi 9 được tính tiền.',
        'Người ăn hợp lệ bi tiền được mỗi người còn lại trả số phần tương ứng.',
        'Tỉ lệ hay gặp: bi 3 = 1 phần, bi 6 = 2 phần, bi 9 = 3 phần.',
        'Một số nơi tính: bi 3 = 1, bi 6 = 1, bi 9 = 2 phần.',
        'Ăn bi tiền bằng cú kết hợp/ăn ké hợp lệ vẫn được tính. Ăn bi 9 sớm là kết thúc ván.',
      ]),
      RuleSection('Phạm lỗi và "đền"', [
        'Lỗi: lọt bi cái, không chạm bi nhỏ nhất trước, bi văng khỏi bàn…',
        'Người kế tiếp được bi tự do (đặt bi cái bất kỳ đâu).',
        'Bi tiền vào lỗ trong cú phạm lỗi không được tính (thường được đặt lại).',
        'Nếu người được bi tự do ăn được bi tiền, người vừa phạm lỗi phải "đền": trả thay phần của tất cả những người còn lại.',
      ]),
      RuleSection('Ghi điểm trong app', [
        'Chọn thể thức "Đánh đền 3-6-9" và đơn vị (ví dụ x10k).',
        'Mỗi ván nhập số phần thắng (+) / thua (−) của từng người. Tổng một ván thường bằng 0.',
        'Để trống ô của một người, app sẽ tự điền số còn lại cho cân bằng.',
      ]),
    ],
  ),
  GameRule(
    id: 'carom3',
    title: 'Carom 3 băng',
    subtitle: 'Bàn không lỗ, 3 bi',
    sections: [
      RuleSection('Chuẩn bị', [
        'Bàn không lỗ, 3 bi: 2 bi cái (trắng và vàng) và 1 bi đỏ. Mỗi người dùng một bi cái.',
        'Khai cuộc: bi đỏ ở điểm cuối bàn, bi của đối thủ ở điểm đầu bàn, bi của người đánh đặt ngang hàng, cách bi đối thủ khoảng 15 cm.',
        'Cú khai cuộc phải chạm bi đỏ trước.',
      ]),
      RuleSection('Ghi điểm', [
        'Được 1 điểm khi bi cái chạm cả hai bi còn lại.',
        'Trước khi chạm bi thứ hai, bi cái phải chạm băng ít nhất 3 lần (các lần chạm băng có thể trước bi thứ nhất).',
        'Ghi điểm thì được đánh tiếp; không ghi điểm thì đổi lượt.',
      ]),
      RuleSection('Lỗi (mất lượt)', [
        'Đánh nhầm bi cái của đối thủ.',
        'Bi văng khỏi bàn.',
        'Đánh khi bi chưa dừng hẳn, cơ chạm bi hai lần, chạm tay/quần áo vào bi.',
        'Không có chân nào chạm đất khi đánh.',
      ]),
      RuleSection('Thắng', [
        'Người đạt đủ số điểm quy định trước (ví dụ 30 hoặc 40 điểm) là thắng.',
        'Điểm trung bình = tổng điểm ÷ số lượt cơ – dùng để đánh giá trình độ.',
      ]),
    ],
  ),
];

GameRule? ruleById(String id) {
  for (final r in gameRules) {
    if (r.id == id) return r;
  }
  return null;
}
