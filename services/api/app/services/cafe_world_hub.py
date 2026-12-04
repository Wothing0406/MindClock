from __future__ import annotations

import asyncio
from collections import Counter
from dataclasses import dataclass, field
import math
import re
import time
from typing import Any
import uuid

from fastapi import WebSocket

MAX_PEERS_PER_CHANNEL = 24
PROXIMITY_VOICE_RADIUS_PX = 220.0
MAX_VOICE_NEIGHBORS = 6
STALE_DISCONNECTED_TTL_SECONDS = 30.0
STALE_IDLE_TTL_SECONDS = 120.0

_CONTROL_RE = re.compile(r'[\x00-\x1f\x7f]+')
_ALNUM_CODE_RE = re.compile(r'[^A-Z0-9]')


def sanitize_cafe_chat(raw: str, max_len: int = 120) -> str:
    cleaned = _CONTROL_RE.sub(' ', (raw or '')).strip()
    cleaned = re.sub(r'\s+', ' ', cleaned)
    return cleaned[:max_len]


def normalize_room_channel_id(raw: str | None) -> tuple[str, str, bool]:
    """Chuẩn hóa mã kênh công cộng hoặc Mã Phòng Bạn Bè riêng (`MC-4821` -> `room_MC4821`).
    Trả về `(channel_id, room_code, is_private_room)`."""
    text = (raw or '').strip()
    if not text:
        return 'channel_01', '', False
    lower = text.lower()
    if re.match(r'^channel_\d{2,4}$', lower):
        return lower, '', False
    if lower == 'channel_friends':
        return 'channel_02', '', False
    stripped = re.sub(r'^room[_-]?', '', text, flags=re.IGNORECASE)
    code = _ALNUM_CODE_RE.sub('', stripped.upper())[:10]
    if not code:
        return 'channel_01', '', False
    return f'room_{code}', code, True


@dataclass
class CafePeerSession:
    peer_id: str
    user_id: str | None
    alias: str
    hero_id: str = 'an-nhien'
    grade_level: str = 'Lớp 12'
    zone: str = 'cafe-main'
    x: float = 610.0
    y: float = 490.0
    pose: str = 'idle'
    sitting_table: str = ''
    mic_active: bool = False
    websocket: WebSocket | None = None
    muted_peers: set[str] = field(default_factory=set)
    last_chat_vi: str = ''
    updated_at: float = field(default_factory=time.monotonic)

    def to_wire(self) -> dict[str, Any]:
        return {
            'peerId': self.peer_id,
            'userId': self.user_id,
            'alias': self.alias,
            'heroId': self.hero_id,
            'gradeLevel': self.grade_level,
            'zone': self.zone,
            'x': round(self.x, 1),
            'y': round(self.y, 1),
            'pose': self.pose,
            'sittingTable': self.sitting_table,
            'micActive': self.mic_active,
            'lastChatVi': self.last_chat_vi,
        }


class CafeChannelShard:
    def __init__(
        self,
        channel_id: str,
        label_vi: str,
        capacity: int = MAX_PEERS_PER_CHANNEL,
        *,
        room_code: str = '',
        is_private_room: bool = False,
    ) -> None:
        self.channel_id = channel_id
        self.label_vi = label_vi
        self.capacity = capacity
        self.room_code = room_code
        self.is_private_room = is_private_room
        self.host_zone: str = 'cafe-main'
        self.peers: dict[str, CafePeerSession] = {}

    @property
    def online_count(self) -> int:
        return len(self.peers)

    @property
    def is_full(self) -> bool:
        return len(self.peers) >= self.capacity

    @property
    def active_zone(self) -> str:
        zones = [p.zone for p in self.peers.values() if p.zone]
        if not zones:
            return self.host_zone or 'cafe-main'
        return Counter(zones).most_common(1)[0][0]

    def summary_to_wire(self) -> dict[str, Any]:
        return {
            'channelId': self.channel_id,
            'labelVi': self.label_vi,
            'onlineCount': self.online_count,
            'capacity': self.capacity,
            'isFull': self.is_full,
            'roomCode': self.room_code,
            'isPrivateRoom': self.is_private_room,
            'hostZone': self.active_zone,
        }


