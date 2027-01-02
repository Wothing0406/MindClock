import React, { useEffect, useState } from 'react';
import { t223CafeApi } from '../lib/apiClient';
import { ALL_THPT_SUBJECTS } from '../lib/catalog';
import { CurriculumTopicOption } from '../types';

interface TopicSelectorBarProps {
  grade: string;
  subjectCode: string;
  topicId: string;
  onChangeGrade: (nextGrade: string) => void;
  onChangeSubject: (nextSubject: string) => void;
  onChangeTopic: (nextTopicId: string, topicTitleVi?: string) => void;
  compact?: boolean;
}

const FALLBACK_TOPICS: Record<string, CurriculumTopicOption[]> = {
  TOAN: [
    { topicId: 'khao_sat_ham_so', titleVi: 'Ứng dụng đạo hàm & khảo sát', masteryPercent: 25, isRecommendedWeak: true, questionCount: 4 },
    { topicId: 'vecto_khong_gian_oxyz', titleVi: 'Vectơ & hệ tọa độ Oxyz', masteryPercent: 35, isRecommendedWeak: false, questionCount: 3 },
    { topicId: 'nguyen_ham_tich_phan', titleVi: 'Nguyên hàm & tích phân', masteryPercent: 30, isRecommendedWeak: false, questionCount: 3 },
  ],
  VAT_LY: [
    { topicId: 'vat_ly_nhiet', titleVi: 'Vật lí nhiệt & chuyển thể', masteryPercent: 25, isRecommendedWeak: true, questionCount: 3 },
    { topicId: 'khi_ly_tuong', titleVi: 'Khí lí tưởng', masteryPercent: 40, isRecommendedWeak: false, questionCount: 3 },
    { topicId: 'tu_truong_cam_ung', titleVi: 'Từ trường & cảm ứng', masteryPercent: 35, isRecommendedWeak: false, questionCount: 3 },
  ],
  HOA_HOC: [
    { topicId: 'este_lipid', titleVi: 'Ester – Lipid & xà phòng', masteryPercent: 25, isRecommendedWeak: true, questionCount: 3 },
    { topicId: 'carbohydrate', titleVi: 'Carbohydrate', masteryPercent: 45, isRecommendedWeak: false, questionCount: 3 },
  ],
  CONG_NGHE_CN: [
    { topicId: 'ky_thuat_dien_ba_pha', titleVi: 'Mạch điện ba pha', masteryPercent: 25, isRecommendedWeak: true, questionCount: 3 },
    { topicId: 'dien_gia_dinh_an_toan', titleVi: 'An toàn điện gia đình', masteryPercent: 40, isRecommendedWeak: false, questionCount: 3 },
  ],
  CONG_NGHE_NN: [
    { topicId: 'moi_truong_nuoi_thuy_san', titleVi: 'Môi trường nước & thủy sản', masteryPercent: 25, isRecommendedWeak: true, questionCount: 3 },
    { topicId: 'lam_nghiep_ben_vung', titleVi: 'Lâm nghiệp bền vững', masteryPercent: 40, isRecommendedWeak: false, questionCount: 3 },
  ],
};

function normGradeNum(raw: string): string {
  if (raw.includes('10')) return '10';
  if (raw.includes('11')) return '11';
  return '12';
}

export const TopicSelectorBar: React.FC<TopicSelectorBarProps> = ({
  grade,
  subjectCode,
  topicId,
  onChangeGrade,
  onChangeSubject,
  onChangeTopic,
  compact = false,
}) => {
  const gradeNum = normGradeNum(grade);
  const [topics, setTopics] = useState<CurriculumTopicOption[]>(
    () => FALLBACK_TOPICS[subjectCode] || FALLBACK_TOPICS.TOAN
  );
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    let active = true;
    setLoading(true);
    t223CafeApi.fetchCurriculumTopics(gradeNum, subjectCode)
      .then((res) => {
        if (!active) return;
        const rows = Array.isArray(res?.topics) && res.topics.length > 0
          ? res.topics
          : FALLBACK_TOPICS[subjectCode] || [];
        setTopics(rows);
      })
      .catch(() => {
        if (active) setTopics(FALLBACK_TOPICS[subjectCode] || []);
      })
      .finally(() => {
        if (active) setLoading(false);
      });

    return () => {
      active = false;
    };
  }, [gradeNum, subjectCode]);

  const activeTopic = topics.find((t) => t.topicId === topicId);

  return (
    <div
      className={compact ? 'mc-topic-bar mc-topic-bar-compact' : 'card mc-topic-bar'}
      aria-label="Chọn khối, môn và chuyên đề"
      data-testid="topic-selector-bar"
    >
      <div className="mc-topic-bar-grid">
        <label className="mc-topic-field">
          <span>Khối lớp</span>
          <select
            className="input"
            aria-label="Chọn khối lớp"
            value={gradeNum}
            onChange={(e) => onChangeGrade(e.target.value)}
            style={{ minHeight: 44 }}
          >
            <option value="10">Lớp 10</option>
            <option value="11">Lớp 11</option>
            <option value="12">Lớp 12</option>
          </select>
        </label>

        <label className="mc-topic-field">
          <span>Môn học</span>
          <select
            className="input"
            aria-label="Chọn môn học"
            value={subjectCode}
            onChange={(e) => {
              onChangeSubject(e.target.value);
              onChangeTopic('', '');
            }}
            style={{ minHeight: 44 }}
          >
            {ALL_THPT_SUBJECTS.map((s) => (
              <option key={s.code} value={s.code}>
                {s.labelVi}
              </option>
            ))}
          </select>
        </label>

        <label className="mc-topic-field">
          <span>Chuyên đề</span>
          <select
            className="input"
            aria-label="Chọn chuyên đề"
            value={topicId}
            onChange={(e) => {
              const nextId = e.target.value;
              const found = topics.find((t) => t.topicId === nextId);
              onChangeTopic(nextId, found?.titleVi || '');
            }}
            style={{ minHeight: 44 }}
          >
            <option value="">{loading ? 'Đang tải...' : 'Tổng hợp tất cả'}</option>
            {topics.map((t) => (
              <option key={t.topicId} value={t.topicId}>
                {t.isRecommendedWeak ? '★ ' : ''}
                {t.titleVi} ({t.masteryPercent}%)
              </option>
            ))}
          </select>
        </label>
      </div>
      {activeTopic && (
        <div style={{ fontSize: '0.82rem', color: 'var(--green-main)', fontWeight: 700, marginTop: 6 }}>
          Đang chọn: {activeTopic.titleVi} · Độ vững {activeTopic.masteryPercent}%
          {activeTopic.isRecommendedWeak ? ' · Nên ưu tiên ôn' : ''}
        </div>
      )}
    </div>
  );
};
