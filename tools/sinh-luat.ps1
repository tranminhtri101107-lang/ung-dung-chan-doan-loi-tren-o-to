# Sinh bo luat chan doan tu MOT nguon du lieu duy nhat (file nay), de tai lieu va CSDL luon khop nhau:
#   docs\du-lieu\LUAT-CHAN-DOAN.md   (tai lieu, ghi nguon tung luat)
#   sql\05_seed_luat.sql     (nap NguyenNhan, Luat, DieuKienLuat vao SQL Server, chay lai nhieu lan khong loi)
# Chay: powershell -File tools\sinh-luat.ps1 [-BaoCaoDir <thu muc bao cao>]  (co BaoCaoDir thi sinh them bang cho bao cao)
# QUY UOC: diem tin cay la DO TAC GIA DAT theo thu tu thuong gap ma nguon liet ke (hang 1 -> 0.45, hang 2 -> 0.30,
#          hang 3 -> 0.20, hang 4 tro di -> 0.15 den 0.08); luat co them dieu kien PID dung nguong do tac gia chon
#          theo mo hinh mo phong (khong phai thong so cua hang xe).
param([string]$BaoCaoDir)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$docs = Join-Path $root 'docs\du-lieu'
$sqlDir = Join-Path $root 'sql'
$ngayTruyCap = '06/10/2026'

# ---------------- Nguon ----------------
# Bo luat chi gom 3 ma loi duoc phan tich sau theo dieu kien van hanh: P0217, P0500, P0562
$nguon = [ordered]@{
    'S1'  = @('https://www.icarsoft-us.com/blogs/obd-ii-code/p0217', 'P0217: nguyên nhân quá nhiệt theo thứ tự (thiếu nước/rò rỉ, quạt, van hằng nhiệt); nhiệt độ tăng khi kẹt xe/cầm chừng thì nghi quạt')
    'S2'  = @('https://apextechnation.com/articles/p0500-vehicle-speed-sensor-code', 'P0500: cảm biến tốc độ xe, dây dẫn, liên lạc ABS; tốc độ đọc được bằng 0 khi xe đang chạy')
    'S3'  = @('https://www.icarsoft-us.com/blogs/news/p0562-code', 'P0562: nguyên nhân điện áp thấp (ắc quy, đầu cực/dây mát, máy phát, bộ điều áp, dây đai)')
    'W1'  = @('https://en.wikipedia.org/wiki/OBD-II_PIDs', 'Công thức các PID Mode 01 (0x04, 0x05, 0x0C, 0x0D, 0x0F, 0x10, 0x11, 0x42)')
}

# ---------------- Nguyen nhan ----------------
$nn = [ordered]@{
    'N01' = @('Thiếu nước làm mát hoặc rò rỉ hệ thống làm mát', 'Kiểm tra mức nước khi động cơ nguội, tìm vết rò ở két nước, ống, nắp két; thử áp hệ thống làm mát.')
    'N02' = @('Quạt làm mát không hoạt động', 'Kiểm tra lệnh điều khiển quạt, rơ-le, cầu chì, mô-tơ quạt; xem nhiệt độ có tăng khi cầm chừng hoặc kẹt xe không.')
    'N03' = @('Van hằng nhiệt kẹt hoặc dòng nước làm mát bị hạn chế', 'Kiểm tra nhiệt độ hai đầu ống két, thử độ mở của van hằng nhiệt, kiểm tra dòng nước.')
    'N04' = @('Mất tín hiệu tốc độ xe (cảm biến, dây dẫn hoặc liên lạc ABS)', 'Theo dõi PID tốc độ khi chạy thử: bằng 0 là mất tín hiệu, nhảy loạn là dây hoặc cảm biến chập chờn; kiểm tra cảm biến tốc độ bánh xe/hộp số, vòng răng, dây và liên lạc giữa mô-đun ABS và ECM.')
    'N05' = @('Ắc quy yếu hoặc đầu cực, dây mát kém', 'Đo điện áp và thử tải ắc quy; làm sạch, siết chặt đầu cực và dây mát; kiểm tra rò điện ký sinh.')
    'N06' = @('Hệ thống sạc hỏng (máy phát, bộ điều áp, dây đai)', 'Đo điện áp khi nổ máy (thường khoảng 13,5 đến 14,7 V), kiểm tra máy phát, bộ điều áp, dây đai và độ căng.')
}

