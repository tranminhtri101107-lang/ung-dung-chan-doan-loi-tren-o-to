/* ============================================================
   Script 05: nap bo luat chan doan (NguyenNhan, Luat, DieuKienLuat).
   SINH TU DONG boi tools/sinh-luat.ps1 - KHONG SUA TAY, sua file do roi chay lai.
   Noi dung, nguon va uoc luong diem tin cay: docs/du-lieu/LUAT-CHAN-DOAN.md.
   Dung lai bo luat tu dau: xoa luat va nguyen nhan cu roi nap moi; chay lai nhieu lan khong loi.
   Nguyen nhan con duoc ket qua phan tich cu tham chieu thi khong xoa duoc: xoa lich su chan doan truoc.
   ============================================================ */

USE ChanDoanXe;
GO

-- Xoa bo luat cu (DieuKienLuat tu xoa theo Luat nho ON DELETE CASCADE)
DELETE FROM dbo.Luat;
DELETE FROM dbo.NguyenNhan WHERE MaNN NOT IN (SELECT MaNN FROM dbo.KetQuaPhanTich);
GO

-- Nguyen nhan
INSERT INTO dbo.NguyenNhan (TenNguyenNhan, GoiYKiemTra)
SELECT v.Ten, v.GoiY
FROM (VALUES
    (N'Thiếu nước làm mát hoặc rò rỉ hệ thống làm mát', N'Kiểm tra mức nước khi động cơ nguội, tìm vết rò ở két nước, ống, nắp két; thử áp hệ thống làm mát.'),
    (N'Quạt làm mát không hoạt động', N'Kiểm tra lệnh điều khiển quạt, rơ-le, cầu chì, mô-tơ quạt; xem nhiệt độ có tăng khi cầm chừng hoặc kẹt xe không.'),
    (N'Van hằng nhiệt kẹt hoặc dòng nước làm mát bị hạn chế', N'Kiểm tra nhiệt độ hai đầu ống két, thử độ mở của van hằng nhiệt, kiểm tra dòng nước.'),
    (N'Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS)', N'Theo dõi PID tốc độ khi chạy thử: bằng 0 là mất tín hiệu, nhảy loạn là dây hoặc cảm biến chập chờn; kiểm tra cảm biến tốc độ bánh xe/hộp số, vòng răng, dây và liên lạc giữa mô-đun ABS và ECM.'),
    (N'Ắc quy yếu hoặc đầu cực, dây mát kém', N'Đo điện áp và thử tải ắc quy; làm sạch, siết chặt đầu cực và dây mát; kiểm tra rò điện ký sinh.'),
    (N'Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai)', N'Đo điện áp khi nổ máy (thường khoảng 13,5 đến 14,7 V), kiểm tra máy phát, bộ điều áp, dây đai và độ căng.')
) AS v(Ten, GoiY)
WHERE NOT EXISTS (SELECT 1 FROM dbo.NguyenNhan n WHERE n.TenNguyenNhan = v.Ten);
GO

