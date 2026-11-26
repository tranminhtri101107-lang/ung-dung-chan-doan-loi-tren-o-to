# Kịch bản lỗi thực nghiệm (tiêm lỗi vào ECU mô phỏng)

Cập nhật 26/11/2026: thu gọn còn 3 lỗi được phân tích sâu theo điều kiện vận hành. Bảng kịch bản nằm trong `vm/ecu_engine.cpp` (hàm `scenarios()`); danh sách tên và nguyên nhân đúng (nhãn chuẩn) nằm trong `src/service/ScenarioCatalog.java`. Hai nơi phải khớp nhau.

## Cách tiêm lỗi
- Ứng dụng (hoặc chương trình thực nghiệm) gửi `INJECT k` tới Gateway qua TCP; Gateway gửi khung CAN `0x6F0` dữ liệu `[02 01 k]` (ngoài phạm vi OBD-II, chỉ dùng cho mô phỏng); ECU xóa mã lỗi đang lưu, đặt hỏng hóc của kịch bản k vào mô hình, rồi xác nhận bằng khung `0x6F8` dữ liệu `[03 01 k trạng_thái]` (0 = đã áp dụng, 1 = kịch bản không có). Gateway trả `RSP INJECT OK k` hoặc `ERR BAD_SCENARIO`.
- Bướm ga đặt tay (`THROTTLE t`) được giữ khi đổi kịch bản; `THROTTLE AUTO` trả về dao động theo khoảng của kịch bản.
- ECU **không ghi sẵn** mã lỗi: bộ giám sát ghi khi điều kiện vận hành phù hợp kéo dài đủ lâu (mục dưới). ECU khởi động ở trạng thái xe khỏe, chưa có mã lỗi.
- ECU cộng nhiễu ngẫu nhiên vào mọi PID, nên giá trị đọc được khác nhau giữa các lần chạy.

## Danh sách kịch bản

| Mã | Tên | Mã lỗi (bộ giám sát) | Hỏng hóc trong mô hình; bướm ga khi tự động | Nguyên nhân đúng (nhãn chuẩn) |
|---|---|---|---|---|
| 0 | Xe khỏe | không | không; 5-60 % | không có lỗi |
| 1 | Quạt làm mát hỏng | P0217 | quạt không chạy; 5-9 % (cầm chừng) | Quạt làm mát không hoạt động |
| 2 | Mất tín hiệu tốc độ xe | P0500 | tốc độ đọc luôn 0; 45-70 % (đang chạy) | Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS) |
| 3 | Máy phát hỏng | P0562 | máy phát không sạc, ắc quy xả dần từ 12,6 V; 22-50 % | Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai) |

## Bộ giám sát và điều kiện vận hành
ECU thật không ghi mã lỗi ngay khi hỏng: mỗi mã có một **bộ giám sát** chỉ chạy khi điều kiện vận hành phù hợp và lỗi phải kéo dài một khoảng thời gian. Người dùng giữ bàn đạp ga (lệnh `THROTTLE`) để thử lỗi ở các điều kiện khác nhau. Ngưỡng và hệ số do tác giả đặt cho mô phỏng; nguồn (S1, S2, S3 trong `docs/du-lieu/LUAT-CHAN-DOAN.md`) chỉ cho hướng của dấu hiệu. Thời gian được rút ngắn (vài chục giây thay vì vài phút) để demo.

| Mã | Điều kiện ghi | Cầm chừng (ga khoảng 8 %) | Ga 30 % / 60 % |
|---|---|---|---|
| P0500 | vòng tua > 1500, ga > 25 %, tốc độ đọc < 1 km/h suốt 3 s | không phát hiện được: xe đứng yên thì tốc độ 0 là bình thường | phát hiện sau khoảng 3 s |
| P0217 | nhiệt độ nước ≥ 110 °C suốt 2 s | quạt hỏng, không có gió: phát hiện sau khoảng 20 s | không có lỗi: gió lùa qua két khi xe chạy thay cho quạt |
| P0562 | động cơ nổ, điện áp < 12,0 V suốt 3 s | phát hiện, nhưng vòng tua < 1500 nên luật R09 không khớp: ắc quy xếp hạng 1 (sai) | phát hiện; vòng tua > 1500 mà điện áp vẫn thấp nên R09 khớp: máy phát xếp hạng 1 (đúng) |

Mô hình vật lý trong `Sim::step()`: nhiệt độ nước theo cân bằng nhiệt (nhiệt sinh ra theo tải; mất đi qua két nhờ quạt, bật từ 98 °C, tắt dưới 93 °C, và gió lùa tỉ lệ với tốc độ thật); điện áp 13,5 V lúc cầm chừng lên 14 V ở vòng tua cao khi máy phát tốt, máy phát hỏng thì chỉ còn ắc quy xả 0,05 V/s xuống tối thiểu 11 V. Đổi kịch bản coi như xe khác vào xưởng (nước 90 °C, ắc quy 12,6 V). Mode 04 xóa mã; lỗi còn thì bộ giám sát ghi lại sau đủ thời gian.

## Giới hạn phải nêu trong báo cáo (tính trung thực của thực nghiệm)
- Bộ luật và các kịch bản do **cùng một tác giả** soạn; độ chính xác đo được **chỉ chứng minh hệ thống chạy đúng như thiết kế** trong môi trường mô phỏng, không chứng minh khả năng chẩn đoán xe thật.
- Ngưỡng PID trong luật và hệ số của mô hình do tác giả chọn, không phải thông số của hãng xe.
- Bộ luật chỉ có cho 3 mã lỗi; danh mục 12 mã lỗi trong CSDL chỉ để tra cứu mô tả.
- Số đo thời gian là độ trễ phần mềm (TCP, Gateway, `vcan`), không phải độ trễ của bus CAN thật.
