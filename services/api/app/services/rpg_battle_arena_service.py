"""16-Bit RPG Battle Loop & Team PvP Arena Service (T138).

Bao gồm 2 chế độ chiến đấu server-authoritative:
1. Boss Raid RPG (Solo 1 người hoặc Tổ đội Co-op 2–4 người):
   - Chọn môn/Boss -> Tạo phòng hoặc Mời tổ đội (`#RAID-XXXX`) -> Sẵn sàng (`Ready`) -> Vào màn hình chiến đấu 16-bit.
   - Thanh HP Boss, Thanh HP & Năng lượng (MP) của từng thành viên, Bộ đếm Combo, Đòn Chí Mạng (`Crit` khi giải đúng & nhanh),
     Tuyệt kỹ Tổ Đội (`100 MP`) và Đòn Phản Kích của Boss khi trả lời sai (trừ HP đội & mất Combo, không trừ EXP học tập).
2. Chế độ Thách Thức & Đấu Nhóm Giao Hữu (`1v1`, `2v2`, `3v3` Team vs Team):
   - Hai đội (`ALPHA` vs `OMEGA`) cùng giải chung một bộ đề QĐ 764 thời gian thực;
   - Tổng điểm Chính xác + Tốc độ hoàn thành hợp lệ quyết định đội thắng, danh hiệu MVP và chia thưởng EXP / Xu / Vật phẩm quán.
"""

from __future__ import annotations

from dataclasses import dataclass, field
import random
import time
from typing import Any
import uuid

from app.config import Settings, get_settings
from app.game.rpg_classes_and_items import (
    ITEM_ORDER,
    RPG_BOSS_AOE_DAMAGE,
    RPG_COMBO_DROP_EVERY,
    RPG_CORRECT_HP_HEAL,
    RPG_CORRECT_MP_GAIN,
    RPG_POSTURE_BREAK_MULT,
    RPG_POSTURE_MAX,
    RPG_TACTICAL_ITEMS,
    RPG_WRONG_HP_LOSS,
    compute_boss_hp_for_session,
    get_public_rpg_catalog,
    get_rpg_class_spec,
    normalize_rpg_class,
    roll_combo_reward_item,
)
from app.services.boss_arena_service import get_boss_spec_for_subject
from app.services.firestore_bank_store import FirestoreBankStore
from app.services.npc_persona_engine import build_boss_battle_barks, get_persona_profile
from app.services.question_generator import (
    FORMAT_MULTIPLE_CHOICE,
    FORMAT_TRUE_FALSE,
    canonical_subject_code,
    generate_exam_or_practice_set,
    normalize_qd764_short_answer_text,
)

PARTY_ROLES_16BIT: tuple[dict[str, Any], ...] = (
    {'roleId': 'striker', 'roleLabelVi': 'Kiếm Sư Tốc Độ', 'baseAtk': 34, 'maxHp': 100},
    {'roleId': 'guardian', 'roleLabelVi': 'Hộ Vệ Giáp Sắt', 'baseAtk': 28, 'maxHp': 120},
    {'roleId': 'scholar_mage', 'roleLabelVi': 'Pháp Sư Giải Đề', 'baseAtk': 36, 'maxHp': 95},
    {'roleId': 'tactician', 'roleLabelVi': 'Chiến Thuật Gia', 'baseAtk': 31, 'maxHp': 105},
)

ALLY_COMPANION_PRESETS: tuple[dict[str, str], ...] = (
    {'alias': 'Gia Huy (Đồng đội)', 'heroId': 'gia-huy'},
    {'alias': 'Linh Bạn Học (Đồng đội)', 'heroId': 'linh-ban-hoc'},
    {'alias': 'An Nhiên (Đồng đội)', 'heroId': 'an-nhien'},
)

TEAM_PVP_REWARD_ITEMS: tuple[dict[str, Any], ...] = (
    {'itemId': 'tra_dao_hoi_suc', 'nameVi': 'Trà Đào Hồi Sức', 'rarity': 'rare'},
    {'itemId': 'ca_phe_tinh_tao', 'nameVi': 'Espresso Tỉnh Táo Tổ Đội', 'rarity': 'rare'},
    {'itemId': 'huy_hieu_dong_doi', 'nameVi': 'Huy Hiệu Đồng Đội Vàng', 'rarity': 'epic'},
)


class RpgArenaError(Exception):
    def __init__(self, code: str, message_vi: str, status_code: int = 400) -> None:
        super().__init__(message_vi)
        self.code = code
        self.message_vi = message_vi
        self.status_code = status_code


def _now_ms() -> int:
    return int(time.time() * 1000)


def _grade_qd764_question_on_server(question: dict[str, Any], answer_payload: dict[str, Any]) -> tuple[bool, int, str]:
    """Chấm câu hỏi QĐ 764 chuẩn xác trên server.
    Trả về `(is_correct, accuracy_points_0_to_100, summary_vi)`."""
    q_fmt = str(question.get('questionFormat') or FORMAT_MULTIPLE_CHOICE).upper()
    if q_fmt == FORMAT_MULTIPLE_CHOICE:
        chosen = answer_payload.get('selectedIndex')
        correct_idx = int(question.get('correctIndex', 0))
        if chosen is None or not isinstance(chosen, int):
            return False, 0, 'Chưa chọn phương án A/B/C/D.'
        is_ok = int(chosen) == correct_idx
        opts = question.get('options') or []
        ans_txt = str(opts[correct_idx]) if 0 <= correct_idx < len(opts) else f'Phương án {correct_idx + 1}'
        return (
            is_ok,
            100 if is_ok else 0,
            'Đòn chuẩn xác Phần I!' if is_ok else f'Chưa khớp — đáp án chuẩn là {ans_txt}.',
        )

    if q_fmt == FORMAT_TRUE_FALSE:
        stmts = question.get('statements') or []
        raw_choices = answer_payload.get('tfChoices')
        if not isinstance(raw_choices, list) or len(raw_choices) < len(stmts):
            return False, 0, 'Chưa chọn đủ 4 mệnh đề Đúng/Sai.'
        matched = 0
        for idx, st in enumerate(stmts[:4]):
            if bool(raw_choices[idx]) is bool(st.get('isTrue')):
                matched += 1
        pts_table = {0: 0, 1: 10, 2: 25, 3: 50, 4: 100}
        pts = pts_table.get(matched, 0)
        is_ok = matched >= 3  # Đạt từ 3/4 ý trở lên tính đòn đánh trúng trong trận thời gian thực
        return (
            is_ok,
            pts,
            f'Đúng {matched}/4 mệnh đề ({pts} điểm chuẩn Bộ GD&ĐT)!',
        )

    # SHORT_ANSWER
    raw_short = normalize_qd764_short_answer_text(str(answer_payload.get('shortAnswerText') or ''))
    short_spec = question.get('shortAnswer') or {}
    canonical = normalize_qd764_short_answer_text(str(short_spec.get('canonical') or ''))
    variants = {
        normalize_qd764_short_answer_text(str(v))
        for v in (short_spec.get('acceptedVariants') or [canonical])
        if str(v).strip()
    }
    if canonical:
        variants.add(canonical)
    # Chấp nhận tương đương dấu chấm / dấu phẩy cho số thập phân
    alt_dot = raw_short.replace(',', '.')
    alt_comma = raw_short.replace('.', ',')
    is_ok = bool(raw_short) and (raw_short in variants or alt_dot in variants or alt_comma in variants)
    return (
        is_ok,
        100 if is_ok else 0,
        f'Đáp số {raw_short} chuẩn xác!' if is_ok else f'Đáp số chưa khớp (chuẩn: {canonical}).',
    )


