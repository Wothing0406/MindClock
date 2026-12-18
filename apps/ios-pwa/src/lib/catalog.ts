export interface SubjectMetaItem {
  code: string;
  labelVi: string;
  shortVi: string;
  hasBank: boolean;
  defaultTopics: Array<{ topicId: string; titleVi: string }>;
  morningSceneVi: {
    titleVi: string;
    storyVi: string;
  };
}

export const GRADE_LEVELS_VI = ['Lớp 10', 'Lớp 11', 'Lớp 12'] as const;

export const ALL_THPT_SUBJECTS: SubjectMetaItem[] = [
  {
    code: 'TOAN',
    labelVi: 'Toán',
    shortVi: 'Toán',
    hasBank: true,
    defaultTopics: [
      { topicId: 'khao_sat_ham_so', titleVi: 'Đạo hàm & Khảo sát hàm số' },
      { topicId: 'vecto_khong_gian_oxyz', titleVi: 'Vectơ & Tọa độ không gian Oxyz' },
      { topicId: 'nguyen_ham_tich_phan', titleVi: 'Nguyên hàm & Tích phân ứng dụng' },
      { topicId: 'xac_suat_co_dieu_kien', titleVi: 'Xác suất có điều kiện & Công thức Bayes' },
    ],
    morningSceneVi: {
      titleVi: 'Ánh nắng đầu ngày qua khung cửa sổ lớp học',
      storyVi:
        'Trên mặt bàn gỗ sáng sớm, một bài toán thực tế đang chờ bạn tìm ra quy luật ngắn gọn nhất để mở đầu ngày mới thật tỉnh táo.',
    },
  },
  {
    code: 'VAT_LY',
    labelVi: 'Vật lí',
    shortVi: 'Lí',
    hasBank: true,
    defaultTopics: [
      { topicId: 'vat_ly_nhiet', titleVi: 'Vật lí nhiệt & Khí lí tưởng' },
      { topicId: 'tu_truong_cam_ung', titleVi: 'Từ trường & Cảm ứng điện từ' },
      { topicId: 'vat_ly_hat_nhan', titleVi: 'Vật lí hạt nhân & Phóng xạ' },
    ],
    morningSceneVi: {
      titleVi: 'Hơi ấm từ tách nước buổi sớm',
      storyVi:
        'Mọi chuyển động quanh bạn sáng nay đều tuân theo những định luật tự nhiên thú vị. Cùng suy luận nhanh một hiện tượng Vật lí nhé.',
    },
  },
  {
    code: 'HOA_HOC',
    labelVi: 'Hóa học',
    shortVi: 'Hóa',
    hasBank: true,
    defaultTopics: [
      { topicId: 'este_lipid', titleVi: 'Este - Lipit & Xà phòng hóa' },
      { topicId: 'carbohydrate', titleVi: 'Carbohydrate & Polymer' },
      { topicId: 'dien_hoa_kim_loai', titleVi: 'Pin điện, Điện phân & Đại cương kim loại' },
    ],
    morningSceneVi: {
      titleVi: 'Hương thơm dịu của buổi sáng trong lành',
      storyVi:
        'Từ hương trái cây chín đến nguồn năng lượng của cơ thể đều gắn với các liên kết Hóa học quen thuộc. Khởi động trí nhớ bằng một câu hỏi gọn nhé.',
    },
  },
  {
    code: 'SINH_HOC',
    labelVi: 'Sinh học',
    shortVi: 'Sinh',
    hasBank: true,
    defaultTopics: [
      { topicId: 'di_truyen_phan_tu', titleVi: 'Cơ chế di truyền & Biến dị cấp phân tử' },
      { topicId: 'quy_luat_di_truyen', titleVi: 'Quy luật di truyền & Di truyền quần thể' },
      { topicId: 'sinh_thai_hoc', titleVi: 'Hệ sinh thái & Bảo tồn sinh quyển' },
    ],
    morningSceneVi: {
      titleVi: 'Nhịp sinh học đánh thức cơ thể lúc bình minh',
      storyVi:
        'Ánh sáng tự nhiên buổi sớm giúp đồng hồ sinh học của bạn vào guồng tập trung cao nhất. Cùng ôn nhanh một mắt xích Sinh học nhé.',
    },
  },
  {
    code: 'NGU_VAN',
    labelVi: 'Ngữ văn',
    shortVi: 'Văn',
    hasBank: true,
    defaultTopics: [
      { topicId: 'doc_hieu_van_ban', titleVi: 'Đọc hiểu văn bản & Biện pháp tu từ' },
      { topicId: 'nghi_luan_xa_hoi', titleVi: 'Viết đoạn nghị luận xã hội 200 chữ' },
      { topicId: 'nghi_luan_van_hoc', titleVi: 'Phân tích đặc trưng thể loại văn học' },
    ],
    morningSceneVi: {
      titleVi: 'Trang sổ tay mở ra trong buổi sáng yên tĩnh',
      storyVi:
        'Một câu chữ sắc sảo buổi sớm giúp bạn rèn khả năng đọc sâu và diễn đạt mạch lạc suốt cả ngày học.',
    },
  },
  {
    code: 'TIENG_ANH',
    labelVi: 'Tiếng Anh',
    shortVi: 'Anh',
    hasBank: true,
    defaultTopics: [
      { topicId: 'grammar_habit_focus', titleVi: 'Cấu trúc câu & Từ vựng học thuật' },
      { topicId: 'reading_comprehension', titleVi: 'Đọc hiểu điền khuyết & Sắp xếp đoạn' },
      { topicId: 'collocations_idioms', titleVi: 'Cụm động từ & Giao tiếp thực tế' },
    ],
    morningSceneVi: {
      titleVi: 'Một lời chào ngày mới thật gãy gọn',
      storyVi:
        'Nắm chắc một cấu trúc hoặc từ vựng trọng tâm ngay khi thức dậy sẽ giúp bạn nhớ lâu hơn gấp nhiều lần.',
    },
  },
  {
    code: 'LICH_SU',
    labelVi: 'Lịch sử',
    shortVi: 'Sử',
    hasBank: true,
    defaultTopics: [
      { topicId: 'the_gioi_hien_dai', titleVi: 'Trật tự thế giới & ASEAN' },
      { topicId: 'cach_mang_viet_nam', titleVi: 'Lịch sử bảo vệ Tổ quốc 1945 - nay' },
      { topicId: 'doi_moi_hoi_nhap', titleVi: 'Công cuộc Đổi mới & Đối ngoại Việt Nam' },
    ],
    morningSceneVi: {
      titleVi: 'Dòng chảy sự kiện qua từng cột mốc',
      storyVi:
        'Hiểu nguyên nhân và ý nghĩa thay vì học vẹt ngày tháng sẽ giúp bạn giải gọn mọi câu hỏi Lịch sử.',
    },
  },
  {
    code: 'DIA_LY',
    labelVi: 'Địa lí',
    shortVi: 'Địa',
    hasBank: true,
    defaultTopics: [
      { topicId: 'dia_ly_tu_nhien', titleVi: 'Địa lí tự nhiên & Khí hậu Việt Nam' },
      { topicId: 'dia_ly_nganh_kinh_te', titleVi: 'Chuyển dịch cơ cấu ngành kinh tế' },
      { topicId: 'dia_ly_vung_kinh_te', titleVi: 'Phát triển bền vững các vùng kinh tế' },
    ],
    morningSceneVi: {
      titleVi: 'Gió sớm trên bản đồ các vùng miền',
      storyVi:
        'Kết nối điều kiện tự nhiên với kinh tế vùng giúp bạn đọc biểu đồ và suy luận Địa lí thật nhanh.',
    },
  },
  {
    code: 'TIN_HOC',
    labelVi: 'Tin học',
    shortVi: 'Tin',
    hasBank: true,
    defaultTopics: [
      { topicId: 'cau_truc_du_lieu_thuat_toan', titleVi: 'Tư duy từng bước, Sắp xếp & Tìm kiếm dữ liệu' },
      { topicId: 'co_so_du_lieu_sql', titleVi: 'Tổ chức bảng dữ liệu & Khóa liên kết' },
      { topicId: 'mang_may_tinh_web', titleVi: 'Mạng máy tính & An toàn không gian số' },
    ],
    morningSceneVi: {
      titleVi: 'Tư duy từng bước rõ ràng đầu ngày',
      storyVi:
        'Chia bài toán lớn thành các bước kiểm tra logic gọn gàng là chìa khóa để làm chủ môn Tin học.',
    },
  },
  {
    code: 'GDKT_PL',
    labelVi: 'Kinh tế & Pháp luật',
    shortVi: 'KT&PL',
    hasBank: true,
    defaultTopics: [
      { topicId: 'kinh_te_vi_mo_tai_chinh', titleVi: 'Tăng trưởng kinh tế & Quản lý tài chính cá nhân' },
      { topicId: 'quyen_nghia_vu_cong_dan', titleVi: 'Quyền và nghĩa vụ cơ bản của công dân' },
      { topicId: 'phap_luat_kinh_doanh', titleVi: 'Pháp luật về doanh nghiệp & Lao động' },
    ],
    morningSceneVi: {
      titleVi: 'Quyết định thông minh trong đời sống hằng ngày',
      storyVi:
        'Đọc tình huống thực tế và đối chiếu đúng quyền, nghĩa vụ công dân để chọn đáp án chính xác nhất.',
    },
  },
  {
    code: 'CONG_NGHE_CN',
    labelVi: 'Công nghệ (Công nghiệp)',
    shortVi: 'CN Công nghiệp',
    hasBank: true,
    defaultTopics: [
      { topicId: 'ky_thuat_dien_ba_pha', titleVi: 'Mạch điện xoay chiều ba pha & Máy biến áp' },
      { topicId: 'dien_tu_so_vi_dieu_khien', titleVi: 'Linh kiện điện tử, Cổng logic số & Điều khiển' },
      { topicId: 'co_khi_che_tao', titleVi: 'Vật liệu cơ khí & Gia công chế tạo' },
    ],
    morningSceneVi: {
      titleVi: 'Dòng điện ổn định đánh thức ngày làm việc mới',
      storyVi:
        'Nắm chắc quan hệ điện áp – dòng điện ba pha và nguyên lý cơ khí qua 1 câu ngắn buổi sáng nhé.',
    },
  },
  {
    code: 'CONG_NGHE_NN',
    labelVi: 'Công nghệ (Nông nghiệp)',
    shortVi: 'CN Nông nghiệp',
    hasBank: true,
    defaultTopics: [
      { topicId: 'dat_trong_va_phan_bon', titleVi: 'Đất trồng, Độ chua pH & Phân bón N-P-K' },
      { topicId: 'cong_nghe_trong_trot_ipm', titleVi: 'Kỹ thuật trồng trọt & Phòng trừ tổng hợp IPM' },
      { topicId: 'lam_nghiep_thuy_san_ben_vung', titleVi: 'Lâm nghiệp & Thủy sản bền vững' },
    ],
    morningSceneVi: {
      titleVi: 'Mầm xanh vươn mình trong nắng sớm',
      storyVi:
        'Hiểu đúng đất trồng, dinh dưỡng N-P-K và kỹ thuật sinh học bền vững qua 1 câu khởi động gọn nhé.',
    },
  },
];

