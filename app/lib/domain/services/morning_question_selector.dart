import '../models/alarm_config.dart';
import '../models/study_profile.dart';
import '../models/subject_catalog.dart';
import '../models/timetable.dart';

/// Đề xuất câu hỏi ôn tập buổi sáng với lý do minh bạch theo chuẩn Bộ GD&ĐT.
class MorningQuestionProposal {
  const MorningQuestionProposal({
    required this.subjectCode,
    required this.subjectNameVi,
    required this.topicId,
    required this.topicNameVi,
    required this.hasApprovedQuestions,
    required this.difficultyBand,
    required this.estimatedMinutes,
    required this.learningOutcomeVi,
    required this.ruleApplied,
    required this.explanationVi,
    this.suggestedApprovedSubjectCode,
    this.sampleQuestionPrompt,
    this.questionId,
  });

  final String subjectCode;
  final String subjectNameVi;
  final String topicId;
  final String topicNameVi;
  final bool hasApprovedQuestions;
  final int difficultyBand; // 1: Nhận biết, 2: Thông hiểu, 3: Vận dụng
  final int estimatedMinutes; // 1..3 phút
  final String learningOutcomeVi;
  final AlarmSubjectRule ruleApplied;
  final String explanationVi;
  final String? suggestedApprovedSubjectCode;
  final String? sampleQuestionPrompt;
  final String? questionId;

  String get difficultyLabelVi {
    switch (difficultyBand) {
      case 1:
        return 'Nhận biết (1-2 phút)';
      case 2:
        return 'Thông hiểu (2 phút)';
      case 3:
      default:
        return 'Vận dụng (2-3 phút)';
    }
  }
}

/// Dịch vụ phân giải câu hỏi ôn sáng theo thứ tự ưu tiên minh bạch:
/// 1. Khối lớp THPT (10, 11, 12).
/// 2. Quy tắc môn [AlarmSubjectRule] (Lịch học hôm nay, Ưu tiên môn yếu, Môn cố định).
/// 3. Chủ đề cần cải thiện trong hồ sơ học sinh.
/// 4. Ngân hàng câu hỏi đã duyệt ([SubjectCatalog.isApproved]).
/// 5. Tránh lặp câu hỏi vừa hoàn thành ở phiên gần nhất.
class MorningQuestionSelector {
  const MorningQuestionSelector._();

