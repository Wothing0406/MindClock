from pathlib import Path

from fastapi.testclient import TestClient
from pydantic import SecretStr

from app.config import Settings
from app.main import create_app


def _make_settings(tmp_path: Path, *, app_env: str = 'production') -> Settings:
    db_file = tmp_path / f't109_{app_env}.db'
    return Settings(
        app_env=app_env,
        database_url=f'sqlite+pysqlite:///{db_file.as_posix()}',
        gemini_api_key=SecretStr('AQ.TEST_FAKE_KEY'),
        gemini_mock_mode=True,
        local_auth_enabled=True,
        local_auth_secret='t109_test_secret_key_for_jwt_hs256_at_least_32b',
        local_dev_bearer_uid_fallback=False,
    )


def test_t109_web_portal_serves_rockstar_ui_and_assets_safely(tmp_path: Path) -> None:
    app = create_app(_make_settings(tmp_path, app_env='production'))
    with TestClient(app) as client:
        # 1. Production giữ cổng /demo & /product tắt (404), nhưng / và /play và /download hoạt động
        assert client.get('/demo').status_code == 404
        assert client.get('/product').status_code == 404

        home = client.get('/')
        assert home.status_code == 200
        assert 'MindClock Study Cafe' in home.text
        assert 'viewport-fit=cover' in home.text
        assert 'maximum-scale' not in home.text
        for control_id in [
            'cafe-canvas',
            'btn-move-up',
            'btn-move-down',
            'btn-move-left',
            'btn-move-right',
            'btn-interact-npc',
            'btn-boss-toggle',
            'btn-open-auth',
            'slider-bgm',
            'slider-sfx',
        ]:
            assert f'id="{control_id}"' in home.text

        play = client.get('/play', follow_redirects=False)
        assert play.status_code == 307
        assert play.headers['location'] == '/#play-cafe'

        dl = client.get('/download')
        assert dl.status_code == 200
        assert 'mindclock-android.apk' in dl.text

        # 2. CSS / JS / Asset cafe_v2 & WAV audio thật
        css = client.get('/web/portal.css')
        js = client.get('/web/portal.js')
        assert css.status_code == 200 and 'prefers-reduced-motion' in css.text
        assert js.status_code == 200
        for key_name in ['KeyW', 'ArrowUp', 'KeyE', 'ShiftLeft', 'KeyM', '/v1/auth/login']:
            assert key_name in js.text

        map_png = client.get('/cafe-assets/maps/cafe-main.png')
        assert map_png.status_code == 200
        assert len(map_png.content) > 1000

        bgm_wav = client.get('/cafe-audio/bgm/lofi_cafe_loop.wav')
        assert bgm_wav.status_code == 200
        assert bgm_wav.content[:4] == b'RIFF'

        # 3. Chặn path traversal & tuyệt đối không lộ asset ngoài cafe_v2 / web assets
        assert client.get('/cafe-assets/../pubspec.yaml').status_code == 404
        assert client.get('/cafe-assets/../../AGENTS.md').status_code == 404
        assert client.get('/cafe-audio/../manifest.json').status_code == 404
        assert client.get('/web/assets/%2e%2e/portal.js').status_code == 404
        assert client.get('/web/assets/..%2F..%2Fmain.py').status_code == 404

        # 4. T111: HEAD requests & Banner Showcase Assets + Không lộ jargon kỹ thuật lên UI
        assert client.head('/').status_code == 200
        assert client.head('/download').status_code == 200
        assert 'ExportOptions.plist' not in home.text
        assert 'PostgreSQL JWT' not in home.text
        assert 'ios-testflight.yml' not in dl.text

        hero_jpg = client.get('/web/assets/hero-banner.jpg')
        dl_jpg = client.get('/web/assets/download-banner.jpg')
        assert hero_jpg.status_code == 200 and len(hero_jpg.content) > 10000
        assert dl_jpg.status_code == 200 and len(dl_jpg.content) > 10000

        # 5. T112 + T119: Showcase 6 Real Badges (>2KB), UI Menu Order Frames (>2KB) & Expanded Order/Arena Items
        for badge_slug in [
            'tan_binh',
            'tho_san_binh_minh',
            'hoc_ba_chuyen_sau',
            'chien_than_ngat_quang',
            'cao_thu_giai_de',
            'huyen_thoai_hoc_ba',
        ]:
            badge_res = client.get(f'/cafe-assets/badges/{badge_slug}.png')
            assert badge_res.status_code == 200 and len(badge_res.content) > 2000

        all_16_poses = [
            'idle-0', 'idle-1', 'idle-2', 'idle-3',
            'walk-0', 'walk-1', 'walk-2', 'walk-3',
            'sit-0', 'sit-1',
            'talk-0', 'talk-1',
            'cast-0', 'cast-1',
            'cheer-0', 'cheer-1',
        ]
        for char_slug in [
            'ms-vy-anh',
            'chi-trang-hoa',
            'anh-nam-sinh',
            'bac-minh-su',
            'co-ha-dia',
            'coach-an-dgnl',
            'khoi-chuyen-sinh',
            'bao-thach-thuc',
        ]:
            for pose in all_16_poses:
                c_res = client.get(f'/cafe-assets/characters/{char_slug}/{pose}.png')
                assert c_res.status_code == 200 and len(c_res.content) > 2000

        for fx_slug in [
            'slash_teal',
            'counter_amber',
            'heal_emerald',
            'victory_burst',
            'focus_halo',
            'walk_dust',
        ]:
            fx_res = client.get(f'/cafe-assets/fx/{fx_slug}/fx-1.png')
            assert fx_res.status_code == 200 and len(fx_res.content) > 2000

        for ui_slug in [
            'menu-order-board-frame',
            'dialogue-box-frame',
            'boss-hud-frame',
            'order-card-frame',
            'victory-banner-frame',
            'stage-clear-frame',
            'defeat-banner-frame',
            'match-vs-crest',
        ]:
            ui_res = client.get(f'/cafe-assets/ui/{ui_slug}.png')
            assert ui_res.status_code == 200 and len(ui_res.content) > 2000

        for item_slug in [
            'battle-cold-brew',
            'ca-phe-sua-da',
            'tra-dao-cam-sa',
            'soda-viet-quat',
            'banh-mi-cafe',
            'tiramisu-cup',
            'combo-morning-tray',
            'order-receipt-ticket',
            'barista-service-bell',
            'morning-alarm-clock',
            'duel-challenge-ticket',
        ]:
            item_res = client.get(f'/cafe-assets/items/{item_slug}.png')
            assert item_res.status_code == 200 and len(item_res.content) > 2000

        assert 'id="order-menu-board-frame"' in home.text
        assert 'data-shop-tab="order"' in home.text
        for web_id in [
            'showcase-panel-badges',
            'showcase-panel-items',
            'btn-open-profile-customizer',
            'profile-customizer-form',
            'prof-title-select',
            'prof-badge-grid',
        ]:
            assert f'id="{web_id}"' in home.text

        # 6. T113: Logo BrandMark SVG chuẩn app, Physics/Sit/Hitbox, Loading, Cốt truyện, Shop, Boss AI & BXH
        assert 'class="brand__svg"' in home.text
        assert 'class="brand__svg"' in dl.text
        assert 'M★' not in home.text
        assert 'M★' not in dl.text
        for t113_id in [
            'stage-loading-overlay',
            'story-progress-bar',
            'btn-sit-toggle',
            'btn-open-shop',
            'btn-open-story',
            'btn-open-leaderboard',
            'btn-create-web-room',
            'boss-subject-select',
            'btn-boss-ai-regen',
            'shop-dialog',
            'story-dialog',
            'leaderboard-dialog',
            'toast-stack',
        ]:
            assert f'id="{t113_id}"' in home.text
        for js_token in [
            'replyTextVi',
            'questionText:',
            '/v1/cafe/npc/dynamic-lines',
            '/v1/questions/personalized',
            '/v1/leaderboard/weekly',
            'KeyF',
            'KeyB',
            'spawnParticles',
            'prefersReducedMotion',
            'triggerBossPanelShake',
        ]:
            assert js_token in js.text

        # 7. T114..T120: Security Headers, SEO, Cache Busting, Google Login, Real Sprites, Boot/VS Loading, Subject Bosses & Victory
        assert home.headers.get('x-content-type-options') == 'nosniff'
        assert home.headers.get('x-frame-options') == 'DENY'
        assert 'content-security-policy' in home.headers
        assert "script-src 'self'" in home.headers['content-security-policy']
        assert '/web/portal.css?v=t126' in home.text
        assert '/web/portal.js?v=t126' in home.text
        # T126: Web Google preload & 3-step onboarding setup wizard
        for t126_id in ['onboarding-dialog', 'btn-open-onboarding', 'ob-subject-grid', 'btn-ob-finish']:
            assert f'id="{t126_id}"' in home.text
        for t126_js in ['preloadAuthProviders', 'openOnboardingWizard', 'setOnboardingStep', 'SUBJECT_LABELS_VI']:
            assert t126_js in js.text
        # T125: PvP 1v1 balance & Group Room mini-event & cleaned legacy dev/cheat code
        for t125_id in [
            'boss-difficulty-select',
            'btn-skill-0',
            'btn-skill-1',
            'btn-skill-2',
            'btn-group-event',
            'group-event-dialog',
        ]:
            assert f'id="{t125_id}"' in home.text
        for t125_js in ['selectBossSkillSlot', 'openGroupMiniEventDialog', 'advanceGroupEventWave', 'updateBossSkillButtons']:
            assert t125_js in js.text
        assert 'btn-hitbox-toggle' not in js.text
        assert 'btn-clean-cache' not in js.text
        assert "btnSkill1.addEventListener('click', () => resolveBossAttempt(true))" not in js.text
        for clock_theme in ['alarm_teal', 'pomodoro_rose', 'deep_gold']:
            for clock_frame in ['tick-12', 'tick-3', 'ring-l', 'ring-r']:
                clk = client.get(f'/cafe-assets/clocks/{clock_theme}/{clock_frame}.png')
                assert clk.status_code == 200 and len(clk.content) > 200
        for t124_id in [
            'room-entry-dialog',
            'inroom-clock-widget',
            'btn-entry-chat-ask',
            'entry-goal-input',
            'btn-inroom-timer-toggle',
        ]:
            assert f'id="{t124_id}"' in home.text
        assert 'data-pick-clock="alarm_teal"' in home.text
        for t124_js in ['openRoomEntrySetup', 'applyRoomEntryAndEnter', 'syncInRoomClockUi']:
            assert t124_js in js.text
        assert 'playFxBurst' in js.text
        for prop_slug in [
            'chalkboard-parabola',
            'espresso-machine',
            'monstera-pot',
            'oak-bookshelf',
            'retro-jukebox',
            'rolling-whiteboard',
            'round-study-table',
            'sunlit-window',
        ]:
            p_res = client.get(f'/cafe-assets/props/{prop_slug}.png')
            assert p_res.status_code == 200 and len(p_res.content) > 2000
        for t122_id in ['game-viewport', 'canvas-rpg-hud', 'btn-cam-toggle', 'btn-fullscreen-game']:
            assert f'id="{t122_id}"' in home.text
        for t122_js in ['MAP_PROPS', 'findPathAStar', 'updateNpcAi', 'hazardZones']:
            assert t122_js in js.text
        for t120_id in [
            'hud-stage',
            'stage-boot-overlay',
            'vs-loading-card',
            'stage-result-overlay',
            'btn-random-boss',
            'btn-result-next-stage',
        ]:
            assert f'id="{t120_id}"' in home.text
        for t120_js in [
            'SUBJECT_BOSS_POOLS',
            'pickBossForSubject',
            'runEngineBootSequence',
            'showStageResult',
        ]:
            assert t120_js in js.text
        assert 'no-store' in home.headers.get('cache-control', '')
        assert 'id="npc-subject-select"' in home.text
        assert 'Trình duyệt Web' in home.text
        assert 'ecoStorageKey' in js.text
        assert 'getStoryChapters' in js.text
        assert 'email rác' not in home.text
        assert 'Chơi thử ngay' not in home.text
        assert 'btn-hitbox-toggle' not in home.text
        assert 'Tối ưu tài nguyên Web' not in home.text
        assert 'id="auth-password-confirm"' in home.text
        assert 'id="btn-google-signin"' in home.text
        for t116_id in [
            'hero-picker-strip',
            'study-subject-select',
            'study-minutes-select',
            'btn-timer-reset',
            'btn-open-rooms-hub',
            'vietsub-roleplay-actions',
            'room-hub-dialog',
            'room-create-form',
            'room-join-code-form',
        ]:
            assert f'id="{t116_id}"' in home.text
        assert '/v1/auth/google' in js.text
        assert '/v1/auth/providers' in js.text
        assert 'validateRealEmailClient' in js.text
        assert 'renderNpcRoleplayActions' in js.text
        assert 'openRoomHubDialog' in js.text
        for full_slug in [
            'ms-vy-anh',
            'chi-trang-hoa',
            'anh-nam-sinh',
            'bac-minh-su',
            'co-ha-dia',
            'coach-an-dgnl',
            'khoi-chuyen-sinh',
            'bao-thach-thuc',
        ]:
            assert f'data-pick-hero="{full_slug}"' in home.text
            assert full_slug in js.text
        assert 'heroDrift' in css.text
        assert 'public, max-age=300' in css.headers.get('cache-control', '')

        robots = client.get('/robots.txt')
        sitemap = client.get('/sitemap.xml')
        assert robots.status_code == 200 and 'Sitemap:' in robots.text
        assert sitemap.status_code == 200 and '<urlset' in sitemap.text