function canonicalClientSubjectCode(code?: string | null): string {
  const norm = (code || 'TOAN').trim().toUpperCase();
  if (norm === 'CONG_NGHE' || norm === 'TECHNOLOGY' || norm === 'TECHNOLOGY_IND') {
    return 'CONG_NGHE_CN';
  }
  if (norm === 'TECHNOLOGY_AGRI') {
    return 'CONG_NGHE_NN';
  }
  return norm;
}

export function getSubjectLabelVi(code?: string | null): string {
  const norm = canonicalClientSubjectCode(code);
  if (norm === 'AUTO') return 'Tự động theo TKB';
  return ALL_THPT_SUBJECTS.find((s) => s.code === norm)?.labelVi || 'Toán';
}

export function getSubjectMeta(code?: string | null): SubjectMetaItem {
  const norm = canonicalClientSubjectCode(code);
  return ALL_THPT_SUBJECTS.find((s) => s.code === norm) || ALL_THPT_SUBJECTS[0];
}

export interface PresetAvatarItem {
  id: string;
  labelVi: string;
  bgHex: string;
  accentHex: string;
}

export const PRESET_AVATARS: PresetAvatarItem[] = [
  { id: 'avatar_sunrise', labelVi: 'Bình minh', bgHex: '#101A30', accentHex: '#F4B95F' },
  { id: 'avatar_cu_meo', labelVi: 'Cú mèo', bgHex: '#126F73', accentHex: '#F7F7F2' },
  { id: 'avatar_cao_giay', labelVi: 'Cáo giấy', bgHex: '#9A5B13', accentHex: '#FDE8C8' },
  { id: 'avatar_ca_chep', labelVi: 'Cá chép', bgHex: '#184E77', accentHex: '#99E2B4' },
  { id: 'avatar_rua_xanh', labelVi: 'Rùa xanh', bgHex: '#1B5E4A', accentHex: '#D8F3DC' },
  { id: 'avatar_may_nho', labelVi: 'Mây nhỏ', bgHex: '#2C3E66', accentHex: '#DCE8FF' },
];

