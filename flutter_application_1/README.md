# DevWorld Vocabulary

Ứng dụng Flutter học từ vựng tiếng Anh theo chủ đề. Người học làm quiz trắc nghiệm, theo dõi tiến độ từng từ bằng spaced repetition và tiếp tục xem từ vựng đã cache khi mất mạng.

## Yêu cầu môi trường

- Flutter 3.50.3 stable
- Dart 3.14.3 (constraint trong `pubspec.yaml`: `^3.14.3`)
- Android Studio/Android SDK hoặc Xcode để chạy trên thiết bị tương ứng

## Cài đặt và chạy ứng dụng

Từ thư mục dự án Flutter (`flutter_application_1`):

```bash
flutter pub get
flutter run
```

Ứng dụng thử tải JSON mới từ server khi mở. Nếu tải hoặc parse dữ liệu server thất bại, ứng dụng dùng cache hợp lệ gần nhất. Nếu chưa có cache hợp lệ, màn hình chủ đề hiển thị lỗi và nút thử lại.

## Chạy kiểm thử

```bash
flutter test
flutter analyze
```

Test dùng `MockClient`, SharedPreferences mock và ngày giả lập/cố định. Test không gọi API thật. Bộ test gồm data cleaning, quiz engine, scheduler, repository, provider và widget/tab navigation.

## Cấu trúc mã nguồn

```text
lib/
  app/              Theme và màu sắc
  data/
    datasources/    Đọc HTTP và SharedPreferences
    models/         Topic, word, question, vocabulary, word progress
    repositories/   Phối hợp remote/local và lưu tiến độ
    services/       Data cleaning, quiz engine, review scheduler
  providers/        Trạng thái chủ đề và quiz
  screens/          Trang chủ, quiz và ôn tập
  main.dart         Khởi tạo repository, provider và ứng dụng

test/
  data/             Test cleaner, engine, scheduler, repository, model storage
  providers/        Test quiz, topic list và trang ôn tập
  widget_test.dart  Test luồng giao diện và chuyển tab
```

## Vấn đề đã phát hiện và cách xử lý

Phần này ghi lại các trường hợp biên quan trọng và lý do xử lý. Đây cũng là các quyết định có thể trình bày khi giải thích thiết kế assignment.

| Vấn đề | Ảnh hưởng | Cách xử lý / quyết định |
| --- | --- | --- |
| JSON có ID rỗng/lặp hoặc ID/topicId có khoảng trắng ngoài | Tiến độ có thể gắn nhầm ID hoặc word không khớp topic sau khi kiểm tra | `VocabularyCleaner` trim ID và topicId trước khi kiểm tra, chuẩn hóa luôn các giá trị này trong model trả về, bỏ ID rỗng và chỉ giữ record đầu tiên hợp lệ cho mỗi ID. |
| Word hoặc meaning rỗng, topicId không có trong danh sách topic | Không thể hiển thị câu hỏi hợp lệ hoặc từ bị gắn vào topic không tồn tại | Cleaner bỏ record; topic hợp lệ được xác định từ danh sách topic trong cùng payload. |
| Word có khoảng trắng đầu/cuối, nhiều khoảng trắng liên tiếp hoặc khác casing | Một từ có thể bị hiểu nhầm là nhiều từ | Trim và gộp whitespace thành một dấu cách; phát hiện word trùng không phân biệt hoa thường trong cùng topic, nhưng giữ cách viết của record đầu tiên. |
| Nhiều word khác nhau có cùng meaning | Loại trùng theo meaning sẽ làm mất từ hợp lệ; quiz có thể có lựa chọn trùng | Cleaner vẫn giữ các word khác nhau. QuizEngine chuẩn hóa meaning khi dựng đáp án và chỉ tạo câu hỏi nếu có đủ bốn meaning khác nhau. |
| Thiếu `example` | Dữ liệu hợp lệ bị loại nếu coi example là bắt buộc | `example` là nullable và không ảnh hưởng điều kiện tạo câu hỏi. |
| Ít hơn bốn meaning khác nhau sau khi loại trùng | Không đủ một đáp án đúng và ba distractor khác nhau | QuizEngine bỏ qua target không đủ distractor. Quiz có thể ít hơn 10 câu hoặc rỗng; UI có trạng thái không đủ dữ liệu thay vì tạo câu hỏi sai. |
| Có nhiều nguồn distractor | Distractor topic khác có thể kém liên quan hơn | QuizEngine lấy meaning khác nhau trong cùng topic trước, sau đó mới lấy từ topic khác để đủ ba distractor. Thứ tự target có thể được truyền vào từ scheduler; trộn đáp án dùng Random có thể inject khi test. |
| Server offline, HTTP lỗi hoặc trả JSON hỏng | Lần mở app không có dữ liệu mới | Repository thử server trước, parse rồi mới cache. Nếu server không dùng được, repository parse cache gần nhất; không có cache hợp lệ thì trả lỗi để UI hiển thị retry. Lỗi ghi cache không làm mất payload server hợp lệ của phiên hiện tại. |
| Cache JSON và tiến độ cùng nằm local | Tải lại vocabulary có thể vô tình xóa tiến độ người học | Dùng key SharedPreferences riêng: repository vocabulary sở hữu cache JSON, progress repository sở hữu tiến độ. Server không nhận hoặc ghi tiến độ. |
| Word bị xóa khỏi JSON sau lần cập nhật | Xóa tiến độ có thể mất dữ liệu nếu word quay lại; giữ lại có thể làm sai thống kê hiện tại | Giữ record progress mồ côi an toàn; chỉ đếm/ôn các wordId còn trong vocabulary hiện tại. |
| Tiến độ ghi khi người dùng trả lời liên tiếp | Các lần ghi đồng thời có thể ghi đè lẫn nhau | `WordProgressRepository` tuần tự hóa thao tác ghi trong repository instance; dữ liệu lưu có wordId, box và ngày lịch. Lỗi ghi được bắt trong provider thay vì tạo unhandled async exception. UI quiz hiện chưa có thông báo rõ khi lưu tiến độ thất bại. |
| Ngày ôn qua giờ đổi ngày hoặc DST | Cộng 24 giờ có thể lệch ngày lịch trên thiết bị | Scheduler tạo ngày calendar-only rồi cộng số ngày theo box (1, 2, 4, 7, 14). Ngày nghiệp vụ được truyền vào scheduler để test không dựa vào đồng hồ thật. |
| Chọn từ ôn tập | Từ đã trả lời nhưng chưa đến lịch có thể chen vào quiz review; từ mới có thể bị bỏ quên | Tab Ôn tập liệt kê topic có từ mới hoặc từ đến hạn/quá hạn. Quiz lấy từ đến hạn/quá hạn trước (quá hạn lâu nhất đứng đầu), rồi mới tới từ chưa từng trả lời; từ chưa đến lịch không vào quiz. |
| “Đã học” có thể bị hiểu là chỉ cần làm quiz một lần | Box 1–3 đã có tiến độ nhưng chưa đạt định nghĩa assignment | Box 4–5 mới được tính là đã học. Vì vậy từ ở box 2 vẫn nằm trong nhóm chưa học theo chỉ số này; đây là quy ước của assignment, không phải trạng thái chưa lưu tiến độ. |
| Chỉ số tiến trình cần phân biệt trạng thái của từng từ | Nếu chỉ dùng learnedCount, từ box 1–3 và từ chưa từng làm quiz đều trông như nhau | Trang chủ đếm riêng: box 4–5 là “Đã học”, box 1–3 là “Đang học”, không có progress là “Chưa học”; tổng từ vựng tính từ danh sách hiện tại. |
| Tab Ôn tập có thể được triển khai như một route mới | Xuất hiện nút back và người dùng không thấy cùng thanh tab | Trang chủ và Ôn tập dùng state chọn tab ở màn hình gốc. Chuyển tab thay nội dung; nút Trang chủ chuyển lại nội dung chủ đề, không push route. |
| Kích thước card chủ đề trên viewport hẹp | Nội dung card có thể tràn chiều dọc | Grid dùng chiều cao card lớn hơn để chứa tiến độ và CTA; widget test kiểm tra các màn hình trạng thái chủ đề. |