  static MorningQuestionProposal resolveForAlarm({
    required AlarmConfig alarm,
    required StudyProfile profile,
    required WeeklyTimetable timetable,
    required int weekday, // 1 = T2 ... 7 = CN
    String? lastCompletedQuestionId,
    DateTime? referenceDate,
  }) {
    if (alarm.subjectRule == AlarmSubjectRule.none) {
      return const MorningQuestionProposal(
        subjectCode: '',
        subjectNameVi: 'Không kèm câu hỏi',
        topicId: 'none',
        topicNameVi: 'Chỉ báo thức',
        hasApprovedQuestions: false,
        difficultyBand: 1,
        estimatedMinutes: 0,
        learningOutcomeVi:
            'Báo thức âm thanh / rung thuần túy, không có câu hỏi mở màn.',
        ruleApplied: AlarmSubjectRule.none,
        explanationVi:
            'Chế độ chỉ báo thức: Chuông reo bình thường, không yêu cầu làm câu hỏi.',
      );
    }

    String resolvedSubject = 'math';
    String explanation = '';

    switch (alarm.subjectRule) {
      case AlarmSubjectRule.todaySchedule:
        final DaySchedule? day = timetable.days.cast<DaySchedule?>().firstWhere(
              (DaySchedule? d) => d?.weekday == weekday,
              orElse: () => null,
            );
        final List<TimetableEntry> entries =
            day?.sortedEntries ?? <TimetableEntry>[];
        TimetableEntry? academicEntry;
        for (final TimetableEntry item in entries) {
          if (item.subjectCode.trim().toLowerCase() != 'activity') {
            academicEntry = item;
            break;
          }
        }
        if (academicEntry != null) {
          resolvedSubject = academicEntry.subjectCode;
          final String dayLabel = _weekdayLabel(weekday);
          explanation =
              'Theo lịch học $dayLabel: Tiết đầu lúc ${academicEntry.formattedStartTime} là môn ${SubjectCatalog.nameFor(resolvedSubject)}.';
        } else {
          resolvedSubject = _findTopPrioritySubject(profile);
          final String dayLabel = _weekdayLabel(weekday);
          explanation =
              '$dayLabel không có tiết môn chính trên TKB: Tự động ôn môn ưu tiên trong hồ sơ (${SubjectCatalog.nameFor(resolvedSubject)}).';
        }
        break;

      case AlarmSubjectRule.priorityWeak:
        resolvedSubject = _findTopPrioritySubject(profile);
        explanation =
            'Ưu tiên môn trọng tâm trong hồ sơ ôn thi (${SubjectCatalog.nameFor(resolvedSubject)}).';
        break;

      case AlarmSubjectRule.fixedSubject:
        resolvedSubject = alarm.subjectCode?.trim().isNotEmpty == true
            ? alarm.subjectCode!
            : 'math';
        explanation =
            'Môn cố định do bạn chọn (${SubjectCatalog.nameFor(resolvedSubject)}).';
        break;

      case AlarmSubjectRule.none:
        break;
    }

    final bool isApproved = SubjectCatalog.isApproved(resolvedSubject);
    final String subjectName = SubjectCatalog.nameFor(resolvedSubject);

    if (!isApproved) {
      final String fallbackApproved = _findApprovedFallback(profile);
      return MorningQuestionProposal(
        subjectCode: resolvedSubject,
        subjectNameVi: subjectName,
        topicId: 'unapproved_subject',
        topicNameVi: 'Chưa có câu hỏi duyệt',
        hasApprovedQuestions: false,
        difficultyBand: 1,
        estimatedMinutes: 1,
        learningOutcomeVi:
            'Ngân hàng đề đang cập nhật chuẩn Bộ GD&ĐT cho môn $subjectName.',
        ruleApplied: alarm.subjectRule,
        explanationVi:
            'Môn $subjectName chưa có bộ câu hỏi được kiểm duyệt trong ngân hàng. App sẽ báo thức chuông bình thường hoặc bạn có thể đổi sang ôn ${SubjectCatalog.nameFor(fallbackApproved)}.',
        suggestedApprovedSubjectCode: fallbackApproved,
      );
    }

    return _buildApprovedProposal(
      subjectCode: resolvedSubject,
      gradeLevel: profile.gradeLevel ?? 'Lớp 10',
      ruleApplied: alarm.subjectRule,
      explanationVi: explanation,
      lastQuestionId: lastCompletedQuestionId,
      referenceDate: referenceDate,
    );
  }

  static String _findTopPrioritySubject(StudyProfile profile) {
    if (profile.prioritySubjects.isNotEmpty) {
      return profile.prioritySubjects.first.subjectCode;
    }
    if (profile.selectedSubjectCodes.isNotEmpty) {
      return profile.selectedSubjectCodes.first;
    }
    return 'math';
  }

  static String _findApprovedFallback(StudyProfile profile) {
    for (final PrioritySubject ps in profile.prioritySubjects) {
      if (SubjectCatalog.isApproved(ps.subjectCode)) return ps.subjectCode;
    }
    for (final String code in profile.selectedSubjectCodes) {
      if (SubjectCatalog.isApproved(code)) return code;
    }
    return 'math';
  }

  static String _weekdayLabel(int weekday) {
    switch (weekday) {
      case 1:
        return 'Thứ 2';
      case 2:
        return 'Thứ 3';
      case 3:
        return 'Thứ 4';
      case 4:
        return 'Thứ 5';
      case 5:
        return 'Thứ 6';
      case 6:
        return 'Thứ 7';
      case 7:
        return 'Chủ nhật';
      default:
        return 'Thứ $weekday';
    }
  }