export const STUDY_SELF_LEVELS = [
  { id: 'starter', labelVi: 'Mới bắt đầu', minutesPerDay: 35 },
  { id: 'basic', labelVi: 'Cơ bản', minutesPerDay: 25 },
  { id: 'exam_prep', labelVi: 'Đang ôn thi', minutesPerDay: 30 },
  { id: 'advanced', labelVi: 'Muốn thử thách', minutesPerDay: 25 },
] as const;

export type StudySelfLevelId = (typeof STUDY_SELF_LEVELS)[number]['id'];

export interface DailyStudyPlanItem {
  id: string;
  subjectCode: string;
  subjectLabelVi: string;
  topicId: string;
  titleVi: string;
  reasonVi: string;
  durationMinutes: number;
  completedToday?: boolean;
}

export interface ConfirmedStudyPlan {
  gradeBand: string;
  goalLabel: string;
  confirmedAtIso: string;
  subjectLevels: Record<string, StudySelfLevelId>;
  items: DailyStudyPlanItem[];
}

const PLAN_STORAGE_PREFIX = 'mc_confirmed_study_plan_v1_';
const CUSTOM_AVATAR_PREFIX = 'mc_custom_avatar_data_v1_';
const CAFE_PREFS_KEY = 'mc_cafe_preferences_v1';