-- Luat (nhan dang bang cot MoTa, bat dau bang ma luat Rxx)
INSERT INTO dbo.Luat (MaNN, DiemTinCay, MoTa, Nguon)
SELECT n.MaNN, v.Diem, v.MoTa, v.Nguon
FROM (VALUES
    (N'Thiếu nước làm mát hoặc rò rỉ hệ thống làm mát', CAST(0.45 AS DECIMAL(4,3)), N'R01: Thiếu nước làm mát hoặc rò rỉ là nguyên nhân số 1 của P0217', N'S1 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Quạt làm mát không hoạt động', CAST(0.3 AS DECIMAL(4,3)), N'R02: Hệ thống quạt làm mát là nguyên nhân số 2 của P0217', N'S1 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Quạt làm mát không hoạt động', CAST(0.6 AS DECIMAL(4,3)), N'R03: P0217 kèm nhiệt độ nước từ 105 °C trở lên khi xe đứng yên: nhiệt độ tăng ở cầm chừng/kẹt xe là dấu hiệu nghi quạt', N'S1 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Van hằng nhiệt kẹt hoặc dòng nước làm mát bị hạn chế', CAST(0.2 AS DECIMAL(4,3)), N'R04: Van hằng nhiệt/hạn chế dòng nước là nguyên nhân số 3 của P0217', N'S1 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS)', CAST(0.6 AS DECIMAL(4,3)), N'R05: Cảm biến, dây dẫn hoặc liên lạc ABS-ECM là các nguyên nhân của P0500', N'S2 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS)', CAST(0.85 AS DECIMAL(4,3)), N'R06: P0500 kèm tốc độ đọc 0 khi bướm ga trên 40 % (đang chạy): tín hiệu tốc độ bị mất', N'S2 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Ắc quy yếu hoặc đầu cực, dây mát kém', CAST(0.45 AS DECIMAL(4,3)), N'R07: Ắc quy yếu và đầu cực/dây mát kém là hai nguyên nhân đầu của P0562', N'S3 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai)', CAST(0.3 AS DECIMAL(4,3)), N'R08: Máy phát, bộ điều áp, dây đai là nguyên nhân tiếp theo của P0562', N'S3 (docs/du-lieu/LUAT-CHAN-DOAN.md)'),
    (N'Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai)', CAST(0.7 AS DECIMAL(4,3)), N'R09: P0562 kèm điện áp dưới 12,5 V khi động cơ đang chạy trên 1500 vòng/phút: hệ thống sạc không nâng được điện áp', N'S3 (docs/du-lieu/LUAT-CHAN-DOAN.md)')
) AS v(Ten, Diem, MoTa, Nguon)
JOIN dbo.NguyenNhan n ON n.TenNguyenNhan = v.Ten
WHERE NOT EXISTS (SELECT 1 FROM dbo.Luat l WHERE l.MoTa = v.MoTa);
GO

-- Dieu kien cua tung luat (cac dieu kien cua mot luat ket hop bang AND)
INSERT INTO dbo.DieuKienLuat (MaLuat, Loai, MaDTC, MaPID, ToanTu, NguongGiaTri)
SELECT l.MaLuat, v.Loai, v.MaDTC, v.MaPID, v.ToanTu, v.Nguong
FROM (VALUES
    ('R01:', 'DTC', 'P0217', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R02:', 'DTC', 'P0217', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R03:', 'DTC', 'P0217', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R03:', 'PID', NULL, CAST(5 AS TINYINT), '>=', CAST(105 AS DECIMAL(12,4))),
    ('R03:', 'PID', NULL, CAST(13 AS TINYINT), '<', CAST(10 AS DECIMAL(12,4))),
    ('R04:', 'DTC', 'P0217', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R05:', 'DTC', 'P0500', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R06:', 'DTC', 'P0500', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R06:', 'PID', NULL, CAST(13 AS TINYINT), '<', CAST(1 AS DECIMAL(12,4))),
    ('R06:', 'PID', NULL, CAST(17 AS TINYINT), '>', CAST(40 AS DECIMAL(12,4))),
    ('R07:', 'DTC', 'P0562', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R08:', 'DTC', 'P0562', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R09:', 'DTC', 'P0562', CAST(NULL AS TINYINT), NULL, CAST(NULL AS DECIMAL(12,4))),
    ('R09:', 'PID', NULL, CAST(66 AS TINYINT), '<', CAST(12.5 AS DECIMAL(12,4))),
    ('R09:', 'PID', NULL, CAST(12 AS TINYINT), '>', CAST(1500 AS DECIMAL(12,4)))
) AS v(Ma, Loai, MaDTC, MaPID, ToanTu, Nguong)
JOIN dbo.Luat l ON l.MoTa LIKE v.Ma + N'%'
WHERE NOT EXISTS (SELECT 1 FROM dbo.DieuKienLuat d
                  WHERE d.MaLuat = l.MaLuat AND d.Loai = v.Loai
                    AND ISNULL(d.MaDTC, '') = ISNULL(v.MaDTC, '') AND ISNULL(CAST(d.MaPID AS INT), -1) = ISNULL(CAST(v.MaPID AS INT), -1)
                    AND ISNULL(d.ToanTu, '') = ISNULL(v.ToanTu, '') AND ISNULL(d.NguongGiaTri, -999999) = ISNULL(v.Nguong, -999999));
GO