# ---------------- Luat ----------------
# Dieu kien: 'D:P0217' = co ma loi; 'P:0x05>=105' = PID (hex) so sanh voi nguong (gia tri vat ly: %, C, vong/phut, km/h, V).
# Moi dong: ma luat, nguyen nhan, diem tin cay, danh sach dieu kien (AND), ghi chu co so, nguon
$luat = @(
    @('R01', 'N01', 0.45, @('D:P0217'),                                 'Thiếu nước làm mát hoặc rò rỉ là nguyên nhân số 1 của P0217',                    'S1'),
    @('R02', 'N02', 0.30, @('D:P0217'),                                 'Hệ thống quạt làm mát là nguyên nhân số 2 của P0217',                           'S1'),
    @('R03', 'N02', 0.60, @('D:P0217', 'P:0x05>=105', 'P:0x0D<10'),     'P0217 kèm nhiệt độ nước từ 105 °C trở lên khi xe đứng yên: nhiệt độ tăng ở cầm chừng/kẹt xe là dấu hiệu nghi quạt', 'S1'),
    @('R04', 'N03', 0.20, @('D:P0217'),                                 'Van hằng nhiệt/hạn chế dòng nước là nguyên nhân số 3 của P0217',                'S1'),
    @('R05', 'N04', 0.60, @('D:P0500'),                                 'Cảm biến, dây dẫn hoặc liên lạc ABS-ECM là các nguyên nhân của P0500',          'S2'),
    @('R06', 'N04', 0.85, @('D:P0500', 'P:0x0D<1', 'P:0x11>40'),        'P0500 kèm tốc độ đọc 0 khi bướm ga trên 40 % (đang chạy): tín hiệu tốc độ bị mất', 'S2'),
    @('R07', 'N05', 0.45, @('D:P0562'),                                 'Ắc quy yếu và đầu cực/dây mát kém là hai nguyên nhân đầu của P0562',             'S3'),
    @('R08', 'N06', 0.30, @('D:P0562'),                                 'Máy phát, bộ điều áp, dây đai là nguyên nhân tiếp theo của P0562',               'S3'),
    @('R09', 'N06', 0.70, @('D:P0562', 'P:0x42<12.5', 'P:0x0C>1500'),   'P0562 kèm điện áp dưới 12,5 V khi động cơ đang chạy trên 1500 vòng/phút: hệ thống sạc không nâng được điện áp', 'S3')
)

function Parse-Dk([string]$s) {
    if ($s.StartsWith('D:')) { return [pscustomobject]@{ Loai = 'DTC'; Dtc = $s.Substring(2); Pid = $null; Op = $null; Val = $null } }
    $m = [regex]::Match($s, '^P:0x([0-9A-Fa-f]{2})(<=|>=|<|>)(-?[0-9.]+)$')
    if (-not $m.Success) { throw "Dieu kien sai dinh dang: $s" }
    return [pscustomobject]@{ Loai = 'PID'; Dtc = $null; Pid = [Convert]::ToInt32($m.Groups[1].Value, 16); Op = $m.Groups[2].Value; Val = $m.Groups[3].Value }
}
function Esc([string]$s) { return $s.Replace("'", "''") }
function Vi([string]$s) { return $s.Replace('.', ',') }   # so thap phan kieu Viet cho van ban

# ---- kiem tra tinh nhat quan ----
foreach ($r in $luat) {
    if (-not $nn.Contains($r[1])) { throw "Luat $($r[0]) tham chieu nguyen nhan khong ton tai: $($r[1])" }
    foreach ($src in $r[5].Split(';')) { if (-not $nguon.Contains($src)) { throw "Luat $($r[0]) tham chieu nguon khong ton tai: $src" } }
    if ($r[2] -le 0 -or $r[2] -ge 1) { throw "Diem tin cay ngoai (0,1): $($r[0])" }
    if (-not ($r[3] | Where-Object { $_.StartsWith('D:') })) { throw "Luat $($r[0]) khong co dieu kien ma loi" }
}
$ids = $luat | ForEach-Object { $_[0] }
if (($ids | Select-Object -Unique).Count -ne $ids.Count) { throw 'Trung ma luat' }