export interface CafeUserPreferences {
  heroId: string;
  fpsLimit: 30 | 60;
  graphicsQuality: 'low' | 'medium' | 'high';
  reduceMotion: boolean;
}

export const CAFE_PLAYABLE_HEROES: Array<{ id: string; nameVi: string; roleVi: string }> = [
  { id: 'an-nhien', nameVi: 'An Nhiên', roleVi: 'Học sinh chăm chỉ' },
  { id: 'gia-huy', nameVi: 'Gia Huy', roleVi: 'Bạn đồng hành khối Tự nhiên' },
  { id: 'linh-ban-hoc', nameVi: 'Linh', roleVi: 'Trưởng nhóm giữ chuỗi' },
  { id: 'minh-barista', nameVi: 'Minh Pha Chế', roleVi: 'Chủ quầy Quán Cafe' },
  { id: 'thay-kien-toan', nameVi: 'Thầy Kiên', roleVi: 'Cố vấn môn Toán' },
  { id: 'anh-hai-ly', nameVi: 'Anh Hải', roleVi: 'Cố vấn Vật lí' },
  { id: 'chi-trang-hoa', nameVi: 'Chị Trang', roleVi: 'Cố vấn Hóa học' },
  { id: 'ms-vy-anh', nameVi: 'Cô Vy', roleVi: 'Cố vấn Tiếng Anh' },
  { id: 'ong-hoa-ngu-van', nameVi: 'Bác Hòa', roleVi: 'Cố vấn Ngữ văn' },
  { id: 'anh-nam-sinh', nameVi: 'Anh Nam', roleVi: 'Cố vấn Sinh học' },
  { id: 'bac-minh-su', nameVi: 'Bác Minh', roleVi: 'Cố vấn Lịch sử' },
  { id: 'co-ha-dia', nameVi: 'Cô Hà', roleVi: 'Cố vấn Địa lí' },
  { id: 'anh-khoa-it', nameVi: 'Anh Khoa', roleVi: 'Cố vấn Tin học' },
  { id: 'coach-an-dgnl', nameVi: 'Huấn luyện viên An', roleVi: 'Cố vấn tổng hợp' },
];

