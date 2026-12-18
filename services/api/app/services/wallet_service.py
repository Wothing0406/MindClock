from __future__ import annotations

from typing import Any
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.db.models import AlarmSession, UserWallet, WalletLedger

MORNING_WAKE_COINS = 30
STREAK_MILESTONE_STARS = 5
MAX_BREAK_TICKETS = 1
BREAK_TICKET_COST_COINS = 100
BREAK_TICKET_COST_STARS = 2
STREAK_SHIELD_COST_COINS = 45
STREAK_SHIELD_COST_STARS = 3


class WalletDomainError(Exception):
    def __init__(self, status_code: int, code: str, message_vi: str) -> None:
        super().__init__(message_vi)
        self.status_code = status_code
        self.code = code
        self.message_vi = message_vi


def get_or_create_wallet(db: Session, user_id: str) -> UserWallet:
    wallet = db.get(UserWallet, user_id)
    if wallet is None:
        wallet = UserWallet(
            user_id=user_id,
            coins=30,
            stars=0,
            break_tickets=0,
            streak_shields=0,
        )
        db.add(wallet)
        db.flush()
    return wallet


def wallet_to_wire(db: Session, wallet: UserWallet) -> dict[str, Any]:
    recent = list(
        db.scalars(
            select(WalletLedger)
            .where(WalletLedger.user_id == wallet.user_id)
            .order_by(desc(WalletLedger.created_at))
            .limit(15)
        )
    )
    return {
        'coins': wallet.coins,
        'stars': wallet.stars,
        'breakTickets': wallet.break_tickets,
        'maxBreakTickets': MAX_BREAK_TICKETS,
        'streakShields': wallet.streak_shields,
        'prices': {
            'breakTicketCoins': BREAK_TICKET_COST_COINS,
            'breakTicketStars': BREAK_TICKET_COST_STARS,
            'streakShieldCoins': STREAK_SHIELD_COST_COINS,
            'streakShieldStars': STREAK_SHIELD_COST_STARS,
        },
        'recentLedger': [
            {
                'id': item.id,
                'currency': item.currency,
                'delta': item.delta,
                'reasonVi': item.reason,
                'sourceType': item.source_type,
                'createdAt': item.created_at.isoformat(),
            }
            for item in recent
        ],
    }


def _has_ledger_key(db: Session, user_id: str, idempotency_key: str) -> bool:
    return (
        db.scalar(
            select(WalletLedger.id).where(
                WalletLedger.user_id == user_id,
                WalletLedger.idempotency_key == idempotency_key,
            )
        )
        is not None
    )


def award_morning_alarm_wallet(
    db: Session,
    *,
    user_id: str,
    session_id: str,
    current_streak: int,
) -> tuple[int, int]:
    """Cộng +30 Xu khi giải đúng Báo thức Sáng Chính (+5 Sao nếu đạt mốc Chuỗi chia hết cho 7)."""
    wallet = get_or_create_wallet(db, user_id)
    coin_key = f'wake_coins:{session_id}'
    if _has_ledger_key(db, user_id, coin_key):
        return 0, 0

    wallet.coins += MORNING_WAKE_COINS
    db.add(
        WalletLedger(
            user_id=user_id,
            currency='coins',
            delta=MORNING_WAKE_COINS,
            reason='Giải đúng Báo thức Sáng Chính (+30 Xu)',
            source_type='morning_alarm',
            source_id=session_id,
            idempotency_key=coin_key,
        )
    )

    stars_awarded = 0
    if current_streak > 0 and current_streak % 7 == 0:
        star_key = f'streak_milestone:{current_streak}:{session_id}'
        if not _has_ledger_key(db, user_id, star_key):
            wallet.stars += STREAK_MILESTONE_STARS
            stars_awarded = STREAK_MILESTONE_STARS
            db.add(
                WalletLedger(
                    user_id=user_id,
                    currency='stars',
                    delta=STREAK_MILESTONE_STARS,
                    reason=f'Thưởng mốc Chuỗi {current_streak} ngày (+5 Sao)',
                    source_type='streak_milestone',
                    source_id=session_id,
                    idempotency_key=star_key,
                )
            )
    db.flush()
    return MORNING_WAKE_COINS, stars_awarded