# ---------------- Sinh SQL ----------------
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('/* ============================================================')
[void]$sb.AppendLine('   Script 05: nap bo luat chan doan (NguyenNhan, Luat, DieuKienLuat).')
[void]$sb.AppendLine('   SINH TU DONG boi tools/sinh-luat.ps1 - KHONG SUA TAY, sua file do roi chay lai.')
[void]$sb.AppendLine('   Noi dung, nguon va uoc luong diem tin cay: docs/du-lieu/LUAT-CHAN-DOAN.md.')
[void]$sb.AppendLine('   Dung lai bo luat tu dau: xoa luat va nguyen nhan cu roi nap moi; chay lai nhieu lan khong loi.')
[void]$sb.AppendLine('   Nguyen nhan con duoc ket qua phan tich cu tham chieu thi khong xoa duoc: xoa lich su chan doan truoc.')
[void]$sb.AppendLine('   ============================================================ */')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('USE ChanDoanXe;')
[void]$sb.AppendLine('GO')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('-- Xoa bo luat cu (DieuKienLuat tu xoa theo Luat nho ON DELETE CASCADE)')
[void]$sb.AppendLine('DELETE FROM dbo.Luat;')
[void]$sb.AppendLine('DELETE FROM dbo.NguyenNhan WHERE MaNN NOT IN (SELECT MaNN FROM dbo.KetQuaPhanTich);')
[void]$sb.AppendLine('GO')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('-- Nguyen nhan')
[void]$sb.AppendLine('INSERT INTO dbo.NguyenNhan (TenNguyenNhan, GoiYKiemTra)')
[void]$sb.AppendLine('SELECT v.Ten, v.GoiY')
[void]$sb.AppendLine('FROM (VALUES')
$rows = @(); foreach ($k in $nn.Keys) { $rows += "    (N'$(Esc $nn[$k][0])', N'$(Esc $nn[$k][1])')" }
[void]$sb.AppendLine(($rows -join ",`r`n"))
[void]$sb.AppendLine(') AS v(Ten, GoiY)')
[void]$sb.AppendLine('WHERE NOT EXISTS (SELECT 1 FROM dbo.NguyenNhan n WHERE n.TenNguyenNhan = v.Ten);')
[void]$sb.AppendLine('GO')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('-- Luat (nhan dang bang cot MoTa, bat dau bang ma luat Rxx)')
[void]$sb.AppendLine('INSERT INTO dbo.Luat (MaNN, DiemTinCay, MoTa, Nguon)')
[void]$sb.AppendLine('SELECT n.MaNN, v.Diem, v.MoTa, v.Nguon')
[void]$sb.AppendLine('FROM (VALUES')
$rows = @()
foreach ($r in $luat) {
    $mt = "$($r[0]): $($r[4])"
    if ($mt.Length -gt 300) { throw "MoTa luat $($r[0]) dai hon 300 ky tu" }
    $ng = "$($r[5]) (docs/du-lieu/LUAT-CHAN-DOAN.md)"
    $rows += "    (N'$(Esc $nn[$r[1]][0])', CAST($($r[2].ToString([Globalization.CultureInfo]::InvariantCulture)) AS DECIMAL(4,3)), N'$(Esc $mt)', N'$(Esc $ng)')"
}
[void]$sb.AppendLine(($rows -join ",`r`n"))
[void]$sb.AppendLine(') AS v(Ten, Diem, MoTa, Nguon)')
[void]$sb.AppendLine('JOIN dbo.NguyenNhan n ON n.TenNguyenNhan = v.Ten')
[void]$sb.AppendLine('WHERE NOT EXISTS (SELECT 1 FROM dbo.Luat l WHERE l.MoTa = v.MoTa);')
[void]$sb.AppendLine('GO')
[void]$sb.AppendLine('')
[void]$sb.AppendLine('-- Dieu kien cua tung luat (cac dieu kien cua mot luat ket hop bang AND)')
[void]$sb.AppendLine('INSERT INTO dbo.DieuKienLuat (MaLuat, Loai, MaDTC, MaPID, ToanTu, NguongGiaTri)')
[void]$sb.AppendLine('SELECT l.MaLuat, v.Loai, v.MaDTC, v.MaPID, v.ToanTu, v.Nguong')
[void]$sb.AppendLine('FROM (VALUES')
$rows = @()
foreach ($r in $luat) {
    foreach ($c in $r[3]) {
        $d = Parse-Dk $c
        $ma = if ($d.Dtc) { "'$($d.Dtc)'" } else { 'NULL' }
        $pidSql = if ($null -ne $d.Pid) { "CAST($($d.Pid) AS TINYINT)" } else { 'CAST(NULL AS TINYINT)' }
        $op = if ($d.Op) { "'$($d.Op)'" } else { 'NULL' }
        $val = if ($null -ne $d.Val) { "CAST($($d.Val) AS DECIMAL(12,4))" } else { 'CAST(NULL AS DECIMAL(12,4))' }
        $rows += "    ('$($r[0]):', '$($d.Loai)', $ma, $pidSql, $op, $val)"
    }
}
[void]$sb.AppendLine(($rows -join ",`r`n"))
[void]$sb.AppendLine(') AS v(Ma, Loai, MaDTC, MaPID, ToanTu, Nguong)')
[void]$sb.AppendLine('JOIN dbo.Luat l ON l.MoTa LIKE v.Ma + N''%''')
[void]$sb.AppendLine('WHERE NOT EXISTS (SELECT 1 FROM dbo.DieuKienLuat d')
[void]$sb.AppendLine('                  WHERE d.MaLuat = l.MaLuat AND d.Loai = v.Loai')
[void]$sb.AppendLine('                    AND ISNULL(d.MaDTC, '''') = ISNULL(v.MaDTC, '''') AND ISNULL(CAST(d.MaPID AS INT), -1) = ISNULL(CAST(v.MaPID AS INT), -1)')
[void]$sb.AppendLine('                    AND ISNULL(d.ToanTu, '''') = ISNULL(v.ToanTu, '''') AND ISNULL(d.NguongGiaTri, -999999) = ISNULL(v.Nguong, -999999));')
[void]$sb.AppendLine('GO')
$bom = New-Object Text.UTF8Encoding($true)
[IO.File]::WriteAllText((Join-Path $sqlDir '05_seed_luat.sql'), $sb.ToString(), $bom)