@dataclass
class RaidPartyMember:
    user_id: str
    alias: str
    hero_id: str
    role_id: str
    role_label_vi: str
    base_atk: int
    max_hp: int
    hp: int
    mp: int = 30
    max_mp: int = 300
    class_id: str = 'archer'
    class_label_vi: str = 'Cung thủ'
    aoe_reduction: float = 0.0
    speed_bonus_pve: bool = False
    inventory: dict[str, int] = field(default_factory=dict)
    shield_active: bool = False
    resurrect_used: bool = False
    personal_combo: int = 0
    is_ready: bool = False
    is_bot_companion: bool = False
    total_damage: int = 0
    correct_count: int = 0
    wrong_count: int = 0
    crit_count: int = 0

    def to_wire(self) -> dict[str, Any]:
        return {
            'userId': self.user_id,
            'alias': self.alias,
            'heroId': self.hero_id,
            'roleId': self.role_id,
            'roleLabelVi': self.role_label_vi,
            'classId': self.class_id,
            'classLabelVi': self.class_label_vi,
            'hp': self.hp,
            'maxHp': self.max_hp,
            'mp': self.mp,
            'maxMp': self.max_mp,
            'aoeReduction': self.aoe_reduction,
            'inventory': dict(self.inventory),
            'shieldActive': self.shield_active,
            'resurrectUsed': self.resurrect_used,
            'personalCombo': self.personal_combo,
            'isReady': self.is_ready,
            'isBotCompanion': self.is_bot_companion,
            'totalDamage': self.total_damage,
            'correctCount': self.correct_count,
            'wrongCount': self.wrong_count,
            'critCount': self.crit_count,
        }


@dataclass
class BossRaidSession:
    raid_id: str
    room_code: str
    host_user_id: str
    mode: str  # 'solo' | 'coop' | 'classroom'
    max_party_size: int
    subject_code: str
    grade_level: str
    boss_level: int
    status: str  # 'LOBBY' | 'IN_BATTLE' | 'VICTORY' | 'DEFEAT'
    boss: dict[str, Any]
    boss_max_hp: int
    boss_hp: int
    barks: dict[str, str]
    pin_code: str = ''
    boss_posture: int = 0
    boss_posture_max: int = RPG_POSTURE_MAX
    boss_frozen_turns: int = 0
    boss_aoe_counter: int = 0
    members: dict[str, RaidPartyMember] = field(default_factory=dict)
    questions: list[dict[str, Any]] = field(default_factory=list)
    current_question_index: int = 0
    question_started_at_ms: int = field(default_factory=_now_ms)
    party_combo: int = 0
    max_combo: int = 0
    combat_log: list[dict[str, Any]] = field(default_factory=list)
    rewards_summary: dict[str, Any] | None = None
    created_at_ms: int = field(default_factory=_now_ms)

    def to_wire(self, include_solutions: bool = False) -> dict[str, Any]:
        safe_questions: list[dict[str, Any]] = []
        for q in self.questions:
            item = dict(q)
            if not include_solutions and self.status == 'IN_BATTLE':
                item.pop('solution', None)
            safe_questions.append(item)
        enraged = self.boss_hp > 0 and self.boss_hp <= int(self.boss_max_hp * 0.35)
        return {
            'raidId': self.raid_id,
            'roomCode': self.room_code,
            'pinCode': self.pin_code,
            'hostUserId': self.host_user_id,
            'mode': self.mode,
            'maxPartySize': self.max_party_size,
            'subjectCode': self.subject_code,
            'gradeLevel': self.grade_level,
            'bossLevel': self.boss_level,
            'status': self.status,
            'boss': {
                **self.boss,
                'maxHp': self.boss_max_hp,
                'currentHp': self.boss_hp,
                'hpPercent': round(100.0 * self.boss_hp / max(1, self.boss_max_hp), 1),
                'posture': self.boss_posture,
                'postureMax': self.boss_posture_max,
                'frozenTurns': self.boss_frozen_turns,
                'enraged': enraged,
                'personaArchetype': get_persona_profile(self.boss['bossId']).archetype,
                'personaLabelVi': get_persona_profile(self.boss['bossId']).archetype_label_vi,
                'barks': self.barks,
            },
            'partyCombo': self.party_combo,
            'maxCombo': self.max_combo,
            'members': [m.to_wire() for m in self.members.values()],
            'allReady': bool(self.members) and all(m.is_ready for m in self.members.values()),
            'currentQuestionIndex': self.current_question_index,
            'totalQuestions': len(self.questions),
            'questions': safe_questions,
            'combatLog': self.combat_log[-12:],
            'rewardsSummary': self.rewards_summary,
        }


@dataclass
class TeamPvpMember:
    user_id: str
    alias: str
    hero_id: str
    team: str  # 'ALPHA' | 'OMEGA'
    class_id: str = 'archer'
    is_ready: bool = False
    is_bot: bool = False
    accuracy_score: int = 0
    speed_bonus_score: int = 0
    total_score: int = 0
    answered_indices: set[int] = field(default_factory=set)
    correct_count: int = 0
    total_elapsed_ms: int = 0

    def to_wire(self) -> dict[str, Any]:
        return {
            'userId': self.user_id,
            'alias': self.alias,
            'heroId': self.hero_id,
            'team': self.team,
            'classId': self.class_id,
            'isReady': self.is_ready,
            'isBot': self.is_bot,
            'accuracyScore': self.accuracy_score,
            'speedBonusScore': self.speed_bonus_score,
            'totalScore': self.total_score,
            'answeredCount': len(self.answered_indices),
            'correctCount': self.correct_count,
            'totalElapsedMs': self.total_elapsed_ms,
        }


@dataclass
class TeamPvpSession:
    match_id: str
    match_code: str
    host_user_id: str
    format_mode: str  # '1v1' | '2v2' | '3v3'
    team_size: int
    subject_code: str
    grade_level: str
    status: str  # 'LOBBY' | 'IN_PROGRESS' | 'FINISHED'
    pin_code: str = ''
    members: dict[str, TeamPvpMember] = field(default_factory=dict)
    questions: list[dict[str, Any]] = field(default_factory=list)
    started_at_ms: int = 0
    winner_team: str | None = None
    mvp_user_id: str | None = None
    rewards_by_user: dict[str, dict[str, Any]] = field(default_factory=dict)
    event_feed: list[str] = field(default_factory=list)

    def team_summary(self, team_name: str) -> dict[str, Any]:
        roster = [m for m in self.members.values() if m.team == team_name]
        return {
            'team': team_name,
            'labelVi': 'Đội Đỏ · Alpha' if team_name == 'ALPHA' else 'Đội Xanh · Omega',
            'memberCount': len(roster),
            'capacity': self.team_size,
            'accuracyScore': sum(m.accuracy_score for m in roster),
            'speedBonusScore': sum(m.speed_bonus_score for m in roster),
            'totalScore': sum(m.total_score for m in roster),
            'correctCount': sum(m.correct_count for m in roster),
            'totalElapsedMs': sum(m.total_elapsed_ms for m in roster),
            'members': [m.to_wire() for m in roster],
        }

    def to_wire(self) -> dict[str, Any]:
        safe_qs: list[dict[str, Any]] = []
        for q in self.questions:
            item = dict(q)
            if self.status == 'IN_PROGRESS':
                item.pop('solution', None)
            safe_qs.append(item)
        return {
            'matchId': self.match_id,
            'matchCode': self.match_code,
            'pinCode': self.pin_code,
            'hostUserId': self.host_user_id,
            'formatMode': self.format_mode,
            'teamSize': self.team_size,
            'isFriendlyMode': True,
            'subjectCode': self.subject_code,
            'gradeLevel': self.grade_level,
            'status': self.status,
            'teamAlpha': self.team_summary('ALPHA'),
            'teamOmega': self.team_summary('OMEGA'),
            'allReady': bool(self.members) and all(m.is_ready for m in self.members.values()),
            'questions': safe_qs,
            'winnerTeam': self.winner_team,
            'mvpUserId': self.mvp_user_id,
            'rewardsByUser': self.rewards_by_user,
            'eventFeed': self.event_feed[-10:],
        }


