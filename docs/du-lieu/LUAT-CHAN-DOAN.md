# Bộ luật chẩn đoán (nạp vào CSDL bằng `sql/05_seed_luat.sql`)

> Sinh tự động bởi `tools/sinh-luat.ps1`; muốn sửa luật thì sửa trong file đó rồi chạy lại. Nạp vào CSDL bằng `sql/05_seed_luat.sql`.

## 1. Cách đọc

- **Quan hệ 'mã lỗi → nguyên nhân khả dĩ' lấy từ tài liệu kỹ thuật công khai** ghi ở mục 4 (truy cập 06/10/2026). Đây là nguồn thứ cấp trên mạng, **không phải SAE J1979/J2012** và không phải tài liệu của một hãng xe cụ thể. Mỗi luật ghi mã nguồn (S1, S2, S3) tương ứng ở cột *Nguồn*.
- **Điểm tin cậy do tác giả đặt**, không phải số đo thực nghiệm: nguyên nhân đứng đầu danh sách của nguồn lấy 0,45, thứ hai 0,30, thứ ba 0,20, từ thứ tư trở đi 0,15 đến 0,08. Luật có thêm điều kiện giá trị PID (so với mã lỗi một mình) được đặt cao hơn (0,60 đến 0,85) vì chứng cứ mạnh hơn. Điểm chỉ dùng để xếp hạng.
- **Ngưỡng PID** (ví dụ nhiệt độ nước từ 105 °C khi xe đứng yên) do tác giả chọn theo mô hình mô phỏng của ECU giả lập, **không phải thông số của hãng xe**. Hướng của dấu hiệu (ví dụ nhiệt độ tăng khi kẹt xe thì nghi quạt) có nguồn; con số cụ thể thì không.
- Một luật khớp khi **mọi** điều kiện của nó đúng (phép VÀ). Khi nhiều luật cùng ủng hộ một nguyên nhân, điểm được gộp theo công thức của MYCIN: c = c1 + c2 × (1 − c1).
- **Phạm vi:** bộ luật chỉ gồm 3 mã lỗi được phân tích sâu theo điều kiện vận hành (P0217, P0500, P0562), mỗi mã có bộ giám sát trong ECU mô phỏng. Danh mục 12 mã lỗi trong CSDL vẫn giữ để tra cứu mô tả.
- Các luật chỉ dùng 8 PID của đề tài (không có PID hiệu chỉnh nhiên liệu), nên một số cặp nguyên nhân chỉ phân biệt được yếu (ví dụ thiếu nước làm mát và van hằng nhiệt cùng gây P0217, chỉ có luật theo mã lỗi). Đây là giới hạn thật của hệ thống và được nêu trong báo cáo.

## 2. Nguyên nhân khả dĩ ($($nn.Count))

| Mã | Nguyên nhân | Gợi ý kiểm tra |
|---|---|---|
| N01 | Thiếu nước làm mát hoặc rò rỉ hệ thống làm mát | Kiểm tra mức nước khi động cơ nguội, tìm vết rò ở két nước, ống, nắp két; thử áp hệ thống làm mát. |
| N02 | Quạt làm mát không hoạt động | Kiểm tra lệnh điều khiển quạt, rơ-le, cầu chì, mô-tơ quạt; xem nhiệt độ có tăng khi cầm chừng hoặc kẹt xe không. |
| N03 | Van hằng nhiệt kẹt hoặc dòng nước làm mát bị hạn chế | Kiểm tra nhiệt độ hai đầu ống két, thử độ mở của van hằng nhiệt, kiểm tra dòng nước. |
| N04 | Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS) | Theo dõi PID tốc độ khi chạy thử: bằng 0 là mất tín hiệu, nhảy loạn là dây hoặc cảm biến chập chờn; kiểm tra cảm biến tốc độ bánh xe/hộp số, vòng răng, dây và liên lạc giữa mô-đun ABS và ECM. |
| N05 | Ắc quy yếu hoặc đầu cực, dây mát kém | Đo điện áp và thử tải ắc quy; làm sạch, siết chặt đầu cực và dây mát; kiểm tra rò điện ký sinh. |
| N06 | Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai) | Đo điện áp khi nổ máy (thường khoảng 13,5 đến 14,7 V), kiểm tra máy phát, bộ điều áp, dây đai và độ căng. |

## 3. Luật (9)