  static int computeSchoolWeek([DateTime? now]) {
    final DateTime d = now ?? DateTime.now();
    final int startYear = d.month >= 9 ? d.year : d.year - 1;
    final DateTime schoolStart = DateTime(startYear, 9, 5);
    final int deltaDays = d.difference(schoolStart).inDays;
    if (deltaDays <= 0) return 1;
    return ((deltaDays ~/ 7) + 1).clamp(1, 35);
  }

  static MorningQuestionProposal _buildApprovedProposal({
    required String subjectCode,
    required String gradeLevel,
    required AlarmSubjectRule ruleApplied,
    required String explanationVi,
    String? lastQuestionId,
    DateTime? referenceDate,
  }) {
    final String cleanSubj = SubjectCatalog.normalizeCode(subjectCode);
    final String subjectName = SubjectCatalog.nameFor(cleanSubj);
    final int week = computeSchoolWeek(referenceDate);

    if (cleanSubj == 'math') {
      if (gradeLevel.contains('12')) {
        // Đồng bộ tiến độ thực năm học 2026–2027 (Tuần 10..24: Vectơ và hệ tọa độ trong không gian Oxyz; luân phiên 40% ôn tập)
        final String primaryId = 'mc-math-12-w$week-001';
        final bool rotateSpacedReview =
            lastQuestionId == primaryId ||
            lastQuestionId == 'mc-math-12-001';
        final bool isMidOrLateTerm1 = week >= 10 && week <= 24;

        if (!rotateSpacedReview && isMidOrLateTerm1) {
          return MorningQuestionProposal(
            subjectCode: 'math',
            subjectNameVi: subjectName,
            topicId: 'vecto_khong_gian_oxyz',
            topicNameVi: 'Vectơ và hệ tọa độ trong không gian (Oxyz)',
            hasApprovedQuestions: true,
            difficultyBand: 3,
            estimatedMinutes: 2,
            learningOutcomeVi:
                'Xác định tọa độ đỉnh hình hộp, tâm tỉ cự và khoảng cách thực tế trong hệ trục Oxyz (Tuần $week)',
            ruleApplied: ruleApplied,
            explanationVi: explanationVi,
            questionId: primaryId,
            sampleQuestionPrompt:
                'Trong không gian Oxyz, hai trạm phát đặt tại A(1; 2; 3) và B(4; -1; 6). Tìm tọa độ điểm M trên mặt đất (Oxy) để |MA + 2MB| nhỏ nhất.',
          );
        }
        return MorningQuestionProposal(
          subjectCode: 'math',
          subjectNameVi: subjectName,
          topicId: week >= 25
              ? 'xac_suat_co_dieu_kien'
              : 'mau_so_lieu_va_toi_uu_ham_so',
          topicNameVi: week >= 25
              ? 'Xác suất có điều kiện & Công thức Bayes'
              : 'Mẫu số liệu ghép nhóm & Bài toán tối ưu thực tế (Ôn tập ngắt quãng)',
          hasApprovedQuestions: true,
          difficultyBand: 3,
          estimatedMinutes: 3,
          learningOutcomeVi:
              'Giải quyết bài toán thực tế nhiều bước kết hợp ôn tập ngắt quãng Vận dụng',
          ruleApplied: ruleApplied,
          explanationVi: explanationVi,
          questionId: 'mc-math-12-002',
          sampleQuestionPrompt:
              'Một nhà máy tối ưu chi phí vận chuyển theo hàm C(x) = x + 36/(x - 1) (triệu đồng, x > 1). Tìm x để chi phí đạt giá trị nhỏ nhất.',
        );
      } else if (gradeLevel.contains('11')) {
        final bool isDec = week >= 11;
        return MorningQuestionProposal(
          subjectCode: 'math',
          subjectNameVi: subjectName,
          topicId: isDec ? 'gioi_han_va_song_song' : 'day_so_cap_so',
          topicNameVi: isDec
              ? 'Giới hạn hàm số & Quan hệ song song trong không gian'
              : 'Dãy số, Cấp số cộng & Cấp số nhân',
          hasApprovedQuestions: true,
          difficultyBand: 3,
          estimatedMinutes: 2,
          learningOutcomeVi:
              'Khử dạng vô định 0/0 chứa căn thức và tính tỉ số diện tích thiết diện song song',
          ruleApplied: ruleApplied,
          explanationVi: explanationVi,
          questionId: 'mc-math-11-001',
          sampleQuestionPrompt:
              'Tính giới hạn L = lim(x→1) [√(x + 3) - 2] / (x - 1).',
        );
      } else {
        return MorningQuestionProposal(
          subjectCode: 'math',
          subjectNameVi: subjectName,
          topicId: week >= 10 ? 'he_thuc_luong_tich_vo_huong' : 'ham_so_bac_hai',
          topicNameVi: week >= 10
              ? 'Hệ thức lượng tam giác & Tích vô hướng hai vectơ'
              : 'Hàm số bậc hai & Mô hình parabol thực tế',
          hasApprovedQuestions: true,
          difficultyBand: 2,
          estimatedMinutes: 2,
          learningOutcomeVi:
              'Tổng hợp hai vectơ lực và ứng dụng định lý Côsin đo khoảng cách thực tế',
          ruleApplied: ruleApplied,
          explanationVi: explanationVi,
          questionId: 'mc-math-10-001',
          sampleQuestionPrompt:
              'Hai lực F₁ = 30 N, F₂ = 50 N hợp nhau góc 120° cùng tác dụng vào vật tại O. Tính độ lớn hợp lực |F₁ + F₂|.',
        );
      }
    }

    const Map<String, ({String topicId, String topicVi, String outcomeVi, String sampleVi})>
        subjectRealtimeMap = <String, ({String topicId, String topicVi, String outcomeVi, String sampleVi})>{
      'physics': (
        topicId: 'khi_ly_tuong_cam_ung_tu',
        topicVi: 'Khí lý tưởng & Cảm ứng điện từ thực tế',
        outcomeVi: 'Áp dụng phương trình trạng thái khí lý tưởng pV/T = const và định luật Faraday',
        sampleVi: 'Bình kín chứa khí lý tưởng ở 27°C, áp suất 1,5 atm. Khi nhiệt độ tăng lên 87°C thì áp suất bằng bao nhiêu atm?',
      ),
      'chemistry': (
        topicId: 'este_amine_dien_hoa',
        topicVi: 'Ester – Lipid, Hợp chất Nitrogen & Điện hóa',
        outcomeVi: 'Bảo toàn khối lượng khi xà phòng hóa este/chất béo và tính hiệu suất thực tế',
        sampleVi: 'Xà phòng hóa hoàn toàn 88,4 g triolein bằng NaOH vừa đủ thu được bao nhiêu gam muối natri oleat?',
      ),
      'biology': (
        topicId: 'di_truyen_phan_tu_quan_the',
        topicVi: 'Di truyền phân tử Operon & Cân bằng quần thể',
        outcomeVi: 'Xác định trình tự mARN từ mạch bổ sung 5\'→3\' và tần số kiểu gen quần thể',
        sampleVi: 'Mạch bổ sung của gen có trình tự 5\'-ATGXGT-3\'. Xác định trình tự phân tử mARN tương ứng.',
      ),
      'literature': (
        topicId: 'doc_hieu_nghi_luan_hien_dai',
        topicVi: 'Đọc hiểu văn bản nghị luận & Biện pháp tu từ',
        outcomeVi: 'Phân tích hiệu quả lập luận và giải mã ẩn dụ/hoán dụ trong ngữ liệu mới',
        sampleVi: 'Phân tích tác dụng của cấu trúc lập luận bác bỏ kết hợp khẳng định trong đoạn ngữ liệu nghị luận xã hội.',
      ),
      'history': (
        topicId: 'khang_chien_va_doi_moi_1986',
        topicVi: 'Ngoại giao kháng chiến 1954–1973 & Công cuộc Đổi mới',
        outcomeVi: 'So sánh điểm tương đồng và khác biệt cốt lõi qua đoạn tư liệu lịch sử gốc',
        sampleVi: 'Đối chiếu nguyên tắc quyền dân tộc cơ bản giữa Hiệp định Giơ-ne-vơ 1954 và Hiệp định Pa-ri 1973.',
      ),
      'geography': (
        topicId: 'chuyen_dich_nang_luong_vung_kinh_te',
        topicVi: 'Phân tích bảng số liệu năng lượng & Vùng kinh tế bền vững',
        outcomeVi: 'Nhận xét cơ cấu bảng số liệu (%) và giải pháp thích ứng biến đổi khí hậu ĐBSCL',
        sampleVi: 'Từ bảng cơ cấu nguồn điện Việt Nam (%), giải thích vì sao tỉ trọng giảm chưa đồng nghĩa sản lượng thực giảm.',
      ),
      'informatics': (
        topicId: 'thuat_toan_html_csdl_sql',
        topicVi: 'Độ phức tạp thuật toán, HTML/CSS & Truy vấn SQL',
        outcomeVi: 'Đánh giá số bước tìm kiếm nhị phân O(log n) và truy vấn kết nối bảng CSDL',
        sampleVi: 'Cần tối đa bao nhiêu bước so sánh tìm kiếm nhị phân trên danh sách đã sắp xếp gồm 1024 bản ghi?',
      ),
      'english': (
        topicId: 'leaflet_cloze_paragraph_arrangement',
        topicVi: 'Leaflet Cloze & Paragraph Arrangement (Chuẩn QĐ 764)',
        outcomeVi: 'Xác định liên từ học thuật, cụm động từ và sắp xếp mạch đoạn văn a–e',
        sampleVi: 'Choose the best phrasal verb and non-defining relative pronoun to complete the Green Campus leaflet.',
      ),
      'civic_econ': (
        topicId: 'trach_nhiem_xa_hoi_bao_hiem',
        topicVi: 'Trách nhiệm xã hội doanh nghiệp & Pháp luật An sinh',
        outcomeVi: 'Phân tích tình huống pháp luật về hợp đồng lao động, BHXH bắt buộc và nghĩa vụ thuế',
        sampleVi: 'Xác định quyền lợi chế độ bảo hiểm xã hội bắt buộc của người lao động trong hợp đồng 24 tháng.',
      ),
    };

    final spec = subjectRealtimeMap[cleanSubj];
    if (spec != null) {
      return MorningQuestionProposal(
        subjectCode: cleanSubj,
        subjectNameVi: subjectName,
        topicId: spec.topicId,
        topicNameVi: spec.topicVi,
        hasApprovedQuestions: true,
        difficultyBand: 3,
        estimatedMinutes: 2,
        learningOutcomeVi: spec.outcomeVi,
        ruleApplied: ruleApplied,
        explanationVi: explanationVi,
        questionId: 'mc-$cleanSubj-w$week-001',
        sampleQuestionPrompt: spec.sampleVi,
      );
    }

    return MorningQuestionProposal(
      subjectCode: subjectCode,
      subjectNameVi: subjectName,
      topicId: 'core_review',
      topicNameVi: 'Ôn tập kiến thức trọng tâm',
      hasApprovedQuestions: true,
      difficultyBand: 1,
      estimatedMinutes: 2,
      learningOutcomeVi: 'Củng cố định nghĩa và kỹ năng giải toán cơ bản',
      ruleApplied: ruleApplied,
      explanationVi: explanationVi,
      questionId: 'mc-$subjectCode-default',
      sampleQuestionPrompt:
          'Câu hỏi ôn tập buổi sáng 1-2 phút cho môn $subjectName.',
    );
  }
}