export function loadCafePreferences(): CafeUserPreferences {
  try {
    const raw = localStorage.getItem(CAFE_PREFS_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as Partial<CafeUserPreferences>;
      return {
        heroId: parsed.heroId || 'an-nhien',
        fpsLimit: parsed.fpsLimit === 30 ? 30 : 60,
        graphicsQuality: parsed.graphicsQuality || 'high',
        reduceMotion: Boolean(parsed.reduceMotion),
      };
    }
  } catch {
    // ignore
  }
  return {
    heroId: 'an-nhien',
    fpsLimit: 60,
    graphicsQuality: 'high',
    reduceMotion: false,
  };
}

export function saveCafePreferences(prefs: CafeUserPreferences): void {
  try {
    localStorage.setItem(CAFE_PREFS_KEY, JSON.stringify(prefs));
  } catch {
    // ignore
  }
}

export function generateDraftStudyPlan(params: {
  gradeBand: string;
  selectedSubjects: string[];
  subjectLevels: Record<string, StudySelfLevelId>;
  goalLabel: string;
  curriculumTopics?: Record<string, string>;
}): DailyStudyPlanItem[] {
  const subjects = params.selectedSubjects.length > 0 ? params.selectedSubjects : ['TOAN', 'NGU_VAN', 'TIENG_ANH'];
  return subjects.slice(0, 5).map((code, idx) => {
    const meta = getSubjectMeta(code);
    const levelId = params.subjectLevels[code] || 'basic';
    const levelObj = STUDY_SELF_LEVELS.find((l) => l.id === levelId) || STUDY_SELF_LEVELS[1];
    const firstTopic = meta.defaultTopics[0];
    const syncedTopicTitle = params.curriculumTopics?.[code] || firstTopic.titleVi;
    const reasonMap: Record<StudySelfLevelId, string> = {
      starter: 'Nắm chắc khái niệm cốt lõi & làm 3 câu nhận biết mỗi ngày',
      basic: 'Ôn theo bài trên lớp & rèn phản xạ giải nhanh',
      exam_prep: 'Luyện đề 3 phần bấm giờ & ghi sổ tay lỗi sai',
      advanced: 'Thử sức câu vận dụng thực tế & giải thích lại cho nhóm',
    };
    return {
      id: `plan_${code}_${idx}`,
      subjectCode: code,
      subjectLabelVi: meta.labelVi,
      topicId: firstTopic.topicId,
      titleVi: `${meta.labelVi}: ${syncedTopicTitle}`,
      reasonVi: reasonMap[levelId],
      durationMinutes: levelObj.minutesPerDay,
      completedToday: false,
    };
  });
}

