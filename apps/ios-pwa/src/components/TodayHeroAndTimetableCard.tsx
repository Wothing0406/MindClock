import React, { useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { soundEngine } from '../lib/soundEngine';
import { AlarmItem, SharedWalletSnapshot, TimetableSlotItem } from '../types';

const WEEKDAYS_VI = ['Chủ Nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'];
const SHORT_DAYS = [
  { day: 1, label: 'T2' },
  { day: 2, label: 'T3' },
  { day: 3, label: 'T4' },
  { day: 4, label: 'T5' },
  { day: 5, label: 'T6' },
  { day: 6, label: 'T7' },
  { day: 7, label: 'CN' },
];

const SUBJECT_NAMES: Record<string, string> = {
  TOAN: 'Toán',
  VAT_LY: 'Vật lí',
  HOA_HOC: 'Hóa học',
  SINH_HOC: 'Sinh học',
  NGU_VAN: 'Ngữ văn',
  TIENG_ANH: 'Tiếng Anh',
  LICH_SU: 'Lịch sử',
  DIA_LY: 'Địa lí',
  TIN_HOC: 'Tin học',
};

interface TodayLiveHeroProps {
  alarms: AlarmItem[];
  fallbackCoins: number;
  fallbackShields: number;
  todayFocusMinutes: number;
  onOpenPractice: () => void;
  onOpenCafe: () => void;
  onRefreshHub: () => Promise<void>;
}

export const TodayLiveHeroCard: React.FC<TodayLiveHeroProps> = ({
  alarms,
  fallbackCoins,
  fallbackShields,
  todayFocusMinutes,
  onOpenPractice,
  onOpenCafe,
  onRefreshHub,
}) => {
  const [now, setNow] = useState<Date>(() => new Date());
  const [wallet, setWallet] = useState<SharedWalletSnapshot>({
    coins: fallbackCoins,
    stars: 0,
    breakTickets: 0,
    maxBreakTickets: 1,
    streakShields: fallbackShields,
  });
  const [buying, setBuying] = useState<string | null>(null);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);

  useEffect(() => {
    const id = window.setInterval(() => setNow(new Date()), 1000);
    return () => window.clearInterval(id);
  }, []);

  useEffect(() => {
    iosApi
      .fetchSharedWallet()
      .then((w) => setWallet(w))
      .catch(() => {
        setWallet((prev) => ({ ...prev, coins: fallbackCoins, streakShields: fallbackShields }));
      });
  }, [fallbackCoins, fallbackShields]);

  const hh = String(now.getHours()).padStart(2, '0');
  const mm = String(now.getMinutes()).padStart(2, '0');
  const ss = String(now.getSeconds()).padStart(2, '0');
  const dayName = WEEKDAYS_VI[now.getDay()];
  const dd = String(now.getDate()).padStart(2, '0');
  const mo = String(now.getMonth() + 1).padStart(2, '0');

  const nextAlarm = alarms.find((a) => a.enabled) || null;

  const handleBuyItem = async (itemType: 'streak_shield' | 'break_ticket') => {
    if (buying) return;
    soundEngine.playUiTap();
    setBuying(itemType);
    setNoticeVi(null);
    try {
      const nextWallet = await iosApi.buyWalletItem(
        itemType,
        `web_buy_${itemType}_${Date.now()}`
      );
      setWallet(nextWallet);
      soundEngine.playRewardChime('coin');
      setNoticeVi(
        itemType === 'streak_shield'
          ? 'Đã trang bị thêm 1 Thẻ Bảo Lưu Chuỗi!'
          : 'Đã mua 1 Vé Phá Chuông dự phòng!'
      );
      await onRefreshHub();
    } catch (err) {
      setNoticeVi(err instanceof Error ? err.message : 'Chưa đủ Xu hoặc chưa mua được vật phẩm.');
    } finally {
      setBuying(null);
    }
  };

  return (
    <section className="card card-green mc-enter" aria-label="Tổng quan hôm nay">
      <div className="row-between" style={{ flexWrap: 'wrap', gap: 12 }}>
        <div>
          <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)', fontWeight: 600 }}>
            Giờ hiện tại · {dayName}, {dd}/{mo}
          </div>
          <div style={{ display: 'flex', alignItems: 'baseline', gap: 4, marginTop: 2 }}>
            <span className="live-clock-hero">
              {hh}:{mm}
            </span>
            <span style={{ fontSize: '1.15rem', fontWeight: 800, color: 'var(--green-main)', fontVariantNumeric: 'tabular-nums' }}>
              :{ss}
            </span>
          </div>
          <div style={{ fontSize: '0.85rem', color: 'var(--green-main)', fontWeight: 700, marginTop: 4 }}>
            {nextAlarm
              ? `Chuông tiếp theo: ${nextAlarm.localTime} (${nextAlarm.label})`
              : `Hôm nay đã tập trung ${todayFocusMinutes} phút`}
          </div>
        </div>

        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button
            type="button"
            className="btn btn-primary btn-compact"
            onClick={() => {
              soundEngine.playUiTap();
              onOpenPractice();
            }}
          >
            Làm đề mới
          </button>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            onClick={() => {
              soundEngine.playUiTap();
              onOpenCafe();
            }}
          >
            Vào Quán Cafe
          </button>
        </div>
      </div>

      <div
        style={{
          display: 'flex',
          flexWrap: 'wrap',
          gap: 8,
          alignItems: 'center',
          marginTop: 12,
          paddingTop: 12,
          borderTop: '1px solid var(--border-warm)',
        }}
      >
        <span className="pill pill-green">{wallet.coins} Xu</span>
        <span className="pill pill-amber">Bảo lưu chuỗi: {wallet.streakShields} thẻ</span>
        <span className="pill pill-neutral">
          Vé Phá Chuông: {wallet.breakTickets}/{wallet.maxBreakTickets}
        </span>

        <button
          type="button"
          className="btn btn-secondary btn-compact"
          style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.82rem' }}
          disabled={buying !== null}
          onClick={() => handleBuyItem('streak_shield')}
        >
          {buying === 'streak_shield' ? 'Đang mua...' : '+ Bảo lưu (50 Xu)'}
        </button>

        {wallet.breakTickets < wallet.maxBreakTickets && (
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.82rem' }}
            disabled={buying !== null}
            onClick={() => handleBuyItem('break_ticket')}
          >
            {buying === 'break_ticket' ? 'Đang mua...' : 'Mua vé (100 Xu)'}
          </button>
        )}
      </div>

      {noticeVi && (
        <div className="notice-banner notice-ok" style={{ marginTop: 10, marginBottom: 0 }}>
          <span>{noticeVi}</span>
        </div>
      )}
    </section>
  );
};

