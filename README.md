# Glass Keyboard — bàn phím kính lỏng tiếng Việt (Flutter, Android)

## Lấy file APK
**Cách A – GitHub (không cần cài gì):** đẩy thư mục này lên một repo GitHub (nhánh `main`) →
tab *Actions* → *Build APK* → tải `GlassKeyboard-apk` (chứa `GlassKeyboard.apk`).

**Cách B – máy tính:** cài Flutter + Android Studio (SDK) + JDK 17, rồi chạy

    bash tool/build_apk.sh      # -> dist/GlassKeyboard.apk

## Cài đặt trên điện thoại
Mở APK → mở app *Glass Keyboard* → **1 Bật bàn phím** → **2 Chọn làm bàn phím đang dùng**.

## Tính năng
- Giao diện hiện đại: phím bo tròn, dải gợi ý dạng viên thuốc, 5 màu nhấn, 3 mức độ mờ nền, 3 mức bo góc
- Dải gợi ý ẩn được: vuốt xuống để thu gọn, chạm/vuốt lên thanh nhỏ để hiện lại
- Phím tắt gõ nhanh (sdt → số điện thoại), gợi ý nội dung clipboard, từ điển cá nhân chỉnh sửa được
- Tab cài đặt chia 5 mục: Tổng quan · Gõ phím · Giao diện · Cử chỉ · Dữ liệu
- Gõ tiếng Việt Telex / VNI (đặt dấu cũ *hòa* hoặc mới *hoà*), hủy dấu bằng gõ lặp, English
- Gợi ý từ, học từ người dùng, gợi ý từ tiếp theo, vuốt để gõ (kể cả tiếng Việt)
- Emoji (gần đây + 9 nhóm), bảng chỉnh sửa (chọn tất cả/cắt/sao chép/dán/mũi tên), dán từ clipboard
- Vuốt phím cách để di chuyển con trỏ, vuốt trái phím xóa để xóa từng từ
- Chế độ một tay, hàng số, 3 mức chiều cao, giao diện tự động/tối/sáng
- Tối ưu cho điều hướng cử chỉ (vuốt) và 3 nút: tự chừa vùng thanh điều hướng, lề an toàn hai bên
- Không học từ trong ô mật khẩu; mật khẩu/email/URL/số dùng bố cục thuần

## Cấu trúc
- `lib/vi_engine.dart` bộ gõ Telex/VNI · `lib/lexicon.dart` từ điển · `lib/swipe.dart` giải mã vuốt
- `lib/keyboard.dart` giao diện bàn phím · `lib/setup_screen.dart` màn hình cài đặt
- `overlay/kotlin/*` dịch vụ bàn phím Android (InputMethodService)
- `test_dart/` kiểm thử bộ gõ: `dart run test_dart/engine_test.dart`
