# Tests — T216

| AC | TC | Lệnh / Cách kiểm | Kết quả |
| --- | --- | --- | --- |
| AC-1, AC-2 | TC-1: `WellbeingAndReviewPanel` gỡ khung `Ý a–d`, đồng bộ `wakeTimeFromAlarm`, hiện hàng đợi câu sai thật & preset `Nếu–Thì` `<= 4` từ | `npx vitest run src/__tests__/t216WellbeingAndTodayMatrix.test.tsx` | **PASS** (`1/1`) |
| AC-3, AC-4 | TC-2: Toàn bộ suite Web PWA (`14` file, `39` tests), `tsc -b` & `vite build` | `cd apps/ios-pwa; npx tsc -b; npx vitest run; npm run build` | **PASS** (`14/14`, `39/39`, `built in 2.98s`) |
| AC-4 | TC-3: Deploy `ios-pwa` lên VPS `100.127.204.9` & `check_task_records.py` | SSH `127.0.0.1:18088` + Python checker | **PASS** (`ios-pwa` healthy, `ROOT=200`) |