export function loadConfirmedStudyPlan(userId: string): ConfirmedStudyPlan | null {
  if (!userId) return null;
  try {
    const raw = localStorage.getItem(`${PLAN_STORAGE_PREFIX}${userId}`);
    if (!raw) return null;
    return JSON.parse(raw) as ConfirmedStudyPlan;
  } catch {
    return null;
  }
}

export function saveConfirmedStudyPlan(userId: string, plan: ConfirmedStudyPlan | null): void {
  if (!userId) return;
  try {
    if (!plan) {
      localStorage.removeItem(`${PLAN_STORAGE_PREFIX}${userId}`);
    } else {
      localStorage.setItem(`${PLAN_STORAGE_PREFIX}${userId}`, JSON.stringify(plan));
    }
  } catch {
    // ignore
  }
}

export function normalizeAvatarId(raw?: string | null): string {
  const clean = (raw || '').trim();
  if (!clean) return 'avatar_sunrise';
  return clean.startsWith('avatar_') ? clean : `avatar_${clean}`;
}

export async function compressAvatarImageFile(file: File): Promise<string> {
  const rawDataUrl = await new Promise<string>((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Không đọc được ảnh tải lên.'));
    reader.readAsDataURL(file);
  });
  if (!rawDataUrl.startsWith('data:image/')) {
    throw new Error('Vui lòng chọn đúng tệp hình ảnh.');
  }
  if (typeof document === 'undefined' || typeof Image === 'undefined') {
    return rawDataUrl;
  }
  return new Promise<string>((resolve) => {
    const img = new Image();
    img.onload = () => {
      try {
        const target = 160;
        const canvas = document.createElement('canvas');
        canvas.width = target;
        canvas.height = target;
        const ctx = canvas.getContext('2d');
        if (!ctx) {
          resolve(rawDataUrl);
          return;
        }
        const side = Math.min(img.width || target, img.height || target);
        const sx = Math.max(0, Math.floor(((img.width || target) - side) / 2));
        const sy = Math.max(0, Math.floor(((img.height || target) - side) / 2));
        ctx.fillStyle = '#101A30';
        ctx.fillRect(0, 0, target, target);
        ctx.drawImage(img, sx, sy, side, side, 0, 0, target, target);
        const compressed = canvas.toDataURL('image/jpeg', 0.84);
        resolve(compressed && compressed.startsWith('data:image/') ? compressed : rawDataUrl);
      } catch {
        resolve(rawDataUrl);
      }
    };
    img.onerror = () => resolve(rawDataUrl);
    img.src = rawDataUrl;
  });
}

