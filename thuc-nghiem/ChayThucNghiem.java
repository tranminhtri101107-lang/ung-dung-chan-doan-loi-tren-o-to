import java.io.BufferedWriter;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.TreeSet;

import app.AppConfig;
import dao.Database;
import dao.RuleDao;
import model.Diagnosis;
import model.Dtc;
import model.Rule;
import model.RuleBase;
import service.GatewayDataSource;
import service.InferenceEngine;
import service.ScenarioCatalog;

/**
 * Chạy thực nghiệm trên ECU mô phỏng thật qua Gateway (docs/giao-thuc/KICH-BAN.md). Hai loại:
 *
 * 1. Theo kịch bản (mặc định): mỗi kịch bản lặp N lần theo thứ tự xáo trộn (hạt giống 42 để lặp lại được), mỗi lần:
 *    INJECT k -> chờ đến khi ECU có mã lỗi (tối đa 30 s; kịch bản ghi DTC bằng bộ giám sát cần thời gian)
 *    -> đọc DTC (đo khứ hồi REQ 03 -> RSP 03) -> chụp 8 PID -> chạy bộ suy luận -> ghi một dòng CSV.
 *
 * 2. Theo điều kiện vận hành (đối số thứ ba "dieu-kien"): 3 lỗi có bộ giám sát (kịch bản 5, 7, 8)
 *    x 3 mức bàn đạp ga (8 % cầm chừng, 30 %, 60 %) x N lần. Mỗi lần: giữ ga, chờ 3 s cho xe ổn định, INJECT,
 *    chờ tối đa 30 s xem ECU có ghi mã lỗi không, rồi phân tích ngay lúc đó.
 *
 * Cách chạy: xem chay-thuc-nghiem.ps1. Đối số: tệp CSV đầu ra, số lần (mặc định 30), [dieu-kien].
 */
public class ChayThucNghiem {

    static final long SETTLE_MS = 2500;  // chờ tối thiểu để ECU/Gateway cập nhật PID sau khi đổi kịch bản
    static final long MAX_WAIT_MS = 30000;  // chờ bộ giám sát ghi mã lỗi tối đa
    static final long POLL_MS = 500;
    static final int[] LOI_GIAM_SAT = { 5, 7, 8 };  // quạt làm mát, cảm biến tốc độ, máy phát
    static final int[] MUC_GA = { 8, 30, 60 };

    /** Đọc DTC mỗi 0,5 s đến khi có mã hoặc hết thời gian; trả thời gian từ lúc INJECT đến khi có mã (ms), -1 nếu không có. */
    static double choMaLoi(GatewayDataSource source, long batDau) throws Exception {
        Thread.sleep(SETTLE_MS);
        while (true) {
            if (!source.readDtcs().isEmpty()) {
                return (System.nanoTime() - batDau) / 1e6;
            }
            if ((System.nanoTime() - batDau) / 1e6 >= MAX_WAIT_MS) {
                return -1;
            }
            Thread.sleep(POLL_MS);
        }
    }

    /** Hạng (từ 1) của nguyên nhân đúng trong kết quả, 0 nếu không có. */
    static int rankOf(List<Diagnosis> result, String trueCause) {
        for (int i = 0; i < result.size(); i++) {
            if (result.get(i).cause().name().equals(trueCause)) {
                return i + 1;
            }
        }
        return 0;
    }

    static String csv(String s) {
        return "\"" + (s == null ? "" : s.replace("\"", "\"\"")) + "\"";
    }

    static String num(double v) {
        return String.format(Locale.ROOT, "%.4f", v);
    }