class CafeWorldHub:
    """Quản lý phân kênh thế giới Cafe (24 người/kênh) + Phòng Bạn Bè theo Mã (`room_XXXX`),
    đồng bộ vị trí 10Hz, nhảy thẳng tới khu vực chủ phòng (`hostZone`), Bong bóng Chat, Proximity Voice & Xóa Cache Phòng."""

    def __init__(self) -> None:
        self._lock = asyncio.Lock()
        self._channels: dict[str, CafeChannelShard] = {
            'channel_01': CafeChannelShard('channel_01', 'Kênh Quán #01 · Sôi nổi'),
            'channel_02': CafeChannelShard('channel_02', 'Kênh Quán #02 · Yên tĩnh'),
        }

    def _prune_stale_peers_unlocked(self, now_mono: float | None = None) -> int:
        now = now_mono if now_mono is not None else time.monotonic()
        evicted = 0
        empty_private_ids: list[str] = []
        for cid, shard in self._channels.items():
            stale_pids = [
                pid
                for pid, p in shard.peers.items()
                if (p.websocket is None and (now - p.updated_at) > STALE_DISCONNECTED_TTL_SECONDS)
                or ((now - p.updated_at) > STALE_IDLE_TTL_SECONDS and p.websocket is None)
            ]
            for pid in stale_pids:
                shard.peers.pop(pid, None)
                evicted += 1
            if shard.is_private_room and len(shard.peers) == 0:
                empty_private_ids.append(cid)
        for cid in empty_private_ids:
            self._channels.pop(cid, None)
        return evicted

    def _ensure_channel_unlocked(self, channel_id: str) -> CafeChannelShard:
        shard = self._channels.get(channel_id)
        if shard is not None:
            return shard
        norm_id, room_code, is_priv = normalize_room_channel_id(channel_id)
        if norm_id in self._channels:
            return self._channels[norm_id]
        if is_priv:
            shard = CafeChannelShard(
                norm_id,
                f'Phòng Bạn Bè #{room_code}',
                room_code=room_code,
                is_private_room=True,
            )
            self._channels[norm_id] = shard
            return shard
        num_match = re.search(r'(\d+)$', norm_id)
        num_label = num_match.group(1) if num_match else str(len(self._channels) + 1).zfill(2)
        shard = CafeChannelShard(norm_id, f'Kênh Quán #{num_label}')
        self._channels[norm_id] = shard
        return shard

    def _pick_available_channel_unlocked(self, requested_id: str | None) -> CafeChannelShard:
        self._prune_stale_peers_unlocked()
        if requested_id:
            norm_id, room_code, is_priv = normalize_room_channel_id(requested_id)
            if is_priv:
                shard = self._ensure_channel_unlocked(norm_id)
                if not shard.is_full:
                    return shard
            elif norm_id in self._channels and not self._channels[norm_id].is_full:
                return self._channels[norm_id]
            elif norm_id not in self._channels and re.match(r'^channel_\d{2,4}$', norm_id):
                return self._ensure_channel_unlocked(norm_id)

        for shard in self._channels.values():
            if not shard.is_private_room and not shard.is_full:
                return shard

        public_count = sum(1 for s in self._channels.values() if not s.is_private_room)
        new_id = f'channel_{public_count + 1:02d}'
        return self._ensure_channel_unlocked(new_id)

    def list_channels_snapshot(self, friend_user_ids: set[str] | None = None) -> dict[str, Any]:
        friends = friend_user_ids or set()
        channels_wire = [
            s.summary_to_wire()
            for s in self._channels.values()
            if not s.is_private_room or s.online_count > 0
        ]
        friend_locations: list[dict[str, Any]] = []
        if friends:
            for shard in self._channels.values():
                for peer in shard.peers.values():
                    if peer.user_id and peer.user_id in friends:
                        friend_locations.append(
                            {
                                'userId': peer.user_id,
                                'peerId': peer.peer_id,
                                'alias': peer.alias,
                                'heroId': peer.hero_id,
                                'channelId': shard.channel_id,
                                'roomCode': shard.room_code,
                                'channelLabelVi': shard.label_vi,
                                'zone': peer.zone,
                            }
                        )
        return {
            'channels': channels_wire,
            'friendLocations': friend_locations,
            'maxPeersPerChannel': MAX_PEERS_PER_CHANNEL,
            'proximityVoiceRadiusPx': PROXIMITY_VOICE_RADIUS_PX,
        }

    async def clear_room_cache(
        self,
        channel_id: str,
        *,
        requester_peer_id: str | None = None,
    ) -> dict[str, Any]:
        """Xóa cache phòng: loại bỏ toàn bộ ghost peer không còn socket sống, xóa lịch sử bong bóng chat cũ,
        và tự hủy phòng riêng nếu rỗng."""
        norm_id, room_code, _ = normalize_room_channel_id(channel_id)
        evicted_count = 0
        room_deleted = False
        active_remaining = 0
        target_shard: CafeChannelShard | None = None

        async with self._lock:
            evicted_count += self._prune_stale_peers_unlocked()
            shard = self._channels.get(norm_id)
            if shard is not None:
                target_shard = shard
                for pid, peer in list(shard.peers.items()):
                    if peer.websocket is None and pid != requester_peer_id:
                        shard.peers.pop(pid, None)
                        evicted_count += 1
                    else:
                        peer.last_chat_vi = ''
                active_remaining = len(shard.peers)
                if shard.is_private_room and active_remaining == 0:
                    self._channels.pop(norm_id, None)
                    room_deleted = True
                    target_shard = None

        if target_shard is not None:
            await self._broadcast_channel(
                target_shard,
                {
                    'type': 'room_cache_cleared',
                    'channelId': norm_id,
                    'roomCode': room_code,
                    'evictedGhostPeers': evicted_count,
                    'peers': [p.to_wire() for p in target_shard.peers.values()],
                },
            )

        return {
            'channelId': norm_id,
            'roomCode': room_code,
            'evictedGhostPeers': evicted_count,
            'activePeersRemaining': active_remaining,
            'roomDeleted': room_deleted,
        }

    async def reserve_or_join_channel(
        self,
        *,
        requested_channel_id: str | None,
        peer_id: str | None,
        user_id: str | None,
        alias: str,
        hero_id: str,
        grade_level: str,
        preferred_zone: str | None = None,
    ) -> dict[str, Any]:
        async with self._lock:
            pid = (peer_id or f'peer_{uuid.uuid4().hex[:10]}').strip()[:48]
            for old_shard in list(self._channels.values()):
                if pid in old_shard.peers and old_shard.peers[pid].websocket is None:
                    old_shard.peers.pop(pid, None)
            shard = self._pick_available_channel_unlocked(requested_channel_id)
            other_peers = [p for p in shard.peers.values() if p.peer_id != pid]
            resolved_zone = (
                other_peers[0].zone
                if other_peers
                else ((preferred_zone or '').strip()[:32] or shard.host_zone or 'cafe-main')
            )
            if not other_peers and preferred_zone:
                shard.host_zone = resolved_zone

            existing = shard.peers.get(pid)
            if existing is None:
                existing = CafePeerSession(
                    peer_id=pid,
                    user_id=user_id,
                    alias=(alias or 'Học sinh').strip()[:40] or 'Học sinh',
                    hero_id=(hero_id or 'an-nhien').strip()[:40] or 'an-nhien',
                    grade_level=(grade_level or 'Lớp 12').strip()[:24] or 'Lớp 12',
                    zone=resolved_zone,
                )
                shard.peers[pid] = existing
            else:
                existing.alias = (alias or existing.alias).strip()[:40]
                existing.hero_id = (hero_id or existing.hero_id).strip()[:40]
                existing.grade_level = (grade_level or existing.grade_level).strip()[:24]
                existing.zone = resolved_zone
                existing.updated_at = time.monotonic()

            return {
                'assignedChannel': shard.summary_to_wire(),
                'hostZone': shard.active_zone,
                'roomCode': shard.room_code,
                'selfPeer': existing.to_wire(),
                'peers': [p.to_wire() for p in shard.peers.values() if p.peer_id != pid],
            }

    async def attach_websocket(
        self,
        *,
        channel_id: str,
        peer_id: str,
        user_id: str | None,
        alias: str,
        hero_id: str,
        grade_level: str,
        websocket: WebSocket,
        initial_zone: str = '',
    ) -> tuple[CafeChannelShard, CafePeerSession]:
        async with self._lock:
            shard = self._pick_available_channel_unlocked(channel_id)
            other_peers = [p for p in shard.peers.values() if p.peer_id != peer_id]
            target_zone = (
                other_peers[0].zone
                if other_peers
                else (initial_zone.strip()[:32] or shard.host_zone or 'cafe-main')
            )
            if not other_peers and initial_zone.strip():
                shard.host_zone = target_zone

            session = shard.peers.get(peer_id)
            if session is None:
                session = CafePeerSession(
                    peer_id=peer_id,
                    user_id=user_id,
                    alias=(alias or 'Học sinh').strip()[:40] or 'Học sinh',
                    hero_id=(hero_id or 'an-nhien').strip()[:40] or 'an-nhien',
                    grade_level=(grade_level or 'Lớp 12').strip()[:24] or 'Lớp 12',
                    zone=target_zone,
                    websocket=websocket,
                )
                shard.peers[peer_id] = session
            else:
                session.websocket = websocket
                session.user_id = user_id or session.user_id
                session.alias = (alias or session.alias).strip()[:40]
                session.hero_id = (hero_id or session.hero_id).strip()[:40]
                session.grade_level = (grade_level or session.grade_level).strip()[:24]
                session.zone = target_zone
                session.updated_at = time.monotonic()

        await self._send_safe(
            websocket,
            {
                'type': 'channel_welcome',
                'channel': shard.summary_to_wire(),
                'hostZone': shard.active_zone,
                'roomCode': shard.room_code,
                'selfPeer': session.to_wire(),
                'peers': [p.to_wire() for p in shard.peers.values() if p.peer_id != peer_id],
            },
        )
        await self._broadcast_channel(
            shard,
            {'type': 'peer_joined', 'peer': session.to_wire()},
            exclude_peer_id=peer_id,
        )
        return shard, session

    async def detach_websocket(self, shard: CafeChannelShard, peer_id: str) -> None:
        removed = False
        async with self._lock:
            if peer_id in shard.peers:
                shard.peers.pop(peer_id, None)
                removed = True
            if shard.is_private_room and len(shard.peers) == 0:
                self._channels.pop(shard.channel_id, None)
        if removed:
            await self._broadcast_channel(
                shard,
                {'type': 'peer_left', 'peerId': peer_id},
                exclude_peer_id=peer_id,
            )

    async def handle_client_packet(
        self,
        shard: CafeChannelShard,
        sender: CafePeerSession,
        packet: dict[str, Any],
    ) -> None:
        msg_type = str(packet.get('type') or '').strip()
        sender.updated_at = time.monotonic()

        if msg_type == 'move':
            sender.x = float(packet.get('x', sender.x))
            sender.y = float(packet.get('y', sender.y))
            if packet.get('zone'):
                sender.zone = str(packet['zone'])[:32]
                shard.host_zone = sender.zone
            if packet.get('pose'):
                sender.pose = str(packet['pose'])[:24]
            if 'sittingTable' in packet:
                sender.sitting_table = str(packet.get('sittingTable') or '')[:32]
            if packet.get('heroId'):
                sender.hero_id = str(packet['heroId'])[:40]
            if packet.get('alias'):
                sender.alias = str(packet['alias'])[:40]
            if 'micActive' in packet:
                sender.mic_active = bool(packet.get('micActive'))
            await self._broadcast_channel(
                shard,
                {'type': 'peer_state', 'peer': sender.to_wire()},
                exclude_peer_id=sender.peer_id,
            )

        elif msg_type == 'clear_room_cache':
            await self.clear_room_cache(shard.channel_id, requester_peer_id=sender.peer_id)

        elif msg_type == 'chat':
            text_vi = sanitize_cafe_chat(str(packet.get('text') or ''))
            if not text_vi:
                return
            sender.last_chat_vi = text_vi
            await self._broadcast_channel(
                shard,
                {
                    'type': 'chat_bubble',
                    'peerId': sender.peer_id,
                    'alias': sender.alias,
                    'zone': sender.zone,
                    'textVi': text_vi,
                },
                exclude_peer_id=None,
                respect_mute_sender=sender.peer_id,
            )

        elif msg_type == 'voice_signal':
            sender.mic_active = bool(packet.get('micActive', True))
            target_peer_id = str(packet.get('targetPeerId') or '').strip()
            candidates: list[tuple[float, CafePeerSession]] = []
            for peer in list(shard.peers.values()):
                if peer.peer_id == sender.peer_id or peer.websocket is None:
                    continue
                if sender.peer_id in peer.muted_peers:
                    continue
                if peer.zone != sender.zone:
                    continue
                if target_peer_id and peer.peer_id != target_peer_id:
                    continue
                same_table = (
                    bool(sender.sitting_table)
                    and sender.sitting_table == peer.sitting_table
                )
                dist = math.hypot(peer.x - sender.x, peer.y - sender.y)
                if same_table or dist <= PROXIMITY_VOICE_RADIUS_PX:
                    candidates.append((0.0 if same_table else dist, peer))

            candidates.sort(key=lambda item: item[0])
            payload_out = {
                'type': 'voice_signal',
                'fromPeerId': sender.peer_id,
                'alias': sender.alias,
                'micActive': sender.mic_active,
                'sdpOrIce': packet.get('sdpOrIce'),
                'speakingLevel': float(packet.get('speakingLevel', 0.5)),
            }
            for _, target_peer in candidates[:MAX_VOICE_NEIGHBORS]:
                if target_peer.websocket is not None:
                    await self._send_safe(target_peer.websocket, payload_out)

        elif msg_type in {'friend_invite', 'table_invite', 'whisper'}:
            target_id = str(packet.get('targetPeerId') or '').strip()
            target = shard.peers.get(target_id)
            if target is not None and target.websocket is not None:
                if sender.peer_id not in target.muted_peers:
                    await self._send_safe(
                        target.websocket,
                        {
                            'type': msg_type,
                            'fromPeerId': sender.peer_id,
                            'fromUserId': sender.user_id,
                            'fromAlias': sender.alias,
                            'textVi': sanitize_cafe_chat(str(packet.get('text') or ''), max_len=100),
                            'zone': sender.zone,
                        },
                    )

        elif msg_type == 'mute_peer':
            target_id = str(packet.get('targetPeerId') or '').strip()
            muted = bool(packet.get('muted', True))
            if target_id:
                if muted:
                    sender.muted_peers.add(target_id)
                else:
                    sender.muted_peers.discard(target_id)

    async def _broadcast_channel(
        self,
        shard: CafeChannelShard,
        payload: dict[str, Any],
        *,
        exclude_peer_id: str | None = None,
        respect_mute_sender: str | None = None,
    ) -> None:
        for peer in list(shard.peers.values()):
            if exclude_peer_id and peer.peer_id == exclude_peer_id:
                continue
            if respect_mute_sender and respect_mute_sender in peer.muted_peers:
                continue
            if peer.websocket is not None:
                await self._send_safe(peer.websocket, payload)

    @staticmethod
    async def _send_safe(ws: WebSocket, payload: dict[str, Any]) -> None:
        try:
            await ws.send_json(payload)
        except Exception:
            pass