Các test cho data cleaning, distractor, dữ liệu thiếu, lịch ngày giả lập, persistence, offline fallback và chuyển tab nằm trong `test/`. Những giới hạn chưa được xử lý thành tính năng được liệt kê ở phần “Còn thiếu” bên dưới.

## Các quyết định chính

- Tách trách nhiệm thành Data Source, Repository, Model và Service: Data Source chỉ truy cập nguồn dữ liệu; Repository phối hợp online/offline; `ReviewScheduler` tính lịch và thứ tự; `QuizEngine` chỉ tạo câu hỏi.
- Dùng SharedPreferences cho cache JSON và tiến độ vì quy mô assignment nhỏ, không thêm database/package lưu trữ.
- Ngày ôn tập được tính theo ngày lịch của thiết bị, không dùng thời lượng 24 giờ làm thay cho ngày lịch.
- Từ box 4–5 được tính là đã học. Quiz ôn tập chỉ chọn từ đến hạn/quá hạn, xếp từ quá hạn lâu nhất trước; từ mới chỉ được thêm khi tạo quiz học chủ đề theo scheduler.
- Tab Trang chủ và Ôn tập đổi nội dung tại cùng màn hình gốc, không đẩy trang ôn tập lên navigation stack.
- Các bài test truyền ngày cố định hoặc fake client để kết quả có thể lặp lại.

## Tính năng và phần còn thiếu

### Đã hoàn thành

- Danh sách chủ đề, tìm kiếm và tổng quan số từ đã học/đang học/chưa học.
- Quiz trắc nghiệm tối đa 10 câu, đáp án phân biệt và distractor ưu tiên cùng topic.
- Spaced repetition 5 box với khoảng cách 1, 2, 4, 7 và 14 ngày.
- Lưu tiến độ từng từ qua lần mở lại ứng dụng.
- Cache vocabulary offline và trang Ôn tập hiển thị tiến trình đã học/đang học/chưa học; danh sách quiz có từ mới và từ đến hạn/quá hạn.
- Unit test cho các nghiệp vụ chính và widget navigation.

### Còn thiếu

- Đồng bộ tiến độ giữa thiết bị/tài khoản.
- Giao diện lịch sử học và thống kê chi tiết theo thời gian.
- Phát âm từ tiếng Anh trong quiz bằng TTS tích hợp hệ điều hành (`flutter_tts`, ngôn ngữ `en-US`); không cần tải file âm thanh riêng. Khả năng phát âm/giọng cụ thể phụ thuộc engine và voice đã cài trên thiết bị.

## Thư viện

Package trực tiếp trong `pubspec.yaml`:

- Runtime: `material_ui`, `http`, `shared_preferences`, `provider`, `flutter_tts`, `cupertino_icons`
- Development: `flutter_test` (Flutter SDK), `flutter_lints`
- Test HTTP dùng `http/testing.dart` từ package `http`

## Thời gian thực hiện

Số giờ thực tế chưa được ghi nhận trong quá trình phát triển; README không tự ước lượng con số này.

## Công cụ và nguồn AI

OpenAI Codex được dùng hỗ trợ đọc cấu trúc dự án, triển khai, rà soát và viết test. Nội dung và kết quả được kiểm tra lại bằng `flutter test` và `flutter analyze`.