Ký hiệu điều kiện: `DTC P0217` là mã lỗi đang lưu; `PID 0x05 >= 105` là giá trị vật lý của PID (0x04 tải %, 0x05 nhiệt độ nước °C, 0x0C vòng tua, 0x0D tốc độ km/h, 0x0F nhiệt độ khí nạp °C, 0x10 MAF g/s, 0x11 bướm ga %, 0x42 điện áp V).

| Luật | Nguyên nhân | Điều kiện (VÀ) | Điểm | Cơ sở | Nguồn |
|---|---|---|---|---|---|
| R01 | N01 Thiếu nước làm mát hoặc rò rỉ hệ thống làm mát | DTC P0217 | 0,45 | Thiếu nước làm mát hoặc rò rỉ là nguyên nhân số 1 của P0217 | S1 |
| R02 | N02 Quạt làm mát không hoạt động | DTC P0217 | 0,30 | Hệ thống quạt làm mát là nguyên nhân số 2 của P0217 | S1 |
| R03 | N02 Quạt làm mát không hoạt động | DTC P0217; PID 0x05 >= 105; PID 0x0D < 10 | 0,60 | P0217 kèm nhiệt độ nước từ 105 °C trở lên khi xe đứng yên: nhiệt độ tăng ở cầm chừng/kẹt xe là dấu hiệu nghi quạt | S1 |
| R04 | N03 Van hằng nhiệt kẹt hoặc dòng nước làm mát bị hạn chế | DTC P0217 | 0,20 | Van hằng nhiệt/hạn chế dòng nước là nguyên nhân số 3 của P0217 | S1 |
| R05 | N04 Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS) | DTC P0500 | 0,60 | Cảm biến, dây dẫn hoặc liên lạc ABS-ECM là các nguyên nhân của P0500 | S2 |
| R06 | N04 Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS) | DTC P0500; PID 0x0D < 1; PID 0x11 > 40 | 0,85 | P0500 kèm tốc độ đọc 0 khi bướm ga trên 40 % (đang chạy): tín hiệu tốc độ bị mất | S2 |
| R07 | N05 Ắc quy yếu hoặc đầu cực, dây mát kém | DTC P0562 | 0,45 | Ắc quy yếu và đầu cực/dây mát kém là hai nguyên nhân đầu của P0562 | S3 |
| R08 | N06 Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai) | DTC P0562 | 0,30 | Máy phát, bộ điều áp, dây đai là nguyên nhân tiếp theo của P0562 | S3 |
| R09 | N06 Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai) | DTC P0562; PID 0x42 < 12,5; PID 0x0C > 1500 | 0,70 | P0562 kèm điện áp dưới 12,5 V khi động cơ đang chạy trên 1500 vòng/phút: hệ thống sạc không nâng được điện áp | S3 |

## 4. Nguồn (truy cập 06/10/2026)

- **S1** https://www.icarsoft-us.com/blogs/obd-ii-code/p0217 : P0217: nguyên nhân quá nhiệt theo thứ tự (thiếu nước/rò rỉ, quạt, van hằng nhiệt); nhiệt độ tăng khi kẹt xe/cầm chừng thì nghi quạt
- **S2** https://apextechnation.com/articles/p0500-vehicle-speed-sensor-code : P0500: cảm biến tốc độ xe, dây dẫn, liên lạc ABS; tốc độ đọc được bằng 0 khi xe đang chạy
- **S3** https://www.icarsoft-us.com/blogs/news/p0562-code : P0562: nguyên nhân điện áp thấp (ắc quy, đầu cực/dây mát, máy phát, bộ điều áp, dây đai)
- **W1** https://en.wikipedia.org/wiki/OBD-II_PIDs : Công thức các PID Mode 01 (0x04, 0x05, 0x0C, 0x0D, 0x0F, 0x10, 0x11, 0x42)

Các trang Advance Auto Parts, obd-codes.com, autobarn, engine-codes, go-parts, Edmunds chặn truy cập trực tiếp (HTTP 403) nên **không** dùng làm nguồn trích dẫn.

## 5. Ghi chú

1. Điểm tin cậy và ngưỡng PID của 9 luật ở mục 3 do tác giả đặt (xem mục 1).
2. Danh mục 12 mã lỗi (tra cứu mô tả) nằm ở docs/du-lieu/DOI-CHIEU-NGUON.md; bộ luật chỉ cho 3 mã.
3. Muốn đổi luật: sửa trong `sinh-luat.ps1`, chạy lại, nạp lại CSDL và chạy lại thực nghiệm (`thuc-nghiem/chay-thuc-nghiem.ps1`).