def earn_wallet_reward(
    db: Session,
    *,
    user_id: str,
    source_type: str,
    source_id: str,
    duration_minutes: int,
    idempotency_key: str,
) -> tuple[UserWallet, int]:
    wallet = get_or_create_wallet(db, user_id)
    if _has_ledger_key(db, user_id, idempotency_key):
        return wallet, 0

    if source_type == 'burn_clock':
        if duration_minutes >= 45:
            delta = 40
        elif duration_minutes >= 25:
            delta = 20
        elif duration_minutes >= 15:
            delta = 15
        else:
            delta = 8
        reason = f'Hoàn thành Bàn Đốt Giờ {duration_minutes} phút (+{delta} Xu)'
    elif source_type == 'boss_victory':
        stage_clamped = min(max(int(duration_minutes or 0), 0), 10)
        delta = 25 + stage_clamped * 4
        reason = f'Vượt ải đối thủ quán học (+{delta} Xu)'
    elif source_type == 'group_study':
        delta = 25
        reason = 'Hoàn thành phiên học nhóm (+25 Xu)'
    else:
        raise WalletDomainError(400, 'INVALID_EARN_SOURCE', 'Nguồn nhận thưởng không hợp lệ.')

    wallet.coins += delta
    db.add(
        WalletLedger(
            user_id=user_id,
            currency='coins',
            delta=delta,
            reason=reason,
            source_type=source_type,
            source_id=source_id,
            idempotency_key=idempotency_key,
        )
    )
    db.flush()
    return wallet, delta


def buy_wallet_item(
    db: Session,
    *,
    user_id: str,
    item_type: str,
    pay_with: str,
    cost_override: int | None,
    item_name: str | None,
    idempotency_key: str,
) -> UserWallet:
    wallet = get_or_create_wallet(db, user_id)
    if _has_ledger_key(db, user_id, idempotency_key):
        return wallet

    if item_type == 'break_ticket':
        if wallet.break_tickets >= MAX_BREAK_TICKETS:
            raise WalletDomainError(
                409,
                'BREAK_TICKET_CAP_REACHED',
                'Túi chỉ chứa tối đa 1 Vé Phá Chuông — hãy dùng hết trước khi mua mới.',
            )
        if pay_with == 'stars':
            if wallet.stars < BREAK_TICKET_COST_STARS:
                raise WalletDomainError(400, 'INSUFFICIENT_STARS', 'Chưa đủ Sao để đổi Vé Phá Chuông.')
            wallet.stars -= BREAK_TICKET_COST_STARS
            spend_curr, spend_delta = 'stars', -BREAK_TICKET_COST_STARS
        else:
            if wallet.coins < BREAK_TICKET_COST_COINS:
                raise WalletDomainError(
                    400,
                    'INSUFFICIENT_COINS',
                    f'Cần {BREAK_TICKET_COST_COINS} Xu để mua Vé Phá Chuông.',
                )
            wallet.coins -= BREAK_TICKET_COST_COINS
            spend_curr, spend_delta = 'coins', -BREAK_TICKET_COST_COINS
        wallet.break_tickets += 1
        db.add(
            WalletLedger(
                user_id=user_id,
                currency=spend_curr,
                delta=spend_delta,
                reason='Mua 1 Vé Phá Chuông (tối đa 1/1 trong túi)',
                source_type='shop_break_ticket',
                source_id='break_ticket',
                idempotency_key=idempotency_key,
            )
        )
    elif item_type == 'streak_shield':
        if pay_with == 'stars':
            if wallet.stars < STREAK_SHIELD_COST_STARS:
                raise WalletDomainError(400, 'INSUFFICIENT_STARS', 'Chưa đủ Sao để đổi Khiên Giữ Chuỗi.')
            wallet.stars -= STREAK_SHIELD_COST_STARS
            spend_curr, spend_delta = 'stars', -STREAK_SHIELD_COST_STARS
        else:
            if wallet.coins < STREAK_SHIELD_COST_COINS:
                raise WalletDomainError(
                    400,
                    'INSUFFICIENT_COINS',
                    f'Cần {STREAK_SHIELD_COST_COINS} Xu để mua Khiên Giữ Chuỗi.',
                )
            wallet.coins -= STREAK_SHIELD_COST_COINS
            spend_curr, spend_delta = 'coins', -STREAK_SHIELD_COST_COINS
        wallet.streak_shields += 1
        db.add(
            WalletLedger(
                user_id=user_id,
                currency=spend_curr,
                delta=spend_delta,
                reason='Mua 1 Khiên Giữ Chuỗi',
                source_type='shop_streak_shield',
                source_id='streak_shield',
                idempotency_key=idempotency_key,
            )
        )
    elif item_type == 'cafe_item':
        cost = max(5, min(500, int(cost_override or 12)))
        if wallet.coins < cost:
            raise WalletDomainError(400, 'INSUFFICIENT_COINS', f'Chưa đủ {cost} Xu để gọi món / mở vật phẩm.')
        wallet.coins -= cost
        db.add(
            WalletLedger(
                user_id=user_id,
                currency='coins',
                delta=-cost,
                reason=f'Quán Cafe: {(item_name or "Gọi món Barista").strip()[:80]}',
                source_type='cafe_shop',
                source_id=(item_name or 'cafe_item')[:48],
                idempotency_key=idempotency_key,
            )
        )
    else:
        raise WalletDomainError(400, 'INVALID_ITEM_TYPE', 'Loại vật phẩm không hợp lệ.')

    db.flush()
    return wallet


