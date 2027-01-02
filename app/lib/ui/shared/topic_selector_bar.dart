import 'package:flutter/material.dart';

import '../core/theme/mindclock_theme.dart';
import '../core/widgets/mindclock_cards.dart';

class CurriculumTopicOption {
  const CurriculumTopicOption({
    required this.topicId,
    required this.titleVi,
    this.masteryPercent = 30,
    this.isRecommendedWeak = false,
  });

  final String topicId;
  final String titleVi;
  final int masteryPercent;
  final bool isRecommendedWeak;
}

class TopicSelectorBar extends StatelessWidget {
  const TopicSelectorBar({
    super.key,
    required this.gradeLevel,
    required this.subjectCode,
    required this.topicId,
    required this.onGradeChanged,
    required this.onSubjectChanged,
    required this.onTopicChanged,
  });

  final int gradeLevel;
  final String subjectCode;
  final String topicId;
  final ValueChanged<int> onGradeChanged;
  final ValueChanged<String> onSubjectChanged;
  final ValueChanged<String> onTopicChanged;

  static const List<({String code, String labelVi})> allSubjects =
      <({String code, String labelVi})>[
    (code: 'TOAN', labelVi: 'Toán'),
    (code: 'VAT_LY', labelVi: 'Vật lí'),
    (code: 'HOA_HOC', labelVi: 'Hóa học'),
    (code: 'SINH_HOC', labelVi: 'Sinh học'),
    (code: 'NGU_VAN', labelVi: 'Ngữ văn'),
    (code: 'TIENG_ANH', labelVi: 'Tiếng Anh'),
    (code: 'LICH_SU', labelVi: 'Lịch sử'),
    (code: 'DIA_LY', labelVi: 'Địa lí'),
    (code: 'TIN_HOC', labelVi: 'Tin học'),
    (code: 'GDKT_PL', labelVi: 'Kinh tế & Pháp luật'),
    (code: 'CONG_NGHE_CN', labelVi: 'Công nghệ (Công nghiệp)'),
    (code: 'CONG_NGHE_NN', labelVi: 'Công nghệ (Nông nghiệp)'),
  ];

