from __future__ import annotations

import plistlib
from pathlib import Path
from urllib.parse import parse_qs, urlparse

from fastapi.testclient import TestClient

from app.config import IosWebApiSettings
from app.main import create_ios_web_app


def test_t168_auto_shortcuts_bundle_feed_manifest_and_zero_code_catalog(tmp_path: Path) -> None:
    db_file = tmp_path / 't168_test.db'
    cfg = IosWebApiSettings(
        app_env='test',
        database_url=f'sqlite:///{db_file.as_posix()}',
        local_auth_jwt_secret='t168_test_jwt_secret_key_for_auto_shortcuts_32ch',
        ios_web_public_url='https://mindclock.online',
    )
    with TestClient(create_ios_web_app(cfg)) as client:
        # 1. Manifest declares all quick shortcuts
        manifest_resp = client.get('/api/v1/pwa/manifest.webmanifest')
        assert manifest_resp.status_code == 200
        manifest = manifest_resp.json()
        assert len(manifest.get('shortcuts', [])) >= 5
        shortcut_urls = [s['url'] for s in manifest['shortcuts']]
        assert '/?action=start-exam' in shortcut_urls
        assert '/?action=start-focus' in shortcut_urls
        assert '/?action=open-group' in shortcut_urls

        # 2. Register student & verify topic catalog has zero programming language names
        reg = client.post(
            '/api/v1/auth/register',
            json={
                'email': 'hocsinh12.t168@gmail.com',
                'password': 'MindClock@2026!',
                'alias': 'Minh T168',
                'gradeBand': 'Lớp 12',
                'selectedSubjects': ['TOAN', 'TIN_HOC'],
            },
        )
        assert reg.status_code == 201
        tok = reg.json()['data']['idToken']
        headers = {'Authorization': f'Bearer {tok}'}

        hub = client.get('/api/v1/hub', headers=headers)
        assert hub.status_code == 200
        hub_data = hub.json()['data']
        tin_topics = ' '.join(t['titleVi'] for t in hub_data['topicCatalog']['TIN_HOC'])
        for banned in ('Python', 'HTML', 'CSS', 'SQL', 'JavaScript', 'C++', 'Mở URL'):
            assert banned not in tin_topics
            assert banned not in ' '.join(hub_data['shortcutConfig']['autoRecipeStepsVi'])

        # 3. Shortcut catalog endpoint & hub shortcutConfig expose all 5 shortcuts + webcal feed
        cat_resp = client.get('/api/v1/shortcuts/catalog', headers=headers)
        assert cat_resp.status_code == 200
        cat_data = cat_resp.json()['data']
        assert cat_data['webcalFeedUrl'].startswith('webcal://mindclock.online/api/v1/shortcuts/alarms-feed.ics?token=')
        keys = [item['key'] for item in cat_data['shortcuts']]
        assert keys == ['alarm_sync', 'wake_challenge', 'focus_desk', 'exam_room', 'streak_group']

        # 4. Zero dead unsigned .shortcut URLs in catalog; .mobileconfig WebClip & iCloud link persistence work
        for item in cat_data['shortcuts']:
            assert '.shortcut' not in item['installFileUrl']
        assert hub_data['shortcutConfig']['hasIcloudLink'] is False
        assert hub_data['shortcutConfig']['icloudInstallUrl'] == ''

        mc_resp = client.get('/api/v1/shortcuts/mindclock.mobileconfig')
        assert mc_resp.status_code == 200
        assert 'application/x-apple-aspen-config' in mc_resp.headers['content-type']
        parsed_profile = plistlib.loads(mc_resp.content)
        assert parsed_profile['PayloadType'] == 'Configuration'
        assert len(parsed_profile['PayloadContent']) == 2
        assert parsed_profile['PayloadContent'][0]['PayloadType'] == 'com.apple.webClip.managed'
        assert parsed_profile['PayloadContent'][0]['URL'] == 'https://mindclock.online/'

        # Legacy .shortcut route redirects cleanly instead of downloading an unsigned binary plist
        legacy_resp = client.get('/api/v1/shortcuts/file/alarm_sync.shortcut', follow_redirects=False)
        assert legacy_resp.status_code == 302
        assert legacy_resp.headers['location'].endswith('/api/v1/shortcuts/mindclock.mobileconfig')

        # Save a signed iCloud Shortcut link (phimtat.vn-style) and verify 1-tap propagation
        signed_link = 'https://www.icloud.com/shortcuts/0123456789abcdef0123456789abcdef'
        save_resp = client.post(
            '/api/v1/shortcuts/icloud-link',
            headers=headers,
            json={'icloudUrl': signed_link, 'shortcutKey': 'alarm_sync'},
        )
        assert save_resp.status_code == 200
        assert save_resp.json()['data']['icloudUrl'] == signed_link

        hub_after = client.get('/api/v1/hub', headers=headers).json()['data']
        assert hub_after['shortcutConfig']['hasIcloudLink'] is True
        assert hub_after['shortcutConfig']['icloudInstallUrl'] == signed_link

        legacy_after = client.get('/api/v1/shortcuts/file/alarm_sync.shortcut', follow_redirects=False)
        assert legacy_after.status_code == 302
        assert legacy_after.headers['location'] == signed_link

        # 5. Create an alarm and verify live calendar feed (.ics) works via signed feed token
        cr_alarm = client.post(
            '/api/v1/alarms',
            headers=headers,
            json={
                'localTime': '05:45',
                'weekdays': [1, 2, 3, 4, 5],
                'enabled': True,
                'label': 'Dậy ôn Toán sáng',
                'subjectCode': 'TOAN',
                'challengeMode': 'short_review',
            },
        )
        assert cr_alarm.status_code == 201

        feed_qs = parse_qs(urlparse(cat_data['httpsFeedUrl']).query)
        feed_token = feed_qs['token'][0]
        ics_resp = client.get(f'/api/v1/shortcuts/alarms-feed.ics?token={feed_token}')
        assert ics_resp.status_code == 200
        assert 'BEGIN:VCALENDAR' in ics_resp.text
        assert 'BEGIN:VALARM' in ics_resp.text
        assert '054500' in ics_resp.text