# ---------------- Sinh tai lieu ----------------
$md = New-Object System.Text.StringBuilder
[void]$md.AppendLine('# Bộ luật chẩn đoán (nạp vào CSDL bằng `sql/05_seed_luat.sql`)')
[void]$md.AppendLine('')
[void]$md.AppendLine('> Sinh tự động bởi `tools/sinh-luat.ps1`; muốn sửa luật thì sửa trong file đó rồi chạy lại. Nạp vào CSDL bằng `sql/05_seed_luat.sql`.')
[void]$md.AppendLine('')
[void]$md.AppendLine('## 1. Cách đọc')
[void]$md.AppendLine('')
[void]$md.AppendLine("- **Quan hệ 'mã lỗi → nguyên nhân khả dĩ' lấy từ tài liệu kỹ thuật công khai** ghi ở mục 4 (truy cập $ngayTruyCap). Đây là nguồn thứ cấp trên mạng, **không phải SAE J1979/J2012** và không phải tài liệu của một hãng xe cụ thể. Mỗi luật ghi mã nguồn (S1, S2, S3) tương ứng ở cột *Nguồn*.")
[void]$md.AppendLine('- **Điểm tin cậy do tác giả đặt**, không phải số đo thực nghiệm: nguyên nhân đứng đầu danh sách của nguồn lấy 0,45, thứ hai 0,30, thứ ba 0,20, từ thứ tư trở đi 0,15 đến 0,08. Luật có thêm điều kiện giá trị PID (so với mã lỗi một mình) được đặt cao hơn (0,60 đến 0,85) vì chứng cứ mạnh hơn. Điểm chỉ dùng để xếp hạng.')
[void]$md.AppendLine('- **Ngưỡng PID** (ví dụ nhiệt độ nước từ 105 °C khi xe đứng yên) do tác giả chọn theo mô hình mô phỏng của ECU giả lập, **không phải thông số của hãng xe**. Hướng của dấu hiệu (ví dụ nhiệt độ tăng khi kẹt xe thì nghi quạt) có nguồn; con số cụ thể thì không.')
[void]$md.AppendLine('- Một luật khớp khi **mọi** điều kiện của nó đúng (phép VÀ). Khi nhiều luật cùng ủng hộ một nguyên nhân, điểm được gộp theo công thức của MYCIN: c = c1 + c2 × (1 − c1).')
[void]$md.AppendLine('- **Phạm vi:** bộ luật chỉ gồm 3 mã lỗi được phân tích sâu theo điều kiện vận hành (P0217, P0500, P0562), mỗi mã có bộ giám sát trong ECU mô phỏng. Danh mục 12 mã lỗi trong CSDL vẫn giữ để tra cứu mô tả.')
[void]$md.AppendLine('- Các luật chỉ dùng 8 PID của đề tài (không có PID hiệu chỉnh nhiên liệu), nên một số cặp nguyên nhân chỉ phân biệt được yếu (ví dụ thiếu nước làm mát và van hằng nhiệt cùng gây P0217, chỉ có luật theo mã lỗi). Đây là giới hạn thật của hệ thống và được nêu trong báo cáo.')
[void]$md.AppendLine('')
[void]$md.AppendLine('## 2. Nguyên nhân khả dĩ ($($nn.Count))')
[void]$md.AppendLine('')
[void]$md.AppendLine('| Mã | Nguyên nhân | Gợi ý kiểm tra |')
[void]$md.AppendLine('|---|---|---|')
foreach ($k in $nn.Keys) { [void]$md.AppendLine("| $k | $($nn[$k][0]) | $($nn[$k][1]) |") }
[void]$md.AppendLine('')
[void]$md.AppendLine("## 3. Luật ($($luat.Count))")
[void]$md.AppendLine('')
[void]$md.AppendLine('Ký hiệu điều kiện: `DTC P0217` là mã lỗi đang lưu; `PID 0x05 >= 105` là giá trị vật lý của PID (0x04 tải %, 0x05 nhiệt độ nước °C, 0x0C vòng tua, 0x0D tốc độ km/h, 0x0F nhiệt độ khí nạp °C, 0x10 MAF g/s, 0x11 bướm ga %, 0x42 điện áp V).')
[void]$md.AppendLine('')
[void]$md.AppendLine('| Luật | Nguyên nhân | Điều kiện (VÀ) | Điểm | Cơ sở | Nguồn |')
[void]$md.AppendLine('|---|---|---|---|---|---|')
foreach ($r in $luat) {
    $dks = ($r[3] | ForEach-Object { $d = Parse-Dk $_; if ($d.Dtc) { "DTC $($d.Dtc)" } else { "PID 0x$('{0:X2}' -f $d.Pid) $($d.Op) $(Vi $d.Val)" } }) -join '; '
    [void]$md.AppendLine("| $($r[0]) | $($r[1]) $($nn[$r[1]][0]) | $dks | $(Vi $r[2].ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)) | $($r[4]) | $($r[5]) |")
}
[void]$md.AppendLine('')
[void]$md.AppendLine("## 4. Nguồn (truy cập $ngayTruyCap)")
[void]$md.AppendLine('')
foreach ($k in $nguon.Keys) { [void]$md.AppendLine("- **$k** $($nguon[$k][0]) : $($nguon[$k][1])") }
[void]$md.AppendLine('')
[void]$md.AppendLine('Các trang Advance Auto Parts, obd-codes.com, autobarn, engine-codes, go-parts, Edmunds chặn truy cập trực tiếp (HTTP 403) nên **không** dùng làm nguồn trích dẫn.')
[void]$md.AppendLine('')
[void]$md.AppendLine('## 5. Ghi chú')
[void]$md.AppendLine('')
[void]$md.AppendLine("1. Điểm tin cậy và ngưỡng PID của $($luat.Count) luật ở mục 3 do tác giả đặt (xem mục 1).")
[void]$md.AppendLine('2. Danh mục 12 mã lỗi (tra cứu mô tả) nằm ở docs/du-lieu/DOI-CHIEU-NGUON.md; bộ luật chỉ cho 3 mã.')
[void]$md.AppendLine('3. Muốn đổi luật: sửa trong `sinh-luat.ps1`, chạy lại, nạp lại CSDL và chạy lại thực nghiệm (`thuc-nghiem/chay-thuc-nghiem.ps1`).')
[IO.File]::WriteAllText((Join-Path $docs 'LUAT-CHAN-DOAN.md'), $md.ToString(), (New-Object Text.UTF8Encoding($false)))
"Da sinh $($luat.Count) luat, $($nn.Count) nguyen nhan."