def consume_break_ticket_or_coins_for_alarm(
    db: Session,
    *,
    user_id: str,
    session_id: str | None,
    use_coins_directly: bool,
    idempotency_key: str,
) -> UserWallet:
    wallet = get_or_create_wallet(db, user_id)
    if _has_ledger_key(db, user_id, idempotency_key):
        return wallet

    if not use_coins_directly and wallet.break_tickets > 0:
        wallet.break_tickets -= 1
        db.add(
            WalletLedger(
                user_id=user_id,
                currency='break_ticket',
                delta=-1,
                reason='Dùng 1 Vé Phá Chuông tắt báo thức sáng (0 Chuỗi)',
                source_type='alarm_break_ticket',
                source_id=session_id or '',
                idempotency_key=idempotency_key,
            )
        )
    elif use_coins_directly or wallet.coins >= BREAK_TICKET_COST_COINS:
        if wallet.coins < BREAK_TICKET_COST_COINS:
            raise WalletDomainError(
                400,
                'NO_BREAK_TICKET_OR_COINS',
                f'Bạn không có Vé Phá Chuông và chưa đủ {BREAK_TICKET_COST_COINS} Xu — hãy giải câu hỏi hoặc bấm Đổi câu khác!',
            )
        wallet.coins -= BREAK_TICKET_COST_COINS
        db.add(
            WalletLedger(
                user_id=user_id,
                currency='coins',
                delta=-BREAK_TICKET_COST_COINS,
                reason=f'Phá chuông khẩn cấp (-{BREAK_TICKET_COST_COINS} Xu · 0 Chuỗi)',
                source_type='alarm_break_coins',
                source_id=session_id or '',
                idempotency_key=idempotency_key,
            )
        )
    else:
        raise WalletDomainError(
            400,
            'NO_BREAK_TICKET_OR_COINS',
            f'Bạn không có Vé Phá Chuông và chưa đủ {BREAK_TICKET_COST_COINS} Xu — hãy giải câu hỏi hoặc bấm Đổi câu khác!',
        )

    if session_id:
        sess = db.get(AlarmSession, session_id)
        if sess is not None and sess.user_id == user_id and sess.state != 'completed':
            sess.state = 'abandoned'
            sess.version += 1

    db.flush()
    return wallet