    public static void main(String[] args) throws Exception {
        File out = new File(args[0]);
        int n = args.length > 1 ? Integer.parseInt(args[1]) : 30;
        Locale.setDefault(Locale.ROOT);

        AppConfig config = new AppConfig();
        GatewayDataSource source = new GatewayDataSource(config.get("gateway.host", "192.168.35.128"),
                config.getInt("gateway.port", 5000));
        for (int i = 0; i < 50 && !source.isConnected(); i++) {
            Thread.sleep(100);
        }
        if (!source.isConnected()) {
            throw new IllegalStateException("Không nối được Gateway");
        }
        RuleBase base = new RuleDao(new Database()).load();
        InferenceEngine engine = new InferenceEngine(base);
        if (args.length > 2 && args[2].equals("dieu-kien")) {
            chayDieuKien(source, engine, out, n);
            return;
        }
        source.setThrottle(null);  // bướm ga tự dao động theo kịch bản
        // Đối chứng: chỉ dùng luật theo mã lỗi (bỏ mọi luật có điều kiện PID) để thấy dữ liệu sống đóng góp bao nhiêu
        List<Rule> dtcOnly = base.rules().stream()
                .filter(r -> r.conditions().stream().allMatch(c -> c.dtc() != null)).toList();
        InferenceEngine engineDtcOnly = new InferenceEngine(new RuleBase(base.causes(), dtcOnly));

        // Danh sách lượt chạy: mỗi kịch bản (kể cả xe khỏe) n lần, xáo trộn để tránh ảnh hưởng của kịch bản liền trước
        List<Integer> order = new ArrayList<>();
        for (ScenarioCatalog.Scenario s : ScenarioCatalog.ALL) {
            for (int i = 0; i < n; i++) {
                order.add(s.id());
            }
        }
        Collections.shuffle(order, new Random(42));

        out.getParentFile().mkdirs();
        try (BufferedWriter w = Files.newBufferedWriter(out.toPath(), StandardCharsets.UTF_8)) {
            w.write("run,scenario_id,scenario,true_cause,dtcs,n_dtc,top1,top1_score,rank_true,top1_ok,top3_ok,n_causes,"
                    + "rank_dtc_only,top1_dtc_only,top3_dtc_only,inject_ms,req03_ms,infer_us,thr,rpm,speed,coolant,iat,maf,volt,"
                    + "detect_ms\n");
            int run = 0;
            for (int id : order) {
                run++;
                ScenarioCatalog.Scenario s = ScenarioCatalog.ALL.get(id);
                long t0 = System.nanoTime();
                source.inject(id);
                double injectMs = (System.nanoTime() - t0) / 1e6;
                double detectMs = choMaLoi(source, t0);

                long t1 = System.nanoTime();
                List<Dtc> dtcs = source.readDtcs();
                double req03Ms = (System.nanoTime() - t1) / 1e6;
                Map<Integer, Double> pids = source.readPids();

                Set<String> codes = new TreeSet<>();
                dtcs.forEach(d -> codes.add(d.code()));
                long t2 = System.nanoTime();
                List<Diagnosis> result = engine.diagnose(codes, pids);
                double inferUs = (System.nanoTime() - t2) / 1e3;

                int rank = rankOf(result, s.trueCause());  // 0 = nguyên nhân đúng không có trong kết quả
                boolean top1 = rank == 1, top3 = rank >= 1 && rank <= 3;
                int rankD = rankOf(engineDtcOnly.diagnose(codes, pids), s.trueCause());
                boolean top1D = rankD == 1, top3D = rankD >= 1 && rankD <= 3;
                w.write(String.join(",", String.valueOf(run), String.valueOf(id), csv(s.name()), csv(s.trueCause()),
                        csv(String.join(" ", codes)), String.valueOf(codes.size()),
                        csv(result.isEmpty() ? "" : result.get(0).cause().name()),
                        result.isEmpty() ? "" : num(result.get(0).confidence()), String.valueOf(rank),
                        s.trueCause() == null ? "" : (top1 ? "1" : "0"), s.trueCause() == null ? "" : (top3 ? "1" : "0"),
                        String.valueOf(result.size()), String.valueOf(rankD),
                        s.trueCause() == null ? "" : (top1D ? "1" : "0"), s.trueCause() == null ? "" : (top3D ? "1" : "0"),
                        num(injectMs), num(req03Ms), num(inferUs),
                        num(pids.getOrDefault(0x11, Double.NaN)), num(pids.getOrDefault(0x0C, Double.NaN)),
                        num(pids.getOrDefault(0x0D, Double.NaN)), num(pids.getOrDefault(0x05, Double.NaN)),
                        num(pids.getOrDefault(0x0F, Double.NaN)), num(pids.getOrDefault(0x10, Double.NaN)),
                        num(pids.getOrDefault(0x42, Double.NaN)), detectMs < 0 ? "" : num(detectMs)) + "\n");
                w.flush();
                if (run % 20 == 0) {
                    System.out.println("Đã chạy " + run + "/" + order.size());
                }
            }
        }
        source.inject(0);  // trả ECU về xe khỏe
        System.out.println("Xong, ghi " + out.getAbsolutePath());
        System.exit(0);
    }

    /** Thực nghiệm theo điều kiện vận hành: lỗi có bộ giám sát có được phát hiện và chẩn đoán đúng ở mức ga này không. */
    static void chayDieuKien(GatewayDataSource source, InferenceEngine engine, File out, int n) throws Exception {
        List<int[]> order = new ArrayList<>();
        for (int id : LOI_GIAM_SAT) {
            for (int ga : MUC_GA) {
                for (int i = 0; i < n; i++) {
                    order.add(new int[] { id, ga });
                }
            }
        }
        Collections.shuffle(order, new Random(42));
        out.getParentFile().mkdirs();
        try (BufferedWriter w = Files.newBufferedWriter(out.toPath(), StandardCharsets.UTF_8)) {
            w.write("run,scenario_id,scenario,true_cause,throttle_set,detected,detect_ms,dtcs,top1,top1_score,rank_true,"
                    + "top1_ok,thr,rpm,speed,coolant,volt\n");
            int run = 0;
            for (int[] lan : order) {
                run++;
                ScenarioCatalog.Scenario s = ScenarioCatalog.ALL.get(lan[0]);
                source.setThrottle(lan[1]);
                Thread.sleep(3000);  // vòng tua, tốc độ ổn định theo mức ga trước khi gây lỗi
                long t0 = System.nanoTime();
                source.inject(lan[0]);
                double detectMs = choMaLoi(source, t0);
                Set<String> codes = new TreeSet<>();
                source.readDtcs().forEach(d -> codes.add(d.code()));
                Map<Integer, Double> pids = source.readPids();
                List<Diagnosis> result = engine.diagnose(codes, pids);
                int rank = rankOf(result, s.trueCause());
                w.write(String.join(",", String.valueOf(run), String.valueOf(lan[0]), csv(s.name()), csv(s.trueCause()),
                        String.valueOf(lan[1]), detectMs < 0 ? "0" : "1", detectMs < 0 ? "" : num(detectMs),
                        csv(String.join(" ", codes)), csv(result.isEmpty() ? "" : result.get(0).cause().name()),
                        result.isEmpty() ? "" : num(result.get(0).confidence()), String.valueOf(rank), rank == 1 ? "1" : "0",
                        num(pids.getOrDefault(0x11, Double.NaN)), num(pids.getOrDefault(0x0C, Double.NaN)),
                        num(pids.getOrDefault(0x0D, Double.NaN)), num(pids.getOrDefault(0x05, Double.NaN)),
                        num(pids.getOrDefault(0x42, Double.NaN))) + "\n");
                w.flush();
                System.out.println("Đã chạy " + run + "/" + order.size());
            }
        }
        source.setThrottle(null);
        source.inject(0);
        System.out.println("Xong, ghi " + out.getAbsolutePath());
        System.exit(0);
    }
}