def test_t114_production_rate_limit_and_apk_redirect(tmp_path: Path) -> None:
    cfg = _make_settings(tmp_path, app_env='production')
    cfg.rate_limit_enabled = True
    cfg.rate_limit_auth_per_min = 2
    cfg.apk_download_redirect_url = 'https://github.com/Wothing0406/MindClock/releases/latest/download/mindclock-android.apk'
    app = create_app(cfg)
    with TestClient(app) as client:
        # CDN redirect khi cấu hình APK_DOWNLOAD_REDIRECT_URL
        apk_res = client.get('/download/mindclock-android.apk', follow_redirects=False)
        assert apk_res.status_code == 302
        assert 'releases/latest/download/mindclock-android.apk' in apk_res.headers['location']

        # Sliding-window rate limit chặn từ request thứ 3/phút trên /v1/auth/* (422 before DB hit)
        for _ in range(2):
            r = client.post('/v1/auth/login', json={})
            assert r.status_code == 422
        limited = client.post('/v1/auth/login', json={})
        assert limited.status_code == 429
        assert limited.headers.get('retry-after') == '60'
        assert limited.json()['error']['code'] == 'RATE_LIMITED'


def test_t109_web_auth_syncs_with_app_api(tmp_path: Path) -> None:
    app = create_app(_make_settings(tmp_path, app_env='test'))
    with TestClient(app) as client:
        reg = client.post(
            '/v1/auth/register',
            json={
                'email': 'webplayer109@mindclock.vn',
                'password': 'Password@123',
                'alias': 'WebPlayer109',
            },
        )
        assert reg.status_code == 200
        token = reg.json()['idToken']
        refresh_token = reg.json()['refreshToken']

        login = client.post(
            '/v1/auth/login',
            json={
                'email': 'webplayer109@mindclock.vn',
                'password': 'Password@123',
            },
        )
        assert login.status_code == 200
        assert login.json()['alias'] == 'WebPlayer109'

        refreshed = client.post(
            '/v1/auth/refresh',
            json={'refreshToken': refresh_token},
        )
        assert refreshed.status_code == 200
        token = refreshed.json()['idToken']

        # Token dùng được cho phòng học app, profile /me, progress và ghi phiên học Web -> DB
        headers = {'Authorization': f'Bearer {token}'}
        me = client.get('/v1/me', headers=headers)
        assert me.status_code == 200
        assert me.json()['alias'] == 'WebPlayer109'

        start_study = client.post(
            '/v1/study/sessions',
            headers={**headers, 'Idempotency-Key': 't111_web_start_1'},
            json={
                'clientSessionId': 'web_t111_1',
                'taskTitle': 'Ôn Toán trên Web',
                'subjectCode': 'TOAN',
                'targetMinutes': 25,
            },
        )
        assert start_study.status_code == 200
        session_id = start_study.json()['sessionId']

        finish_study = client.post(
            f'/v1/study/sessions/{session_id}/finish',
            headers={**headers, 'Idempotency-Key': 't111_web_fin_1'},
            json={
                'clientSessionId': 'web_t111_1',
                'finalStatus': 'completed',
                'elapsedWallSeconds': 300,
                'inAppFocusSeconds': 300,
            },
        )
        assert finish_study.status_code == 200

        summary = client.get('/v1/progress/summary', headers=headers)
        assert summary.status_code == 200
        assert summary.json()['xp'] >= 0

        rooms = client.get('/v1/study-rooms/public', headers=headers)
        assert rooms.status_code == 200
        assert 'rooms' in rooms.json()
