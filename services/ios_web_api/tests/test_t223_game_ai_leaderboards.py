"""Tests for T223 Game Cafe endpoints: Curriculum Topics, Story/Quests, Boss AI FSM, Leaderboards & Titles."""

from __future__ import annotations

from pathlib import Path
import re

from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.main import create_ios_web_app

BANNED_RE = re.compile(
    r'\b(?:API|LLM|JSON|RAG|Elo|FSRS|LaTeX|Prompt|Token|Debug|Mock|Fallback|Schema|Fine-tune)\b',
    re.IGNORECASE,
)


def _client(tmp_path: Path):
    db_file = tmp_path / 't223_game.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        local_auth_jwt_secret='t223_test_jwt_secret_key_for_game_cafe_32c',
        ios_web_public_url='https://mindclock.online',
    )
    return TestClient(create_ios_web_app(cfg))


def test_t223_topics_story_boss_items_leaderboards_and_titles(tmp_path: Path) -> None:
    with _client(tmp_path) as client:
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 't223_student@example.com',
                'password': 'MindClock@2027!',
                'alias': 'Minh Quân 12',
                'gradeBand': 'Lớp 12',
                'selectedSubjects': ['TOAN', 'CONG_NGHE_CN'],
            },
        )
        assert reg.status_code == 201
        tok = reg.json()['data']['idToken']
        hdr = {'Authorization': f'Bearer {tok}'}

        # 1. Curriculum topics (CN vs NN separated!)
        t_toan = client.get('/api/v1/curriculum/topics?grade=12&subjectCode=TOAN', headers=hdr)
        assert t_toan.status_code == 200
        assert len(t_toan.json()['data']['topics']) >= 4

        t_cn = client.get('/api/v1/curriculum/topics?grade=12&subjectCode=CONG_NGHE_CN', headers=hdr)
        t_nn = client.get('/api/v1/curriculum/topics?grade=12&subjectCode=CONG_NGHE_NN', headers=hdr)
        assert t_cn.status_code == 200 and t_nn.status_code == 200
        cn_ids = {x['topicId'] for x in t_cn.json()['data']['topics']}
        nn_ids = {x['topicId'] for x in t_nn.json()['data']['topics']}
        assert cn_ids.isdisjoint(nn_ids)

        # 2. Story progress & quests (zero banned jargon)
        st = client.get('/api/v1/cafe/story-progress', headers=hdr)
        assert st.status_code == 200
        st_data = st.json()['data']
        assert len(st_data['chapters']) == 4
        assert len(st_data['quests']) == 4
        for ch in st_data['chapters']:
            assert not BANNED_RE.search(ch['titleVi'] + ' ' + ch['summaryVi'] + ' ' + ch['quoteVi'])

        # 3. Start Boss battle (CONG_NGHE_CN) & use item & defeat Boss!
        start = client.post(
            '/api/v1/cafe/boss/start',
            headers=hdr,
            json={'grade': 12, 'subjectCode': 'CONG_NGHE_CN', 'topicId': 'ky_thuat_dien_ba_pha'},
        )
        assert start.status_code == 200
        bt = start.json()['data']
        bid = bt['battleId']
        assert bt['boss']['phase'] == 'PROBE'
        assert len(bt['player']['items']) == 4

        use_hint = client.post(
            f'/api/v1/cafe/boss/{bid}/use-item',
            headers=hdr,
            json={'itemId': 'goi_y_linh'},
        )
        assert use_hint.status_code == 200
        assert use_hint.json()['data']['ok'] is True
        assert use_hint.json()['data']['hintVi']

        use_boost = client.post(
            f'/api/v1/cafe/boss/{bid}/use-item',
            headers=hdr,
            json={'itemId': 'pha_giap_minh'},
        )
        assert use_boost.status_code == 200
        assert use_boost.json()['data']['player']['boostActive'] is True

        # Answer correctly to deal boosted damage (34 * 1.5 = 51 -> boss HP = 49)
        ans1 = client.post(
            f'/api/v1/cafe/boss/{bid}/answer',
            headers=hdr,
            json={'chosenOptionIndex': 0},
        )
        assert ans1.status_code == 200
        d1 = ans1.json()['data']
        assert d1['isCorrect'] is True
        assert d1['damageToBoss'] == 51
        assert d1['nextBoss']['hp'] == 49
        assert not BANNED_RE.search(d1['nextBoss']['intentVi'])

        # Answer 2 more turns (turn 2 correct -> boss defeated!)
        ans2 = client.post(
            f'/api/v1/cafe/boss/{bid}/answer',
            headers=hdr,
            json={'chosenOptionIndex': 0},
        )
        assert ans2.status_code == 200
        d2 = ans2.json()['data']
        if d2['status'] == 'active':
            ans3 = client.post(
                f'/api/v1/cafe/boss/{bid}/answer',
                headers=hdr,
                json={'shortAnswerText': '24'},
            )
            assert ans3.status_code == 200
            d2 = ans3.json()['data']
        assert d2['status'] == 'victory'
        assert d2['rewardSummary']['coins'] == 25

        # 4. Claim quest reward (idempotent!)
        c1 = client.post('/api/v1/cafe/quests/daily_boss_1/claim', headers=hdr)
        assert c1.status_code == 200 and c1.json()['data']['claimed'] is True and c1.json()['data']['rewardCoins'] == 20
        c2 = client.post('/api/v1/cafe/quests/daily_boss_1/claim', headers=hdr)
        assert c2.status_code == 200 and c2.json()['data']['rewardCoins'] == 0

        # 5. Leaderboards hub (all 5 tabs) + equip unlocked title
        for period in ('weekly', 'monthly', 'streak', 'boss', 'subject'):
            lb = client.get(f'/api/v1/leaderboards/hub?period={period}&subjectCode=CONG_NGHE_CN', headers=hdr)
            assert lb.status_code == 200
            assert lb.json()['data']['period'] == period
            assert len(lb.json()['data']['entries']) >= 1

        eq = client.post(
            '/api/v1/profile/equip-title',
            headers=hdr,
            json={'titleId': 'sat_thu_lo_hong'},
        )
        assert eq.status_code == 200
        assert eq.json()['data']['equippedTitleVi'] == 'Sát Thủ Lỗ Hổng'

        # 6. App version confirms update loop is OFF
        ver = client.get('/api/v1/app-version')
        assert ver.status_code == 200
        assert ver.json()['data']['forceWebUpdate'] is False
        assert ver.json()['data']['webBuildId'] == '2027.01.03-t223'