  static const Map<String, List<CurriculumTopicOption>> topicsBySubject =
      <String, List<CurriculumTopicOption>>{
    'TOAN': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'khao_sat_ham_so',
        titleVi: 'Đạo hàm & khảo sát',
        masteryPercent: 25,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'nguyen_ham_tich_phan',
        titleVi: 'Nguyên hàm & tích phân',
        masteryPercent: 35,
      ),
      CurriculumTopicOption(
        topicId: 'vecto_khong_gian_oxyz',
        titleVi: 'Vectơ & Oxyz',
        masteryPercent: 40,
      ),
      CurriculumTopicOption(
        topicId: 'xac_suat_co_dieu_kien',
        titleVi: 'Xác suất có điều kiện',
        masteryPercent: 30,
      ),
    ],
    'VAT_LY': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'vat_ly_nhiet',
        titleVi: 'Vật lí nhiệt',
        masteryPercent: 25,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'khi_ly_tuong',
        titleVi: 'Khí lí tưởng',
        masteryPercent: 40,
      ),
      CurriculumTopicOption(
        topicId: 'tu_truong_cam_ung',
        titleVi: 'Từ trường & cảm ứng',
        masteryPercent: 35,
      ),
    ],
    'HOA_HOC': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'este_lipid',
        titleVi: 'Ester – Lipid',
        masteryPercent: 25,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'carbohydrate',
        titleVi: 'Carbohydrate',
        masteryPercent: 45,
      ),
      CurriculumTopicOption(
        topicId: 'dien_hoa_kim_loai',
        titleVi: 'Pin điện & điện phân',
        masteryPercent: 30,
      ),
    ],
    'SINH_HOC': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'di_truyen_phan_tu',
        titleVi: 'Di truyền phân tử',
        masteryPercent: 30,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'tien_hoa_sinh_thai',
        titleVi: 'Tiến hóa & sinh thái',
        masteryPercent: 45,
      ),
    ],
    'NGU_VAN': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'doc_hieu_nghi_luan',
        titleVi: 'Đọc hiểu & nghị luận',
        masteryPercent: 40,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'tac_pham_van_hoc',
        titleVi: 'Phân tích tác phẩm',
        masteryPercent: 45,
      ),
    ],
    'TIENG_ANH': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'grammar_inversion',
        titleVi: 'Đảo ngữ & mệnh đề',
        masteryPercent: 30,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'leaflet_cloze',
        titleVi: 'Đọc điền & đọc hiểu',
        masteryPercent: 45,
      ),
    ],
    'LICH_SU': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'lich_su_the_gioi',
        titleVi: 'Trật tự thế giới sau 1945',
        masteryPercent: 35,
      ),
      CurriculumTopicOption(
        topicId: 'lich_su_viet_nam',
        titleVi: 'Kháng chiến & đổi mới',
        masteryPercent: 30,
        isRecommendedWeak: true,
      ),
    ],
    'DIA_LY': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'dia_ly_tu_nhien',
        titleVi: 'Địa lí tự nhiên Việt Nam',
        masteryPercent: 40,
      ),
      CurriculumTopicOption(
        topicId: 'dia_ly_kinh_te',
        titleVi: 'Kinh tế vùng & biểu đồ',
        masteryPercent: 30,
        isRecommendedWeak: true,
      ),
    ],
    'TIN_HOC': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'mang_va_web',
        titleVi: 'Mạng máy tính & HTML',
        masteryPercent: 45,
      ),
      CurriculumTopicOption(
        topicId: 'thuat_toan_csdl',
        titleVi: 'Thuật toán & CSDL',
        masteryPercent: 30,
        isRecommendedWeak: true,
      ),
    ],
    'GDKT_PL': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'tang_truong_kinh_te',
        titleVi: 'Tăng trưởng & bảo hiểm',
        masteryPercent: 40,
      ),
      CurriculumTopicOption(
        topicId: 'phap_luat_quyen_cong_dan',
        titleVi: 'Quyền & nghĩa vụ công dân',
        masteryPercent: 35,
        isRecommendedWeak: true,
      ),
    ],
    'CONG_NGHE_CN': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'ky_thuat_dien_ba_pha',
        titleVi: 'Mạch điện ba pha',
        masteryPercent: 25,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'dien_gia_dinh_an_toan',
        titleVi: 'An toàn điện gia đình',
        masteryPercent: 40,
      ),
    ],
    'CONG_NGHE_NN': <CurriculumTopicOption>[
      CurriculumTopicOption(
        topicId: 'moi_truong_nuoi_thuy_san',
        titleVi: 'Môi trường nước & thủy sản',
        masteryPercent: 25,
        isRecommendedWeak: true,
      ),
      CurriculumTopicOption(
        topicId: 'lam_nghiep_ben_vung',
        titleVi: 'Lâm nghiệp bền vững',
        masteryPercent: 40,
      ),
    ],
  };

  static List<CurriculumTopicOption> topicsFor(String code) =>
      topicsBySubject[code] ?? topicsBySubject['TOAN']!;

  static String subjectLabelFor(String code) {
    for (final ({String code, String labelVi}) item in allSubjects) {
      if (item.code == code) return item.labelVi;
    }
    return 'Toán';
  }

  @override
  Widget build(BuildContext context) {
    final MindClockTheme mc = context.mc;
    final List<CurriculumTopicOption> topics = topicsFor(subjectCode);
    final String safeSubject = allSubjects.any((s) => s.code == subjectCode)
        ? subjectCode
        : 'TOAN';
    final int safeGrade = const <int>[10, 11, 12].contains(gradeLevel)
        ? gradeLevel
        : 12;

    return MindClockCard(
      key: const ValueKey<String>('t223-topic-selector-bar'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Chọn lộ trình ôn tập', style: mc.bodyStrongStyle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const <int>[10, 11, 12].map((int g) {
              final bool selected = g == safeGrade;
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: ChoiceChip(
                  key: ValueKey<String>('topic-grade-$g'),
                  label: Text('Lớp $g'),
                  selected: selected,
                  selectedColor: mc.primarySoft,
                  labelStyle: mc.chipLabelStyle.copyWith(
                    color: selected ? mc.primary : mc.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(color: selected ? mc.primary : mc.outline),
                  onSelected: (_) => onGradeChanged(g),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Môn học (đủ 12 môn)',
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: mc.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: mc.outline),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const ValueKey<String>('topic-subject-dropdown'),
                isExpanded: true,
                value: safeSubject,
                style: mc.bodyStyle,
                dropdownColor: mc.surface,
                items: allSubjects
                    .map(
                      (({String code, String labelVi}) s) =>
                          DropdownMenuItem<String>(
                        value: s.code,
                        child: Text(
                          s.labelVi,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? next) {
                  if (next == null) return;
                  onSubjectChanged(next);
                  final List<CurriculumTopicOption> nextList = topicsFor(next);
                  onTopicChanged(
                    nextList.isNotEmpty ? nextList.first.topicId : '',
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: topics.map((CurriculumTopicOption t) {
              final bool selected = topicId == t.topicId;
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: ChoiceChip(
                  key: ValueKey<String>('topic-chip-${t.topicId}'),
                  label: Text(
                    t.isRecommendedWeak
                        ? '★ ${t.titleVi} (${t.masteryPercent}%)'
                        : '${t.titleVi} (${t.masteryPercent}%)',
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: selected,
                  selectedColor: mc.sunriseSoft,
                  labelStyle: mc.chipLabelStyle.copyWith(
                    color: mc.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(color: selected ? mc.sunrise : mc.outline),
                  onSelected: (_) => onTopicChanged(t.topicId),
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}
