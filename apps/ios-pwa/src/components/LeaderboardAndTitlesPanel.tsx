import React, { useEffect, useState } from 'react';
import { t223CafeApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS } from '../lib/catalog';
import { LeaderboardHubResponse, LeaderboardPeriodTab, TitleBadgeDefinition } from '../types';

interface LeaderboardAndTitlesPanelProps {
  defaultSubjectCode?: string;
  onTitleEquipped?: (titleVi: string) => void;
}

const PERIOD_TABS: Array<{ id: LeaderboardPeriodTab; labelVi: string }> = [
  { id: 'weekly', labelVi: 'Tuần' },
  { id: 'monthly', labelVi: 'Tháng' },
  { id: 'streak', labelVi: 'Chuỗi' },
  { id: 'boss', labelVi: 'Hạ Boss' },
  { id: 'subject', labelVi: 'Theo môn' },
];

export const LeaderboardAndTitlesPanel: React.FC<LeaderboardAndTitlesPanelProps> = ({
  defaultSubjectCode = 'TOAN',
  onTitleEquipped,
}) => {
  const [period, setPeriod] = useState<LeaderboardPeriodTab>('weekly');
  const [subjectCode, setSubjectCode] = useState<string>(defaultSubjectCode);
  const [data, setData] = useState<LeaderboardHubResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [errorVi, setErrorVi] = useState<string | null>(null);
  const [noticeVi, setNoticeVi] = useState<string | null>(null);

  const loadBoard = async (p: LeaderboardPeriodTab, s: string) => {
    setLoading(true);
    setErrorVi(null);
    try {
      const res = await t223CafeApi.fetchLeaderboardsHub(p, s);
      setData(res);
    } catch {
      setErrorVi('Chưa tải được bảng xếp hạng lúc này. Bạn thử lại nhé.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadBoard(period, subjectCode);
  }, [period, subjectCode]);

  const handleEquip = async (title: TitleBadgeDefinition) => {
    setNoticeVi(null);
    try {
      const res = await t223CafeApi.equipTitle(title.titleId);
      setNoticeVi(res.messageVi || `Đã đeo danh hiệu "${title.nameVi}"!`);
      if (res.equippedTitleVi) {
        onTitleEquipped?.(res.equippedTitleVi);
        void loadBoard(period, subjectCode);
      }
    } catch {
      setNoticeVi('Chưa đeo được danh hiệu lúc này.');
    }
  };

  const renderTitleCard = (t: TitleBadgeDefinition) => (
    <div
      key={t.titleId}
      className={`mc-title-card ${t.equipped ? 'mc-title-equipped' : t.unlocked ? 'mc-title-unlocked' : ''}`}
    >
      <div style={{ minWidth: 0 }}>
        <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>{t.nameVi}</div>
        <div style={{ fontSize: '0.78rem', color: 'var(--ink-muted)' }}>{t.conditionVi}</div>
      </div>
      {t.unlocked ? (
        <button
          type="button"
          className={`btn btn-compact ${t.equipped ? 'btn-secondary' : 'btn-primary'}`}
          style={{ minHeight: 44, whiteSpace: 'nowrap' }}
          disabled={t.equipped}
          onClick={() => void handleEquip(t)}
        >
          {t.equipped ? 'Đang đeo' : 'Đeo danh hiệu'}
        </button>
      ) : (
        <span className="pill pill-muted">Chưa mở</span>
      )}
    </div>
  );

  return (
    <div style={{ display: 'grid', gap: 12 }} data-testid="leaderboard-titles-panel">
      <section className="card">
        <h3 style={{ margin: '0 0 8px' }}>Bảng vàng Quán Học</h3>
        <div className="mc-tab-wrap" role="tablist" aria-label="Phân loại bảng xếp hạng">
          {PERIOD_TABS.map((t) => (
            <button
              key={t.id}
              type="button"
              role="tab"
              aria-selected={period === t.id}
              className={`btn btn-compact ${period === t.id ? 'btn-primary' : 'btn-secondary'}`}
              style={{ minHeight: 44, whiteSpace: 'nowrap' }}
              onClick={() => setPeriod(t.id)}
            >
              {t.labelVi}
            </button>
          ))}
        </div>

        {period === 'subject' && (
          <div style={{ marginTop: 8 }}>
            <select
              className="input"
              aria-label="Chọn môn xếp hạng"
              value={subjectCode}
              onChange={(e) => setSubjectCode(e.target.value)}
              style={{ minHeight: 44 }}
            >
              {ALL_THPT_SUBJECTS.map((s) => (
                <option key={s.code} value={s.code}>
                  {s.labelVi}
                </option>
              ))}
            </select>
          </div>
        )}

        {loading && <div className="skeleton-box" style={{ marginTop: 10 }} />}
        {errorVi && (
          <div className="notice-banner notice-warn" style={{ marginTop: 10, flexWrap: 'wrap' }}>
            <span>{errorVi}</span>
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              style={{ minHeight: 44 }}
              onClick={() => void loadBoard(period, subjectCode)}
            >
              Thử lại
            </button>
          </div>
        )}

        {!loading && data && (
          <div style={{ display: 'grid', gap: 8, marginTop: 10 }}>
            {data.entries.map((row) => (
              <div
                key={`${data.period}-${row.userId}`}
                className={`mc-lb-row ${row.isSelf ? 'mc-lb-self' : ''}`}
              >
                <span className="mc-lb-rank">#{row.rank}</span>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>
                    {row.alias}
                    {row.isSelf ? ' (Bạn)' : ''}
                  </div>
                  {row.equippedTitleVi && (
                    <span className="pill pill-amber" style={{ marginTop: 2 }}>
                      {row.equippedTitleVi}
                    </span>
                  )}
                </div>
                <strong style={{ fontSize: '0.86rem', color: 'var(--green-main)', whiteSpace: 'nowrap' }}>
                  {row.badgeLabelVi}
                </strong>
              </div>
            ))}
            {data.communityNoteVi && (
              <div style={{ fontSize: '0.8rem', color: 'var(--ink-muted)' }}>{data.communityNoteVi}</div>
            )}
          </div>
        )}
      </section>

      {noticeVi && (
        <div className="notice-banner notice-info" role="status">{noticeVi}</div>
      )}

      {data && (
        <section className="card" style={{ display: 'grid', gap: 10 }}>
          <div>
            <h3 style={{ margin: '0 0 6px' }}>Danh hiệu Tuần</h3>
            <div style={{ display: 'grid', gap: 8 }}>{data.weeklyTitles.map(renderTitleCard)}</div>
          </div>
          <div>
            <h3 style={{ margin: '0 0 6px' }}>Danh hiệu Tháng</h3>
            <div style={{ display: 'grid', gap: 8 }}>{data.monthlyTitles.map(renderTitleCard)}</div>
          </div>
        </section>
      )}
    </div>
  );
};