interface WeeklyTimetableCardProps {
  onRefreshHub: () => Promise<void>;
}

export const WeeklyTimetableCard: React.FC<WeeklyTimetableCardProps> = ({ onRefreshHub }) => {
  const todayIso = (() => {
    const d = new Date().getDay();
    return d === 0 ? 7 : d;
  })();

  const [selectedDay, setSelectedDay] = useState<number>(todayIso);
  const [slots, setSlots] = useState<TimetableSlotItem[]>([]);
  const [newSubject, setNewSubject] = useState<string>('TOAN');
  const [newNote, setNewNote] = useState<string>('');
  const [studyTime, setStudyTime] = useState<string>('19:30');
  const [busy, setBusy] = useState<boolean>(false);
  const [scanning, setScanning] = useState<boolean>(false);
  const [statusVi, setStatusVi] = useState<string | null>(null);

  useEffect(() => {
    iosApi
      .fetchTimetable()
      .then((items) => setSlots(items))
      .catch(() => undefined);
  }, []);

  const daySlots = slots
    .filter((s) => s.weekday === selectedDay)
    .sort((a, b) => a.position - b.position);

  const handleAddSlot = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    soundEngine.playUiTap();
    setBusy(true);
    setStatusVi(null);
    try {
      const nextSlot: TimetableSlotItem = {
        weekday: selectedDay,
        subjectCode: newSubject,
        topicId: newNote.trim() || `${studyTime} · Ôn bài`,
        position: daySlots.length,
      };
      const nextAll = [...slots, nextSlot];
      const saved = await iosApi.saveTimetable(nextAll);
      setSlots(saved);
      setNewNote('');
      setStatusVi('Đã đồng bộ lịch học tuần với điện thoại.');
    } catch (err) {
      setStatusVi(err instanceof Error ? err.message : 'Chưa lưu được tiết học.');
    } finally {
      setBusy(false);
    }
  };

  const handleRemoveSlot = async (target: TimetableSlotItem) => {
    if (busy) return;
    setBusy(true);
    try {
      const nextAll = slots.filter(
        (s) =>
          !(
            s.weekday === target.weekday &&
            s.position === target.position &&
            s.subjectCode === target.subjectCode
          )
      );
      const saved = await iosApi.saveTimetable(nextAll);
      setSlots(saved);
    } finally {
      setBusy(false);
    }
  };

  const handleRingForSlot = async (slot: TimetableSlotItem) => {
    if (busy) return;
    soundEngine.playUiTap();
    setBusy(true);
    try {
      const timeMatch = slot.topicId.match(/\b([01]?\d|2[0-3]):([0-5]\d)\b/);
      const localTime = timeMatch ? `${timeMatch[1].padStart(2, '0')}:${timeMatch[2]}` : studyTime;
      const subjName = SUBJECT_NAMES[slot.subjectCode] || slot.subjectCode;
      await iosApi.createAlarm(
        {
          localTime,
          weekdays: [slot.weekday],
          enabled: true,
          label: `Hẹn học: ${subjName} (${slot.topicId || 'Lịch tuần'})`,
          subjectCode: slot.subjectCode,
        },
        `tt_alarm_${Date.now()}`
      );
      await onRefreshHub();
      soundEngine.playRewardChime('correct');
      setStatusVi(`Đã bật chuông hẹn học môn ${subjName} lúc ${localTime}!`);
    } catch (err) {
      setStatusVi(err instanceof Error ? err.message : 'Chưa bật được chuông cho tiết này.');
    } finally {
      setBusy(false);
    }
  };

  const handleScanTimetablePhoto = (file: File | null) => {
    if (!file || scanning) return;
    setScanning(true);
    setStatusVi(null);
    const reader = new FileReader();
    reader.onload = async () => {
      try {
        const str = String(reader.result || '');
        const comma = str.indexOf(',');
        const b64 = comma >= 0 ? str.slice(comma + 1) : str;
        const parsed = await iosApi.parseTimetableImage({
          imageBase64: b64,
          mimeType: file.type || 'image/jpeg',
        });
        if (parsed.slots.length > 0) {
          const saved = await iosApi.saveTimetable(parsed.slots);
          setSlots(saved);
          soundEngine.playRewardChime('streak');
          setStatusVi(
            parsed.noteVi || `Đã đọc và đồng bộ ${saved.length} tiết học từ ảnh thời khóa biểu!`
          );
        } else {
          setStatusVi('Ảnh chưa rõ chữ các tiết học. Bạn chụp thẳng bảng thời khóa biểu nhé.');
        }
      } catch (err) {
        setStatusVi(err instanceof Error ? err.message : 'Chưa đọc được ảnh thời khóa biểu.');
      } finally {
        setScanning(false);
      }
    };
    reader.readAsDataURL(file);
  };

  return (
    <section className="card" aria-label="Lịch tuần & Thời khóa biểu đồng bộ">
      <div className="row-between" style={{ flexWrap: 'wrap', marginBottom: 10 }}>
        <div>
          <h3 className="section-heading" style={{ marginBottom: 2 }}>
            Lịch tuần &amp; Thời khóa biểu
          </h3>
          <div style={{ fontSize: '0.84rem', color: 'var(--ink-muted)' }}>
            Đồng bộ trực tiếp với Thời khóa biểu trên điện thoại và gắn chuông hẹn học 1 chạm
          </div>
        </div>

        <label className="btn btn-secondary btn-compact" style={{ cursor: 'pointer' }}>
          {scanning ? 'Đang đọc ảnh...' : 'Đọc ảnh TKB'}
          <input
            type="file"
            accept="image/*"
            style={{ display: 'none' }}
            disabled={scanning}
            onChange={(e) => handleScanTimetablePhoto(e.target.files?.[0] || null)}
          />
        </label>
      </div>

      <div className="weekday-row" style={{ marginBottom: 12 }}>
        {SHORT_DAYS.map((d) => (
          <button
            key={d.day}
            type="button"
            className={`day-chip ${selectedDay === d.day ? 'day-chip-active' : ''}`}
            onClick={() => {
              soundEngine.playUiTap();
              setSelectedDay(d.day);
            }}
          >
            {d.label}
          </button>
        ))}
      </div>

      {statusVi && <div className="notice-banner notice-ok">{statusVi}</div>}

      {daySlots.length === 0 ? (
        <div className="sub-box-soft" style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
          Chưa có tiết học nào trong ngày này. Bạn thêm nhanh bên dưới hoặc chọn ảnh chụp Thời khóa biểu để điền tự động cả tuần.
        </div>
      ) : (
        daySlots.map((slot, idx) => (
          <div key={`${slot.weekday}_${slot.position}_${idx}`} className="sub-box row-between">
            <div>
              <strong>
                Tiết {idx + 1} · {SUBJECT_NAMES[slot.subjectCode] || slot.subjectCode}
              </strong>
              {slot.topicId && (
                <div style={{ fontSize: '0.83rem', color: 'var(--ink-muted)' }}>{slot.topicId}</div>
              )}
            </div>
            <div style={{ display: 'flex', gap: 6 }}>
              <button
                type="button"
                className="btn btn-primary btn-compact"
                style={{ minHeight: 36, padding: '4px 10px', fontSize: '0.82rem' }}
                disabled={busy}
                onClick={() => handleRingForSlot(slot)}
              >
                Bật chuông
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                style={{ minHeight: 36, padding: '4px 8px', color: 'var(--danger-main)' }}
                disabled={busy}
                onClick={() => handleRemoveSlot(slot)}
              >
                Xóa
              </button>
            </div>
          </div>
        ))
      )}

      <form onSubmit={handleAddSlot} className="sub-box-soft" style={{ marginTop: 10, marginBottom: 0 }}>
        <div className="grid-2" style={{ marginBottom: 8 }}>
          <select
            className="input-field"
            value={newSubject}
            onChange={(e) => setNewSubject(e.target.value)}
          >
            {Object.entries(SUBJECT_NAMES).map(([code, name]) => (
              <option key={code} value={code}>
                Môn {name}
              </option>
            ))}
          </select>
          <input
            type="time"
            className="input-field"
            value={studyTime}
            onChange={(e) => setStudyTime(e.target.value)}
          />
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <input
            className="input-field"
            placeholder="Ghi chú tiết học (VD: Học thêm Hàm số, Giải đề...)"
            value={newNote}
            onChange={(e) => setNewNote(e.target.value)}
          />
          <button type="submit" className="btn btn-primary btn-compact" disabled={busy}>
            Thêm lịch
          </button>
        </div>
      </form>
    </section>
  );
};