# ---------------- Sinh doan van ban cho bao cao (noi-dung\phan-sinh) ----------------
$pidTen = @{ 4 = 'Tải động cơ'; 5 = 'Nhiệt độ nước'; 12 = 'Vòng tua'; 13 = 'Tốc độ xe'; 15 = 'Nhiệt độ khí nạp'; 16 = 'Lưu lượng MAF'; 17 = 'Bướm ga'; 66 = 'Điện áp' }
$pidDv = @{ 4 = '%'; 5 = '°C'; 12 = 'vòng/phút'; 13 = 'km/h'; 15 = '°C'; 16 = 'g/s'; 17 = '%'; 66 = 'V' }
$opVi = @{ '<' = '<'; '>' = '>'; '<=' = '≤'; '>=' = '≥' }
function DkVi([string]$c) {
    $d = Parse-Dk $c
    if ($d.Dtc) { return $d.Dtc }
    return "$($pidTen[[int]$d.Pid]) $($opVi[$d.Op]) $(Vi $d.Val) $($pidDv[[int]$d.Pid])"
}
if (-not $BaoCaoDir) { return }
$out2 = Join-Path $BaoCaoDir 'noi-dung\phan-sinh'
New-Item -ItemType Directory -Force $out2 | Out-Null
# Bang nguyen nhan: ma loi lien quan = cac ma loi xuat hien trong luat cua nguyen nhan
$b1 = New-Object System.Text.StringBuilder
[void]$b1.AppendLine('@bang nguyennhan | Các nguyên nhân khả dĩ trong cơ sở tri thức và mã lỗi liên quan | w=8,56,36 | size=10')
[void]$b1.AppendLine('| Mã | Nguyên nhân | Mã lỗi liên quan |')
foreach ($k in $nn.Keys) {
    $dtcs = $luat | Where-Object { $_[1] -eq $k } | ForEach-Object { $_[3] | Where-Object { $_.StartsWith('D:') } | ForEach-Object { $_.Substring(2) } } | Sort-Object -Unique
    [void]$b1.AppendLine("| $k | $($nn[$k][0]) | $($dtcs -join ', ') |")
}
[IO.File]::WriteAllText((Join-Path $out2 'bang-nguyen-nhan.md'), $b1.ToString(), (New-Object Text.UTF8Encoding($false)))
# Bang luat day du cho phu luc
$b2 = New-Object System.Text.StringBuilder
[void]$b2.AppendLine('@bang luat | Bộ luật chẩn đoán đầy đủ (các điều kiện của một luật kết hợp bằng VÀ) | w=7,31,36,8,18 | size=9')
[void]$b2.AppendLine('| Luật | Nguyên nhân | Điều kiện | Điểm | Nguồn |')
foreach ($r in $luat) {
    $dk = ($r[3] | ForEach-Object { DkVi $_ }) -join '; '
    [void]$b2.AppendLine("| $($r[0]) | $($r[1]) | $dk | $(Vi $r[2].ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)) | $($r[5].Replace(';', ', ')) |")
}
[IO.File]::WriteAllText((Join-Path $out2 'bang-luat.md'), $b2.ToString(), (New-Object Text.UTF8Encoding($false)))
# Danh sach nguon cho phu luc
$b3 = New-Object System.Text.StringBuilder
[void]$b3.AppendLine('@bang nguonluat | Nguồn của bộ luật chẩn đoán (truy cập ngày 06/10/2026) | w=8,50,42 | size=9')
[void]$b3.AppendLine('| Mã | Địa chỉ | Nội dung dùng |')
foreach ($k in $nguon.Keys) { [void]$b3.AppendLine("| $k | $($nguon[$k][0]) | $($nguon[$k][1].Replace('|', '/')) |") }
[IO.File]::WriteAllText((Join-Path $out2 'bang-nguon-luat.md'), $b3.ToString(), (New-Object Text.UTF8Encoding($false)))
"Da sinh doan van ban bao cao vao $out2"