class RpgBattleArenaHub:
    """Quản lý trạng thái thời gian thực cho Phòng Tổ Đội Boss Raid (1–4 người) & Đấu Nhóm PvP (1v1, 2v2, 3v3)."""

    def __init__(self) -> None:
        self._raids: dict[str, BossRaidSession] = {}
        self._raid_code_index: dict[str, str] = {}
        self._raid_pin_index: dict[str, str] = {}
        self._team_matches: dict[str, TeamPvpSession] = {}
        self._match_code_index: dict[str, str] = {}
        self._match_pin_index: dict[str, str] = {}
        self._user_persona_memory: dict[str, dict[str, Any]] = {}

    def _generate_unique_pin(self, target: str = 'raid') -> str:
        taken = self._raid_pin_index if target == 'raid' else self._match_pin_index
        for _ in range(40):
            pin = f'{random.randint(100000, 999999)}'
            if pin not in taken:
                return pin
        return f'{int(time.time() * 1000) % 900000 + 100000}'

    def get_user_persona_memory(self, user_id: str) -> dict[str, Any]:
        return dict(self._user_persona_memory.get(user_id, {}))

    def _record_user_combat_event(
        self,
        user_id: str,
        *,
        is_correct: bool | None = None,
        defeated_boss_id: str | None = None,
        defeated_boss_level: int = 0,
        battle_result: str | None = None,
        party_size: int = 1,
    ) -> None:
        mem = self._user_persona_memory.setdefault(
            user_id,
            {
                'winStreak': 0,
                'consecutiveWrong': 0,
                'justDefeatedBossId': None,
                'justDefeatedBossLevel': 0,
                'activePartySize': 1,
                'lastBattleResult': None,
            },
        )
        mem['activePartySize'] = max(1, party_size)
        if is_correct is True:
            mem['winStreak'] = int(mem.get('winStreak', 0)) + 1
            mem['consecutiveWrong'] = 0
        elif is_correct is False:
            mem['consecutiveWrong'] = int(mem.get('consecutiveWrong', 0)) + 1
            mem['winStreak'] = 0
        if defeated_boss_id:
            mem['justDefeatedBossId'] = defeated_boss_id
            mem['justDefeatedBossLevel'] = max(1, defeated_boss_level)
        if battle_result:
            mem['lastBattleResult'] = battle_result

    # -------------------- 1. BOSS RAID 16-BIT (SOLO & CO-OP 2–4) --------------------

    def create_raid_room(
        self,
        *,
        host_user_id: str,
        host_alias: str,
        host_hero_id: str = 'an-nhien',
        subject_code: str = 'TOAN',
        grade_level: str = 'Lớp 12',
        boss_level: int = 1,
        player_level: int = 1,
        mode: str = 'coop',
        max_party_size: int = 4,
        fill_ai_party_to: int = 0,
        class_id: str = 'archer',
        question_count: int = 10,
    ) -> BossRaidSession:
        raw_mode = str(mode).lower()
        clean_mode = 'solo' if raw_mode == 'solo' else ('classroom' if raw_mode == 'classroom' else 'coop')
        cap = 1 if clean_mode == 'solo' else (40 if clean_mode == 'classroom' else max(2, min(4, int(max_party_size or 4))))
        subj = canonical_subject_code(subject_code)
        b_lv = max(1, min(20, int(boss_level or 1)))
        boss = get_boss_spec_for_subject(subj, player_level=player_level, boss_level=b_lv)
        boss_max_hp = compute_boss_hp_for_session(
            player_count=(1 if clean_mode == 'solo' else (max(10, int(max_party_size or 10)) if clean_mode == 'classroom' else cap)),
            question_count=max(5, int(question_count or 10)),
            mode=clean_mode,
        )

        raid_id = f'raid_{uuid.uuid4().hex[:12]}'
        room_code = f'RAID-{uuid.uuid4().hex[:4].upper()}'
        pin_code = self._generate_unique_pin('raid')
        role0 = PARTY_ROLES_16BIT[0]
        cls_spec = get_rpg_class_spec(class_id, is_ranked=False)
        host_member = RaidPartyMember(
            user_id=host_user_id,
            alias=host_alias or 'Đội trưởng',
            hero_id=host_hero_id or 'an-nhien',
            role_id=role0['roleId'],
            role_label_vi=role0['roleLabelVi'],
            base_atk=int(cls_spec['baseAtk']) + 2 * min(player_level, 10),
            max_hp=int(cls_spec['maxHp']),
            hp=int(cls_spec['maxHp']),
            mp=30,
            max_mp=int(cls_spec['maxMp']),
            class_id=cls_spec['classId'],
            class_label_vi=cls_spec['labelVi'],
            aoe_reduction=float(cls_spec['aoeReduction']),
            speed_bonus_pve=bool(cls_spec['speedBonusPvE']),
            is_ready=clean_mode == 'solo',
        )
        barks = build_boss_battle_barks(boss['bossId'], b_lv)
        session = BossRaidSession(
            raid_id=raid_id,
            room_code=room_code,
            pin_code=pin_code,
            host_user_id=host_user_id,
            mode=clean_mode,
            max_party_size=cap,
            subject_code=subj,
            grade_level=grade_level,
            boss_level=b_lv,
            status='LOBBY',
            boss=boss,
            boss_max_hp=boss_max_hp,
            boss_hp=boss_max_hp,
            barks=barks,
            members={host_user_id: host_member},
        )
        if clean_mode == 'coop' and fill_ai_party_to >= 2:
            target = min(cap, max(2, int(fill_ai_party_to)))
            for idx in range(target - 1):
                preset = ALLY_COMPANION_PRESETS[idx % len(ALLY_COMPANION_PRESETS)]
                role_spec = PARTY_ROLES_16BIT[(idx + 1) % len(PARTY_ROLES_16BIT)]
                bot_cls = get_rpg_class_spec(('warrior', 'mage', 'tank')[idx % 3], is_ranked=False)
                bot_uid = f'ally_bot_{idx + 1}_{raid_id[-4:]}'
                session.members[bot_uid] = RaidPartyMember(
                    user_id=bot_uid,
                    alias=preset['alias'],
                    hero_id=preset['heroId'],
                    role_id=role_spec['roleId'],
                    role_label_vi=role_spec['roleLabelVi'],
                    base_atk=int(bot_cls['baseAtk']),
                    max_hp=int(bot_cls['maxHp']),
                    hp=int(bot_cls['maxHp']),
                    mp=30,
                    max_mp=int(bot_cls['maxMp']),
                    class_id=bot_cls['classId'],
                    class_label_vi=bot_cls['labelVi'],
                    aoe_reduction=float(bot_cls['aoeReduction']),
                    speed_bonus_pve=bool(bot_cls['speedBonusPvE']),
                    is_ready=True,
                    is_bot_companion=True,
                )
        self._raids[raid_id] = session
        self._raid_code_index[room_code] = raid_id
        self._raid_pin_index[pin_code] = raid_id
        self._record_user_combat_event(host_user_id, party_size=len(session.members))
        return session

    def get_raid(self, raid_id_or_code: str) -> BossRaidSession:
        key = (raid_id_or_code or '').strip()
        rid = self._raid_code_index.get(key.upper()) or self._raid_pin_index.get(key) or key
        session = self._raids.get(rid)
        if session is None:
            raise RpgArenaError('RAID_NOT_FOUND', 'Không tìm thấy phòng Tổ đội Săn Boss.', 404)
        return session

    def join_raid_room(
        self,
        raid_id_or_code: str,
        *,
        user_id: str,
        alias: str,
        hero_id: str = 'gia-huy',
        player_level: int = 1,
        class_id: str = 'archer',
    ) -> BossRaidSession:
        session = self.get_raid(raid_id_or_code)
        if user_id in session.members:
            if class_id:
                cls_spec = get_rpg_class_spec(class_id, is_ranked=False)
                m = session.members[user_id]
                if session.status == 'LOBBY':
                    m.class_id = cls_spec['classId']
                    m.class_label_vi = cls_spec['labelVi']
                    m.max_hp = int(cls_spec['maxHp'])
                    m.hp = int(cls_spec['maxHp'])
                    m.max_mp = int(cls_spec['maxMp'])
                    m.base_atk = int(cls_spec['baseAtk']) + 2 * min(player_level, 10)
                    m.aoe_reduction = float(cls_spec['aoeReduction'])
                    m.speed_bonus_pve = bool(cls_spec['speedBonusPvE'])
            return session
        if session.status != 'LOBBY':
            raise RpgArenaError('RAID_ALREADY_STARTED', 'Phòng Săn Boss đã bước vào trận chiến.', 409)
        if len(session.members) >= session.max_party_size:
            raise RpgArenaError('RAID_PARTY_FULL', f'Tổ đội đã đủ {session.max_party_size} thành viên.', 409)
        role_spec = PARTY_ROLES_16BIT[len(session.members) % len(PARTY_ROLES_16BIT)]
        cls_spec = get_rpg_class_spec(class_id, is_ranked=False)
        session.members[user_id] = RaidPartyMember(
            user_id=user_id,
            alias=alias or 'Đồng đội',
            hero_id=hero_id or 'gia-huy',
            role_id=role_spec['roleId'],
            role_label_vi=role_spec['roleLabelVi'],
            base_atk=int(cls_spec['baseAtk']) + 2 * min(player_level, 10),
            max_hp=int(cls_spec['maxHp']),
            hp=int(cls_spec['maxHp']),
            mp=30,
            max_mp=int(cls_spec['maxMp']),
            class_id=cls_spec['classId'],
            class_label_vi=cls_spec['labelVi'],
            aoe_reduction=float(cls_spec['aoeReduction']),
            speed_bonus_pve=bool(cls_spec['speedBonusPvE']),
            is_ready=False,
        )
        self._record_user_combat_event(user_id, party_size=len(session.members))
        return session

    def set_raid_member_ready(self, raid_id_or_code: str, *, user_id: str, is_ready: bool = True) -> BossRaidSession:
        session = self.get_raid(raid_id_or_code)
        member = session.members.get(user_id)
        if member is None:
            raise RpgArenaError('NOT_IN_RAID_PARTY', 'Bạn chưa tham gia Tổ đội này.', 403)
        member.is_ready = bool(is_ready)
        return session

    def start_raid_battle(
        self,
        raid_id_or_code: str,
        *,
        user_id: str,
        store: FirestoreBankStore,
        prefer_live_gemini: bool | None = None,
        settings: Settings | None = None,
    ) -> BossRaidSession:
        session = self.get_raid(raid_id_or_code)
        if user_id not in session.members:
            raise RpgArenaError('NOT_IN_RAID_PARTY', 'Bạn không thuộc Tổ đội này.', 403)
        if session.mode == 'coop' and len(session.members) < 2:
            raise RpgArenaError('COOP_NEEDS_2_TO_4', 'Chế độ Tổ đội (Co-op) cần từ 2 đến 4 thành viên.', 400)
        if not all(m.is_ready for m in session.members.values()):
            raise RpgArenaError('PARTY_NOT_READY', 'Tất cả thành viên trong Tổ đội phải bấm Sẵn sàng trước khi xuất trận.', 409)

        cfg = settings or get_settings()
        # Tạo 2 lượt bộ đề nối tiếp để đủ sát thương hạ Boss tổ đội 2–4 người
        q_list: list[dict[str, Any]] = []
        rounds_needed = 1 if session.mode == 'solo' else 2
        for _r in range(rounds_needed):
            bundle = generate_exam_or_practice_set(
                store,
                subject=session.subject_code,
                grade=session.grade_level,
                prefer_live_gemini=prefer_live_gemini,
                user_id=session.host_user_id,
                player_level=max(1, session.boss_level),
                boss_level=session.boss_level,
                use_60_40_mix=True,
                settings=cfg,
            )
            q_list.extend(bundle['questions'])

        session.questions = q_list
        session.status = 'IN_BATTLE'
        session.current_question_index = 0
        session.question_started_at_ms = _now_ms()
        session.combat_log.append(
            {
                'eventType': 'BATTLE_START',
                'actorAlias': session.boss['bossNameVi'],
                'messageVi': session.barks['introBarkVi'],
                'damage': 0,
                'isCrit': False,
            }
        )
        return session

    def submit_raid_answer(
        self,
        raid_id_or_code: str,
        *,
        user_id: str,
        question_index: int | None = None,
        selected_index: int | None = None,
        tf_choices: list[bool] | None = None,
        short_answer_text: str | None = None,
        elapsed_ms: int | None = None,
        use_ultimate: bool = False,
    ) -> dict[str, Any]:
        session = self.get_raid(raid_id_or_code)
        member = session.members.get(user_id)
        if member is None:
            raise RpgArenaError('NOT_IN_RAID_PARTY', 'Bạn không nằm trong Tổ đội này.', 403)
        if session.status != 'IN_BATTLE':
            raise RpgArenaError('BATTLE_NOT_ACTIVE', f'Trận đánh hiện ở trạng thái {session.status}.', 409)
        if member.hp <= 0:
            raise RpgArenaError('MEMBER_DOWNED', 'Nhân vật của bạn đã cạn HP, hãy chờ đồng đội kết thúc hiệp!', 409)

        q_idx = session.current_question_index if question_index is None else int(question_index)
        if q_idx < 0 or q_idx >= len(session.questions):
            q_idx = session.current_question_index % len(session.questions)
        question = session.questions[q_idx]

        server_elapsed = max(300, _now_ms() - session.question_started_at_ms)
        eff_elapsed = server_elapsed if elapsed_ms is None else max(300, min(int(elapsed_ms), max(server_elapsed + 2500, 120_000)))

        is_ok, acc_pts, grade_note = _grade_qd764_question_on_server(
            question,
            {
                'selectedIndex': selected_index,
                'tfChoices': tf_choices,
                'shortAnswerText': short_answer_text,
            },
        )
        q_fmt = str(question.get('questionFormat') or FORMAT_MULTIPLE_CHOICE).upper()
        crit_window_ms = 18_000 if q_fmt == FORMAT_MULTIPLE_CHOICE else 35_000

        damage_dealt = 0
        counter_damage = 0
        is_crit = False
        did_ultimate = False
        posture_broken = False
        shield_blocked = False
        boss_frozen_skipped = False
        item_dropped: dict[str, Any] | None = None
        boss_bark = ''

        if is_ok:
            session.party_combo += 1
            session.max_combo = max(session.max_combo, session.party_combo)
            member.personal_combo += 1
            member.correct_count += 1
            is_crit = eff_elapsed <= crit_window_ms and acc_pts >= 100
            if is_crit:
                member.crit_count += 1

            # Tự hồi +50 HP khi đáp đúng theo luật Đấu Trường RPG
            member.hp = min(member.max_hp, member.hp + RPG_CORRECT_HP_HEAL)

            if use_ultimate and member.mp >= 100:
                did_ultimate = True
                member.mp = max(0, member.mp - 100)
                # Tuyệt kỹ Tổ Đội hồi nhẹ +60 HP cho các thành viên còn trụ vững
                for ally in session.members.values():
                    if ally.hp > 0:
                        ally.hp = min(ally.max_hp, ally.hp + 60)
            else:
                mp_gain = 35 if is_crit else RPG_CORRECT_MP_GAIN
                member.mp = min(member.max_mp, member.mp + mp_gain)

            # Combo 3 câu đúng liên tiếp -> rơi ngẫu nhiên 1 vật phẩm chiến thuật
            if member.personal_combo > 0 and member.personal_combo % RPG_COMBO_DROP_EVERY == 0:
                dropped = roll_combo_reward_item(is_ranked=False)
                iid = dropped['itemId']
                member.inventory[iid] = int(member.inventory.get(iid, 0)) + 1
                item_dropped = dropped

            # Thanh Thế (Posture) kept minimal — disabled in UI per product reset (no Sekiro bloat)
            posture_broken = False

            # Cung thủ hưởng bonus +25% khi trả lời <5s ở PvE Boss
            archer_speed_mult = 1.25 if (member.speed_bonus_pve and eff_elapsed < 5_000) else 1.0
            part_weight = 1.0 if q_fmt == FORMAT_MULTIPLE_CHOICE else (1.2 if q_fmt == FORMAT_TRUE_FALSE else 1.35)
            crit_mult = 1.5 if is_crit else 1.0
            ult_mult = 2.0 if did_ultimate else 1.0
            posture_mult = RPG_POSTURE_BREAK_MULT if posture_broken else 1.0
            combo_mult = 1.0 + min(session.party_combo - 1, 8) * 0.12
            acc_factor = max(0.6, acc_pts / 100.0)
            damage_dealt = int(round(member.base_atk * part_weight * crit_mult * ult_mult * posture_mult * archer_speed_mult * combo_mult * acc_factor))

            # Nếu có đồng đội AI trợ chiến trong phòng Co-op, đồng đội phối hợp tung đòn Liên Kích
            bot_allies = [m for m in session.members.values() if m.is_bot_companion and m.hp > 0]
            chain_bonus = 0
            for bot in bot_allies:
                bonus = int(round(bot.base_atk * 0.42))
                bot.total_damage += bonus
                bot.mp = min(bot.max_mp, bot.mp + 15)
                chain_bonus += bonus

            total_hit = damage_dealt + chain_bonus
            member.total_damage += damage_dealt
            prev_hp = session.boss_hp
            session.boss_hp = max(0, session.boss_hp - total_hit)

            if session.boss_hp == 0:
                boss_bark = session.barks['defeatedBarkVi']
            elif prev_hp > int(session.boss_max_hp * 0.35) >= session.boss_hp:
                boss_bark = session.barks['lowHpEnrageBarkVi']
            elif posture_broken:
                boss_bark = 'Hừ... thế thủ của ta bị phá vỡ rồi!'
            elif is_crit or did_ultimate:
                boss_bark = session.barks['critHitBarkVi']

            if session.boss_frozen_turns > 0:
                session.boss_frozen_turns = max(0, session.boss_frozen_turns - 1)

            tag_parts: list[str] = []
            if posture_broken:
                tag_parts.append('PHÁ THẾ x1.8!')
            if did_ultimate:
                tag_parts.append('TUYỆT KỸ')
            elif is_crit:
                tag_parts.append('CHÍ MẠNG')
            tag_label = ' · '.join(tag_parts) if tag_parts else 'Đòn chuẩn xác'
            drop_note = f' · Nhận {item_dropped["labelVi"]}!' if item_dropped else ''
            session.combat_log.append(
                {
                    'eventType': 'PLAYER_HIT',
                    'actorAlias': member.alias,
                    'damage': total_hit,
                    'playerDamage': damage_dealt,
                    'allyChainDamage': chain_bonus,
                    'isCrit': is_crit,
                    'isUltimate': did_ultimate,
                    'postureBroken': posture_broken,
                    'itemDropped': item_dropped,
                    'combo': session.party_combo,
                    'bossCounterDamage': 0,
                    'bossBarkVi': boss_bark,
                    'messageVi': f'{member.alias} tung {tag_label} (-{total_hit} HP Boss · Combo x{session.party_combo}){drop_note}! {grade_note}',
                }
            )
            self._record_user_combat_event(user_id, is_correct=True, party_size=len(session.members))
        else:
            member.wrong_count += 1
            if member.shield_active:
                # Khiên thần đỡ trọn 1 đòn sai, giữ nguyên HP & Combo!
                member.shield_active = False
                shield_blocked = True
                boss_bark = 'Đòn của ta bị Khiên thần hóa giải!'
                session.combat_log.append(
                    {
                        'eventType': 'SHIELD_BLOCK',
                        'actorAlias': member.alias,
                        'damage': 0,
                        'isCrit': False,
                        'isUltimate': False,
                        'shieldBlocked': True,
                        'combo': session.party_combo,
                        'bossCounterDamage': 0,
                        'bossBarkVi': boss_bark,
                        'messageVi': f'Khiên thần của {member.alias} chặn đứng đòn phản kích (0 mất HP, giữ Combo x{session.party_combo})!',
                    }
                )
            elif session.boss_frozen_turns > 0:
                session.boss_frozen_turns = max(0, session.boss_frozen_turns - 1)
                boss_frozen_skipped = True
                prev_combo = session.party_combo
                session.party_combo = 0
                member.personal_combo = 0
                boss_bark = 'Băng giá khóa chặt hành động!'
                session.combat_log.append(
                    {
                        'eventType': 'BOSS_FROZEN',
                        'actorAlias': session.boss['bossNameVi'],
                        'damage': 0,
                        'isCrit': False,
                        'isUltimate': False,
                        'bossFrozen': True,
                        'combo': 0,
                        'lostCombo': prev_combo,
                        'bossCounterDamage': 0,
                        'bossBarkVi': boss_bark,
                        'messageVi': f'Boss đang bị đóng băng nên không phản đòn lượt này!',
                    }
                )
            else:
                # Trả lời sai -> Mất chuỗi Combo & Boss phản đòn -100 HP (AoE thêm mỗi 3 lượt sai, Tank giảm 30%!)
                prev_combo = session.party_combo
                session.party_combo = 0
                member.personal_combo = 0
                session.boss_aoe_counter += 1
                enraged_bonus = 20 if session.boss_hp <= int(session.boss_max_hp * 0.35) else 0
                is_aoe_wave = (session.boss_aoe_counter % 3 == 0)
                counter_damage = RPG_WRONG_HP_LOSS + enraged_bonus + (RPG_BOSS_AOE_DAMAGE if is_aoe_wave else 0)
                for ally in session.members.values():
                    if ally.hp <= 0:
                        continue
                    eff_dmg = int(round(counter_damage * (1.0 - ally.aoe_reduction))) if is_aoe_wave else counter_damage
                    ally.hp = max(0, ally.hp - eff_dmg)
                boss_bark = session.barks['counterAttackBarkVi']
                aoe_tag = ' (AoE!)' if is_aoe_wave else ''
                session.combat_log.append(
                    {
                        'eventType': 'BOSS_COUNTER',
                        'actorAlias': session.boss['bossNameVi'],
                        'damage': 0,
                        'isCrit': False,
                        'isUltimate': False,
                        'combo': 0,
                        'lostCombo': prev_combo,
                        'bossCounterDamage': counter_damage,
                        'bossBarkVi': boss_bark,
                        'messageVi': f'{member.alias} trả lời chệch nhịp ({grade_note}) → Mất Combo x{prev_combo}, Boss phản đòn{aoe_tag} -{counter_damage} HP!',
                    }
                )
                self._record_user_combat_event(user_id, is_correct=False, party_size=len(session.members))

        # Chuyển câu kế hoặc kết thúc trận
        session.current_question_index = (q_idx + 1) % max(1, len(session.questions))
        session.question_started_at_ms = _now_ms()

        if session.boss_hp <= 0:
            session.status = 'VICTORY'
            exp_each = 45 + 12 * session.boss_level + 5 * min(session.max_combo, 6)
            coins_each = int(session.boss.get('rewardCoins', 28)) + (8 if session.mode == 'coop' else 0)
            session.rewards_summary = {
                'expEach': exp_each,
                'coinsEach': coins_each,
                'trophyItemVi': f'Ấn Chiến Thắng {session.boss["bossNameVi"]} (Lv.{session.boss_level})',
                'mvpUserId': max(session.members.values(), key=lambda m: m.total_damage).user_id,
            }
            for uid in session.members:
                self._record_user_combat_event(
                    uid,
                    defeated_boss_id=session.boss['bossId'],
                    defeated_boss_level=session.boss_level,
                    battle_result='victory',
                    party_size=len(session.members),
                )
        elif all(m.hp <= 0 for m in session.members.values()):
            session.status = 'DEFEAT'
            session.rewards_summary = {
                'expEach': 10,  # Khích lệ nỗ lực rèn luyện, không bao giờ âm điểm
                'coinsEach': 5,
                'trophyItemVi': 'Sổ Tay Giải Mã Chiêu Thức Boss (Ôn lại câu sai)',
                'mvpUserId': max(session.members.values(), key=lambda m: m.total_damage).user_id,
            }
            for uid in session.members:
                self._record_user_combat_event(uid, battle_result='defeat', party_size=len(session.members))

        return {
            'turnOutcome': {
                'isCorrect': is_ok,
                'accuracyPoints': acc_pts,
                'elapsedMs': eff_elapsed,
                'isCrit': is_crit,
                'isUltimate': did_ultimate,
                'postureBroken': posture_broken,
                'shieldBlocked': shield_blocked,
                'bossFrozenSkipped': boss_frozen_skipped,
                'itemDropped': item_dropped,
                'damageDealt': damage_dealt,
                'bossCounterDamage': counter_damage,
                'partyCombo': session.party_combo,
                'gradeNoteVi': grade_note,
                'bossBarkVi': boss_bark,
            },
            'raid': session.to_wire(include_solutions=session.status in {'VICTORY', 'DEFEAT'}),
        }

    def use_raid_item(
        self,
        raid_id_or_code: str,
        *,
        user_id: str,
        item_id: str,
    ) -> dict[str, Any]:
        session = self.get_raid(raid_id_or_code)
        member = session.members.get(user_id)
        if member is None:
            raise RpgArenaError('NOT_IN_RAID_PARTY', 'Bạn không nằm trong Tổ đội này.', 403)
        if session.status != 'IN_BATTLE':
            raise RpgArenaError('BATTLE_NOT_ACTIVE', 'Chỉ dùng vật phẩm khi đang trong trận.', 409)
        clean_id = (item_id or '').strip().lower()
        spec = RPG_TACTICAL_ITEMS.get(clean_id)
        if spec is None:
            raise RpgArenaError('INVALID_ITEM', 'Vật phẩm chiến thuật không hợp lệ.', 400)
        owned = int(member.inventory.get(clean_id, 0))
        if owned <= 0:
            raise RpgArenaError('ITEM_NOT_OWNED', f'Bạn chưa có {spec["labelVi"]} (đạt Combo 3 câu đúng để nhận).', 409)
        mp_cost = int(spec['mpCost'])
        if member.mp < mp_cost:
            raise RpgArenaError('INSUFFICIENT_MP', f'Cần {mp_cost} MP để kích hoạt {spec["labelVi"]} (hiện có {member.mp} MP).', 409)

        effect: dict[str, Any] = {'itemId': clean_id, 'labelVi': spec['labelVi']}
        if clean_id == 'shield':
            member.shield_active = True
            effect['noteVi'] = 'Khiên thần đã bật: chặn 1 lần đáp sai không mất HP.'
        elif clean_id == 'freeze':
            session.boss_frozen_turns += 1
            effect['noteVi'] = 'Đã đóng băng Boss 1 lượt (ngăn phản đòn & AoE).'
        elif clean_id == 'swap_turn':
            session.current_question_index = (session.current_question_index + 1) % max(1, len(session.questions))
            session.question_started_at_ms = _now_ms()
            effect['noteVi'] = 'Đã đảo lượt sang câu hỏi khác (0 mất HP).'
        elif clean_id == 'fifty_fifty':
            q = session.questions[session.current_question_index] if session.questions else {}
            if str(q.get('questionFormat') or FORMAT_MULTIPLE_CHOICE).upper() != FORMAT_MULTIPLE_CHOICE:
                raise RpgArenaError('FIFTY_FIFTY_MCQ_ONLY', '50/50 chỉ áp dụng cho câu trắc nghiệm 4 lựa chọn.', 400)
            correct_idx = int(q.get('correctIndex', 0))
            wrong_indices = [i for i in range(4) if i != correct_idx]
            random.shuffle(wrong_indices)
            effect['removedOptionIndices'] = sorted(wrong_indices[:2])
            effect['noteVi'] = 'Đã loại bỏ 2 phương án sai.'
        elif clean_id == 'revive':
            heal = 500
            member.hp = min(member.max_hp, member.hp + heal)
            effect['healedHp'] = heal
            effect['noteVi'] = f'Hồi phục +{heal} HP!'

        member.inventory[clean_id] = owned - 1
        member.mp -= mp_cost
        session.combat_log.append(
            {
                'eventType': 'ITEM_USED',
                'actorAlias': member.alias,
                'itemId': clean_id,
                'damage': 0,
                'isCrit': False,
                'isUltimate': False,
                'combo': session.party_combo,
                'bossCounterDamage': 0,
                'messageVi': f'{member.alias} dùng {spec["labelVi"]}: {effect["noteVi"]}',
            }
        )
        return {'effect': effect, 'raid': session.to_wire(include_solutions=False)}

    def resurrect_raid_member(
        self,
        raid_id_or_code: str,
        *,
        user_id: str,
    ) -> dict[str, Any]:
        """Sekiro-inspired 'Đứng Dậy Lần Nữa': hồi sinh 1 lần/trận khi HP = 0 (không trừ EXP/Chuỗi)."""
        session = self.get_raid(raid_id_or_code)
        member = session.members.get(user_id)
        if member is None:
            raise RpgArenaError('NOT_IN_RAID_PARTY', 'Bạn không nằm trong Tổ đội này.', 403)
        if member.resurrect_used:
            raise RpgArenaError('RESURRECT_ALREADY_USED', 'Bạn đã dùng lượt Đứng Dậy Lần Nữa trong trận này.', 409)
        if member.hp > 0:
            raise RpgArenaError('MEMBER_STILL_ALIVE', 'Nhân vật vẫn còn HP, chưa cần hồi sinh.', 400)
        restored = max(500, int(round(member.max_hp * 0.5)))
        member.hp = min(member.max_hp, restored)
        member.resurrect_used = True
        if session.status == 'DEFEAT':
            session.status = 'IN_BATTLE'
        session.combat_log.append(
            {
                'eventType': 'RESURRECT',
                'actorAlias': member.alias,
                'damage': 0,
                'isCrit': False,
                'isUltimate': False,
                'combo': session.party_combo,
                'bossCounterDamage': 0,
                'messageVi': f'{member.alias} đứng dậy lần nữa (+{member.hp} HP)! Chỉ còn 1 cơ hội duy nhất!',
            }
        )
        return {'restoredHp': member.hp, 'raid': session.to_wire(include_solutions=False)}

    # -------------------- 2. CHẾ ĐỘ ĐẤU ĐỐI KHÁNG & ĐẤU NHÓM (1v1 / 2v2 / 3v3) --------------------

    def create_team_pvp_match(
        self,
        *,
        host_user_id: str,
        host_alias: str,
        host_hero_id: str = 'an-nhien',
        format_mode: str = '2v2',
        subject_code: str = 'TOAN',
        grade_level: str = 'Lớp 12',
        auto_fill_bots: bool = False,
    ) -> TeamPvpSession:
        fmt = str(format_mode or '2v2').strip().lower()
        if fmt not in {'1v1', '2v2', '3v3'}:
            raise RpgArenaError('INVALID_PVP_FORMAT', 'Thể thức đấu phải là 1v1, 2v2 hoặc 3v3.', 400)
        team_sz = int(fmt[0])
        subj = canonical_subject_code(subject_code)
        match_id = f'tpvp_{uuid.uuid4().hex[:12]}'
        match_code = f'PVP-{uuid.uuid4().hex[:4].upper()}'
        pin_code = self._generate_unique_pin('pvp')

        session = TeamPvpSession(
            match_id=match_id,
            match_code=match_code,
            pin_code=pin_code,
            host_user_id=host_user_id,
            format_mode=fmt,
            team_size=team_sz,
            subject_code=subj,
            grade_level=grade_level,
            status='LOBBY',
            members={
                host_user_id: TeamPvpMember(
                    user_id=host_user_id,
                    alias=host_alias or 'Đội trưởng Alpha',
                    hero_id=host_hero_id or 'an-nhien',
                    team='ALPHA',
                    is_ready=True,
                )
            },
            event_feed=[f'{host_alias or "Đội trưởng"} đã mở phòng Đấu {fmt.upper()} môn {subj} ({match_code}).'],
        )
        if auto_fill_bots:
            self._populate_practice_bots(session)
        self._team_matches[match_id] = session
        self._match_code_index[match_code] = match_id
        self._match_pin_index[pin_code] = match_id
        return session

    def _populate_practice_bots(self, session: TeamPvpSession) -> None:
        alpha_names = ['Gia Huy', 'Minh Khôi']
        omega_names = ['Bảo Trân', 'Quốc Anh', 'Thảo Vy']
        heroes = ['gia-huy', 'linh-ban-hoc', 'an-nhien']
        idx_bot = 0
        while sum(1 for m in session.members.values() if m.team == 'ALPHA') < session.team_size:
            uid = f'bot_alpha_{idx_bot}_{session.match_id[-4:]}'
            session.members[uid] = TeamPvpMember(
                user_id=uid,
                alias=f'{alpha_names[idx_bot % len(alpha_names)]} (Đấu tập)',
                hero_id=heroes[idx_bot % len(heroes)],
                team='ALPHA',
                is_ready=True,
                is_bot=True,
            )
            idx_bot += 1
        j_bot = 0
        while sum(1 for m in session.members.values() if m.team == 'OMEGA') < session.team_size:
            uid = f'bot_omega_{j_bot}_{session.match_id[-4:]}'
            session.members[uid] = TeamPvpMember(
                user_id=uid,
                alias=f'{omega_names[j_bot % len(omega_names)]} (Đấu tập)',
                hero_id=heroes[(j_bot + 1) % len(heroes)],
                team='OMEGA',
                is_ready=True,
                is_bot=True,
            )
            j_bot += 1

    def get_team_pvp_match(self, match_id_or_code: str) -> TeamPvpSession:
        key = (match_id_or_code or '').strip()
        mid = self._match_code_index.get(key.upper()) or self._match_pin_index.get(key) or key
        session = self._team_matches.get(mid)
        if session is None:
            raise RpgArenaError('TEAM_PVP_NOT_FOUND', 'Không tìm thấy phòng Thách Đấu Nhóm.', 404)
        return session

    def join_team_pvp_match(
        self,
        match_id_or_code: str,
        *,
        user_id: str,
        alias: str,
        hero_id: str = 'gia-huy',
        preferred_team: str | None = None,
        is_ready: bool = True,
    ) -> TeamPvpSession:
        session = self.get_team_pvp_match(match_id_or_code)
        if user_id in session.members:
            if preferred_team in {'ALPHA', 'OMEGA'}:
                target_cnt = sum(1 for m in session.members.values() if m.team == preferred_team and m.user_id != user_id)
                if target_cnt < session.team_size:
                    session.members[user_id].team = preferred_team
            session.members[user_id].is_ready = bool(is_ready)
            return session
        if session.status != 'LOBBY':
            raise RpgArenaError('MATCH_ALREADY_STARTED', 'Trận đấu nhóm đã bắt đầu.', 409)

        alpha_cnt = sum(1 for m in session.members.values() if m.team == 'ALPHA')
        omega_cnt = sum(1 for m in session.members.values() if m.team == 'OMEGA')
        chosen_team = (preferred_team or '').upper()
        if chosen_team == 'ALPHA' and alpha_cnt < session.team_size:
            team = 'ALPHA'
        elif chosen_team == 'OMEGA' and omega_cnt < session.team_size:
            team = 'OMEGA'
        elif omega_cnt <= alpha_cnt and omega_cnt < session.team_size:
            team = 'OMEGA'
        elif alpha_cnt < session.team_size:
            team = 'ALPHA'
        else:
            raise RpgArenaError('MATCH_FULL', f'Phòng đấu {session.format_mode} đã đủ {session.team_size * 2} đấu thủ.', 409)

        session.members[user_id] = TeamPvpMember(
            user_id=user_id,
            alias=alias or 'Đấu thủ',
            hero_id=hero_id or 'gia-huy',
            team=team,
            is_ready=bool(is_ready),
        )
        session.event_feed.append(f'{alias or "Đấu thủ"} gia nhập {"Đội Đỏ · Alpha" if team == "ALPHA" else "Đội Xanh · Omega"}.')
        return session

    def start_team_pvp_match(
        self,
        match_id_or_code: str,
        *,
        user_id: str,
        store: FirestoreBankStore,
        prefer_live_gemini: bool | None = None,
        settings: Settings | None = None,
    ) -> TeamPvpSession:
        session = self.get_team_pvp_match(match_id_or_code)
        if user_id not in session.members:
            raise RpgArenaError('NOT_IN_MATCH', 'Bạn chưa tham gia phòng đấu này.', 403)
        alpha_cnt = sum(1 for m in session.members.values() if m.team == 'ALPHA')
        omega_cnt = sum(1 for m in session.members.values() if m.team == 'OMEGA')
        if alpha_cnt == 0 or omega_cnt == 0:
            raise RpgArenaError('BOTH_TEAMS_NEED_PLAYERS', 'Cần ít nhất 1 thành viên ở mỗi đội (Alpha & Omega) để khai cuộc.', 400)
        if not all(m.is_ready for m in session.members.values()):
            raise RpgArenaError('PLAYERS_NOT_READY', 'Tất cả thành viên hai đội phải Sẵn sàng trước khi phát đề.', 409)

        cfg = settings or get_settings()
        # Chung ĐÚNG MỘT BỘ ĐỀ QĐ 764 cho cả hai đội giải song song!
        bundle = generate_exam_or_practice_set(
            store,
            subject=session.subject_code,
            grade=session.grade_level,
            prefer_live_gemini=prefer_live_gemini,
            user_id=session.host_user_id,
            player_level=4,
            boss_level=3,
            use_60_40_mix=True,
            settings=cfg,
        )
        session.questions = bundle['questions']
        session.status = 'IN_PROGRESS'
        session.started_at_ms = _now_ms()
        session.event_feed.append(f'Trận {session.format_mode.upper()} bắt đầu! Cùng giải chung {len(session.questions)} câu nhé!')

        # Nếu phòng có đấu thủ bot luyện tập, mô phỏng kết quả hợp lý để trận nhóm có bảng điểm đối chiếu ngay
        rng = random.Random(session.match_id)
        for m in session.members.values():
            if m.is_bot:
                for q_i in range(len(session.questions)):
                    hit = rng.random() < 0.68
                    sim_elapsed = rng.randint(11_000, 29_000)
                    acc = 100 if hit else 0
                    spd = max(5, int(round(40 * max(0.0, 1.0 - sim_elapsed / 45_000.0)))) if hit else 0
                    m.answered_indices.add(q_i)
                    m.accuracy_score += acc
                    m.speed_bonus_score += spd
                    m.total_score += acc + spd
                    m.total_elapsed_ms += sim_elapsed
                    if hit:
                        m.correct_count += 1

        return session

    def submit_team_pvp_answer(
        self,
        match_id_or_code: str,
        *,
        user_id: str,
        question_index: int,
        selected_index: int | None = None,
        tf_choices: list[bool] | None = None,
        short_answer_text: str | None = None,
        elapsed_ms: int | None = None,
    ) -> dict[str, Any]:
        session = self.get_team_pvp_match(match_id_or_code)
        member = session.members.get(user_id)
        if member is None:
            raise RpgArenaError('NOT_IN_MATCH', 'Bạn không thuộc phòng đấu nhóm này.', 403)
        if session.status != 'IN_PROGRESS':
            raise RpgArenaError('MATCH_NOT_ACTIVE', f'Phòng đấu đang ở trạng thái {session.status}.', 409)
        q_idx = int(question_index)
        if q_idx < 0 or q_idx >= len(session.questions):
            raise RpgArenaError('INVALID_QUESTION_INDEX', 'Chỉ số câu hỏi không hợp lệ.', 400)
        if q_idx in member.answered_indices:
            return {'alreadySubmitted': True, 'match': session.to_wire()}

        question = session.questions[q_idx]
        server_elapsed = max(400, _now_ms() - session.started_at_ms)
        eff_elapsed = server_elapsed if elapsed_ms is None else max(400, min(int(elapsed_ms), max(server_elapsed + 2500, 120_000)))

        is_ok, acc_pts, note_vi = _grade_qd764_question_on_server(
            question,
            {
                'selectedIndex': selected_index,
                'tfChoices': tf_choices,
                'shortAnswerText': short_answer_text,
            },
        )
        # Chỉ cộng điểm tốc độ khi đạt độ chính xác >= 50 điểm (ngăn khoanh bừa 1 giây lấy điểm tốc độ!)
        speed_pts = max(5, int(round(40 * max(0.0, 1.0 - eff_elapsed / 45_000.0)))) if acc_pts >= 50 else 0
        gained = acc_pts + speed_pts

        member.answered_indices.add(q_idx)
        member.accuracy_score += acc_pts
        member.speed_bonus_score += speed_pts
        member.total_score += gained
        member.total_elapsed_ms += eff_elapsed
        if is_ok:
            member.correct_count += 1

        session.event_feed.append(
            f'[{member.team}] {member.alias} hoàn thành Câu {q_idx + 1}: +{acc_pts} Chính xác +{speed_pts} Tốc độ = +{gained} điểm!'
        )

        # Kiểm tra nếu tất cả người chơi thật đã nộp hết bộ đề -> Chốt kết quả toàn đội & chia thưởng!
        total_q = len(session.questions)
        if all(len(m.answered_indices) >= total_q for m in session.members.values()):
            self._settle_team_pvp_match(session)

        return {
            'submission': {
                'questionIndex': q_idx,
                'isCorrect': is_ok,
                'accuracyPoints': acc_pts,
                'speedBonusPoints': speed_pts,
                'totalGainedPoints': gained,
                'elapsedMs': eff_elapsed,
                'noteVi': note_vi,
            },
            'match': session.to_wire(),
        }

    def finalize_team_pvp_match(self, match_id_or_code: str, *, user_id: str) -> TeamPvpSession:
        session = self.get_team_pvp_match(match_id_or_code)
        if user_id not in session.members:
            raise RpgArenaError('NOT_IN_MATCH', 'Bạn không thuộc phòng đấu nhóm này.', 403)
        if session.status != 'FINISHED':
            self._settle_team_pvp_match(session)
        return session

    def _settle_team_pvp_match(self, session: TeamPvpSession) -> None:
        alpha = session.team_summary('ALPHA')
        omega = session.team_summary('OMEGA')
        a_score, o_score = int(alpha['totalScore']), int(omega['totalScore'])
        if a_score > o_score:
            winner = 'ALPHA'
        elif o_score > a_score:
            winner = 'OMEGA'
        elif int(alpha['accuracyScore']) != int(omega['accuracyScore']):
            winner = 'ALPHA' if int(alpha['accuracyScore']) > int(omega['accuracyScore']) else 'OMEGA'
        elif int(alpha['totalElapsedMs']) != int(omega['totalElapsedMs']) and (a_score > 0 or o_score > 0):
            winner = 'ALPHA' if int(alpha['totalElapsedMs']) < int(omega['totalElapsedMs']) else 'OMEGA'
        else:
            winner = 'DRAW'

        session.status = 'FINISHED'
        session.winner_team = winner
        mvp = max(session.members.values(), key=lambda m: (m.total_score, m.accuracy_score, -m.total_elapsed_ms))
        session.mvp_user_id = mvp.user_id

        win_item = TEAM_PVP_REWARD_ITEMS[len(session.match_id) % len(TEAM_PVP_REWARD_ITEMS)]
        for uid, m in session.members.items():
            is_win = winner == m.team
            is_draw = winner == 'DRAW'
            is_mvp = uid == session.mvp_user_id
            exp_gain = (50 if is_win else (32 if is_draw else 22)) + (10 if is_mvp else 0)
            coin_gain = (28 if is_win else (18 if is_draw else 12)) + (6 if is_mvp else 0)
            session.rewards_by_user[uid] = {
                'team': m.team,
                'outcome': 'WIN' if is_win else ('DRAW' if is_draw else 'PARTICIPATED'),
                'isMvp': is_mvp,
                'expGranted': exp_gain,
                'coinsGranted': coin_gain,
                'itemReward': win_item if (is_win or is_mvp) else {'itemId': 'keo_bac_ha_tap_trung', 'nameVi': 'Kẹo Bạc Hà Tỉnh Táo', 'rarity': 'common'},
            }
            if not m.is_bot:
                self._record_user_combat_event(
                    uid,
                    battle_result='pvp_win' if is_win else None,
                    party_size=session.team_size,
                )


RPG_BATTLE_HUB = RpgBattleArenaHub()
