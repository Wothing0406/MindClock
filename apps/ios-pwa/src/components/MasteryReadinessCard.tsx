import React, { useCallback, useEffect, useState } from 'react';
import { iosApi } from '../lib/apiClient';
import { getSubjectLabelVi } from '../lib/catalog';
import { AdaptiveProfileResponse } from '../types';

interface MasteryReadinessCardProps {
  subjectCode: string;
  isGuestLocalMode?: boolean;
  onPracticeWeakTopic: (subjectCode: string, topicCode?: string) => void;
  onProfileLoaded?: (profile: AdaptiveProfileResponse) => void;
}

const HINT_MODE_VI: Record<string, string> = {
  step_by_step: 'Gợi ý từng bước',
  guided_nudge: 'Gợi mở ngắn gọn',
  concise_check: 'Kiểm tra nhanh',
};

const TIER_LABEL_VI: Record<number, string> = {
  1: 'Khởi động',
  2: 'Vừa sức',
  3: 'Nâng cao',
  4: 'Chinh phục',
};

const SAFE_JARGON_RE =
  /\b(?:API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b/gi;

function cleanVi(raw?: string | null): string {
  return String(raw || '').replace(SAFE_JARGON_RE, '').replace(/\s{2,}/g, ' ').trim();
}

export const MasteryReadinessCard: React.FC<MasteryReadinessCardProps> = ({
  subjectCode,
  isGuestLocalMode = false,
  onPracticeWeakTopic,
  onProfileLoaded,
}) => {
  const [profile, setProfile] = useState<AdaptiveProfileResponse | null>(null);
  const [loading, setLoading] = useState<boolean>(!isGuestLocalMode);
  const [errorVi, setErrorVi] = useState<string | null>(null);

  const loadProfile = useCallback(async () => {
    if (isGuestLocalMode) {
      setLoading(false);
      setProfile(null);
      return;
    }
    setLoading(true);
    setErrorVi(null);
    try {
      const data = await iosApi.fetchAdaptiveProfile(subjectCode);
      setProfile(data);
      onProfileLoaded?.(data);
    } catch {
      setErrorVi('Chưa tải được độ vững kiến thức.');
      setProfile(null);
    } finally {
      setLoading(false);
    }
  }, [isGuestLocalMode, subjectCode, onProfileLoaded]);

  useEffect(() => {
    void loadProfile();
  }, [loadProfile]);

  const subjectLabel = getSubjectLabelVi(subjectCode || 'TOAN');

  if (isGuestLocalMode) {
    return null;
  }

  return (
    <section
      className="card mc-mastery-card mc-enter"
      aria-label="Độ vững kiến thức"
      data-testid="mastery-readiness-card"
    >
      <div className="row-between" style={{ gap: 8, flexWrap: 'wrap', marginBottom: 10 }}>
        <div style={{ minWidth: 0 }}>
          <h3 className="section-heading" style={{ margin: 0 }}>
            Độ vững kiến thức
          </h3>
          <div style={{ fontSize: '0.82rem', color: 'var(--ink-muted)' }}>
            Môn trọng tâm: {subjectLabel}
          </div>
        </div>
        <button
          type="button"
          className="btn btn-primary btn-compact"
          style={{ minHeight: 44, whiteSpace: 'nowrap' }}
          onClick={() =>
            onPracticeWeakTopic(subjectCode, profile?.bossRecommendation?.topicCode)
          }
        >
          Ôn ý yếu
        </button>
      </div>

      {loading ? (
        <div className="skeleton-box" style={{ height: 88, marginBottom: 0 }} data-testid="mastery-loading" />
      ) : errorVi ? (
        <div className="sub-box-soft" style={{ marginBottom: 0, display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
          <span style={{ fontSize: '0.86rem', color: 'var(--ink-muted)' }}>{errorVi}</span>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            style={{ minHeight: 44 }}
            onClick={() => void loadProfile()}
          >
            Thử lại
          </button>
        </div>
      ) : !profile ? (
        <div className="sub-box-soft" style={{ marginBottom: 0, fontSize: '0.86rem', color: 'var(--ink-muted)' }}>
          Làm vài câu luyện tập để mở bản đồ độ vững môn {subjectLabel}.
        </div>
      ) : (
        <div style={{ display: 'grid', gap: 10 }}>
          <div className="mc-mastery-top">
            <div className="mc-mastery-score">
              <strong>{Math.round(profile.overallMasteryPercent)}%</strong>
              <span className="pill pill-green">{cleanVi(profile.masteryBandVi)}</span>
            </div>
            <span className="pill pill-amber">
              Mức thử thách: {cleanVi(profile.challengeLabelVi) || TIER_LABEL_VI[profile.challengeTier] || 'Vừa sức'}
            </span>
          </div>

          <div
            className="mc-mastery-track"
            role="progressbar"
            aria-valuenow={Math.round(profile.overallMasteryPercent)}
            aria-valuemin={0}
            aria-valuemax={100}
            aria-label="Mức độ vững kiến thức"
          >
            <div
              className="mc-mastery-fill"
              style={{
                width: `${Math.min(100, Math.max(4, Math.round(profile.overallMasteryPercent)))}%`,
              }}
            />
          </div>

          <div className="mc-mastery-grid">
            {profile.bossRecommendation && (
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <div style={{ fontSize: '0.78rem', fontWeight: 700, color: 'var(--amber-main)' }}>
                  Minh · Ý cần phá giáp
                </div>
                <div style={{ fontSize: '0.9rem', fontWeight: 800, marginTop: 2 }}>
                  {cleanVi(profile.bossRecommendation.topicTitleVi)}
                </div>
                {profile.bossRecommendation.reasonVi && (
                  <div style={{ fontSize: '0.81rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                    {cleanVi(profile.bossRecommendation.reasonVi)}
                  </div>
                )}
              </div>
            )}

            <div className="sub-box-soft" style={{ marginBottom: 0 }}>
              <div style={{ fontSize: '0.78rem', fontWeight: 700, color: 'var(--green-main)' }}>
                Linh · Cách gợi ý
              </div>
              <div style={{ fontSize: '0.9rem', fontWeight: 800, marginTop: 2 }}>
                {HINT_MODE_VI[profile.linhHintMode] || 'Gợi ý từng bước'}
              </div>
            </div>

            {(profile.khoiPaceTipVi || profile.suggestedDrinkVi) && (
              <div className="sub-box-soft" style={{ marginBottom: 0 }}>
                <div style={{ fontSize: '0.78rem', fontWeight: 700, color: 'var(--indigo-accent)' }}>
                  Khôi · Nhịp &amp; thức uống
                </div>
                {profile.suggestedDrinkVi && (
                  <div style={{ fontSize: '0.9rem', fontWeight: 800, marginTop: 2 }}>
                    {cleanVi(profile.suggestedDrinkVi)}
                  </div>
                )}
                {profile.khoiPaceTipVi && (
                  <div style={{ fontSize: '0.81rem', color: 'var(--ink-muted)', marginTop: 2 }}>
                    {cleanVi(profile.khoiPaceTipVi)}
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      )}
    </section>
  );
};