export function computeTimetableWakeSuggestion(
  slots: Array<{
    weekday: number;
    position?: number;
    topicId?: string;
    timeHhMm?: string;
    title?: string;
    subjectCode?: string;
  }>,
  targetWeekday?: number,
  prepPlusCommuteMins = 75
): {
  suggestedHhMm: string;
  suggestedTime: string;
  firstClassLabelVi: string;
  reasonVi: string;
  firstSubjectCode: string;
} | null {
  if (!slots || slots.length === 0) return null;
  const effWeekday =
    typeof targetWeekday === 'number'
      ? targetWeekday
      : (() => {
          const tmr = (new Date().getDay() % 7) + 1;
          return slots.some((s) => s.weekday === tmr) ? tmr : slots[0].weekday;
        })();
  const daySlots = slots
    .filter((s) => s.weekday === effWeekday)
    .sort((a, b) => (a.position ?? 0) - (b.position ?? 0));
  if (daySlots.length === 0) return null;
  let earliestMins = 24 * 60;
  let earliestSlot = daySlots[0];
  for (const sl of daySlots) {
    const m = (sl.title || sl.timeHhMm || '').match(/(\d{1,2})[:h](\d{2})/);
    const posOffset = Math.max(0, Number(sl.position ?? 0)) * 45;
    const defaultMins = 7 * 60 + posOffset;
    const hhmm = m
      ? `${m[1].padStart(2, '0')}:${m[2]}`
      : sl.timeHhMm ||
        `${String(Math.floor(defaultMins / 60)).padStart(2, '0')}:${String(
          defaultMins % 60
        ).padStart(2, '0')}`;
    const [rH, rM] = hhmm.split(':');
    const mins = (Number(rH) || 7) * 60 + (Number(rM) || 0);
    if (mins >= 300 && mins < earliestMins) {
      earliestMins = mins;
      earliestSlot = sl;
    }
  }
  if (earliestMins >= 24 * 60) {
    earliestMins = 7 * 60;
  }
  const wakeMins = Math.max(4 * 60 + 30, earliestMins - prepPlusCommuteMins);
  const hh = String(Math.floor(wakeMins / 60)).padStart(2, '0');
  const mm = String(wakeMins % 60).padStart(2, '0');
  const suggestedTime = `${hh}:${mm}`;
  const firstSubjectCode = earliestSlot.subjectCode || 'TOAN';
  const subjVi = getSubjectLabelVi(firstSubjectCode);
  const firstClassLabelVi = earliestSlot.title || `Tiết đầu môn ${subjVi}`;
  return {
    suggestedHhMm: suggestedTime,
    suggestedTime,
    firstClassLabelVi,
    reasonVi: firstClassLabelVi,
    firstSubjectCode,
  };
}

export function loadCustomAvatarDataUrl(userId: string): string | null {
  if (!userId) return null;
  try {
    return localStorage.getItem(`${CUSTOM_AVATAR_PREFIX}${userId}`);
  } catch {
    return null;
  }
}

export function saveCustomAvatarDataUrl(userId: string, dataUrl: string | null): void {
  if (!userId) return;
  try {
    if (!dataUrl) {
      localStorage.removeItem(`${CUSTOM_AVATAR_PREFIX}${userId}`);
    } else {
      localStorage.setItem(`${CUSTOM_AVATAR_PREFIX}${userId}`, dataUrl);
    }
  } catch {
    // ignore
  }
}

export function computeRecommendedBedtimes(wakeTimeHhMm: string): {
  fiveCyclesHhMm: string;
  sixCyclesHhMm: string;
  noteVi: string;
} {
  const [rawH, rawM] = (wakeTimeHhMm || '06:00').split(':');
  const h = Number.isFinite(Number(rawH)) ? Number(rawH) : 6;
  const m = Number.isFinite(Number(rawM)) ? Number(rawM) : 0;
  const wakeTotal = h * 60 + m;
  // +15 phút thời gian chìm vào giấc ngủ + 5 chu kỳ (450p) hoặc 6 chu kỳ (540p)
  const fmt = (mins: number) => {
    const wrapped = ((mins % 1440) + 1440) % 1440;
    const hh = String(Math.floor(wrapped / 60)).padStart(2, '0');
    const mm = String(wrapped % 60).padStart(2, '0');
    return `${hh}:${mm}`;
  };
  const six = fmt(wakeTotal - 555);
  const five = fmt(wakeTotal - 465);
  const earlyWarning =
    h < 5
      ? 'Giờ dậy trước 05:00 khá sớm — học sinh THPT nên ngủ đủ 8–9 tiếng để giữ trí nhớ tốt thay vì thức khuya dậy sớm.'
      : `Để dậy lúc ${wakeTimeHhMm} tỉnh táo và đủ giấc (7g30p – 9g), bạn nên lên giường lúc ${six} hoặc ${five}.`;
  return {
    fiveCyclesHhMm: five,
    sixCyclesHhMm: six,
    noteVi: earlyWarning,
  };
}
