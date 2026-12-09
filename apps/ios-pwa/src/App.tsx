import React, { useCallback, useEffect, useState } from 'react';
import { AlarmsAndGroupsScreen } from './components/AlarmsAndGroupsScreen';
import { AuthScreen } from './components/AuthScreen';
import { CafeGameScreen } from './components/CafeGameScreen';
import { FocusShiftScreen } from './components/FocusShiftScreen';
import { IosOnboardingGuide } from './components/IosOnboardingGuide';
import { ProfileScreen } from './components/ProfileScreen';
import { WakeChallengeScreen } from './components/WakeChallengeScreen';
import { WebAlarmRingerModal } from './components/WebAlarmRingerModal';
import { connectRealtimeUpdates, iosApi } from './lib/apiClient';
import {
  describeRealtimeEventVi,
  detectIosEnvironment,
  parseUrlLaunchParams,
  showSystemNotification,
} from './lib/iosBridge';
import {
  StoredAuthSession,
  isOnboardingHidden,
  loadPendingOutbox,
  loadStoredSession,
  saveStoredSession,
  setOnboardingHidden,
} from './lib/offlineStore';
import { AlarmItem, AppNotificationItem, HubData } from './types';

export const App: React.FC = () => {
  const launchParams = parseUrlLaunchParams(
    typeof window !== 'undefined' ? window.location.search : ''
  );
  const [session, setSession] = useState<StoredAuthSession | null>(() => loadStoredSession());
  const [bootstrapping, setBootstrapping] = useState<boolean>(Boolean(launchParams.handoffToken));
  const [activeTab, setActiveTab] = useState<
    'alarms' | 'focus' | 'challenge' | 'cafe' | 'profile'
  >(launchParams.isStartChallenge ? 'challenge' : 'alarms');
  const [activeAlarmId, setActiveAlarmId] = useState<string>(launchParams.alarmId);
  const [ringingAlarm, setRingingAlarm] = useState<AlarmItem | null>(null);
  const [fromRingingAlarm, setFromRingingAlarm] = useState<boolean>(launchParams.isStartChallenge);

  const [hub, setHub] = useState<HubData | null>(null);
  const [loadingHub, setLoadingHub] = useState<boolean>(false);
  const [hubErrorVi, setHubErrorVi] = useState<string | null>(null);
  const [guideVisible, setGuideVisible] = useState<boolean>(() => !isOnboardingHidden());
  const [pendingSyncCount, setPendingSyncCount] = useState<number>(
    () => loadPendingOutbox().length
  );
  const [notifications, setNotifications] = useState<AppNotificationItem[]>([]);
  const [showNotifTray, setShowNotifTray] = useState<boolean>(false);

  const iosEnv = detectIosEnvironment();

  const pushAppNotification = useCallback((titleVi: string, bodyVi: string) => {
    setNotifications((prev) =>
      [
        {
          id: `ntf_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
          titleVi,
          bodyVi,
          createdAtIso: new Date().toISOString(),
          unread: true,
        },
        ...prev,
      ].slice(0, 12)
    );
  }, []);

  useEffect(() => {
    if (!launchParams.handoffToken) return;
    let active = true;
    (async () => {
      try {
        const redeemed = await iosApi.redeemSafariHandoff({ token: launchParams.handoffToken });
        if (!active) return;
        setSession(redeemed);
      } catch {
        return;
      } finally {
        if (active) {
          const cleanUrl = new URL(window.location.href);
          cleanUrl.searchParams.delete('handoff');
          window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
          setBootstrapping(false);
        }
      }
    })();
    return () => {
      active = false;
    };
  }, [launchParams.handoffToken]);

  const loadHubData = useCallback(async () => {
    if (!session) return;
    setLoadingHub(true);
    setHubErrorVi(null);
    try {
      await iosApi.flushOfflineOutbox();
      setPendingSyncCount(loadPendingOutbox().length);
      if (launchParams.shortcutConfirmedAlarmId) {
        await iosApi
          .setAlarmIosStatus(launchParams.shortcutConfirmedAlarmId, 'synced')
          .catch(() => undefined);
        pushAppNotification(
          'Đã nối với Đồng hồ iPhone',
          'Phím tắt báo thức vừa tự động xác nhận tạo chuông thành công!'
        );
        const cleanUrl = new URL(window.location.href);
        cleanUrl.searchParams.delete('shortcutConfirmed');
        window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
      }
      const data = await iosApi.fetchHub();
      setHub(data);
    } catch (err) {
      setHubErrorVi(
        err instanceof Error ? err.message : 'Chưa tải được lịch học. Bạn kiểm tra mạng nhé.'
      );
    } finally {
      setLoadingHub(false);
    }
  }, [session, launchParams.shortcutConfirmedAlarmId, pushAppNotification]);

  useEffect(() => {
    if (!session) return;
    void loadHubData();
    void iosApi.refreshOfflineDeck();

    const disconnectWs = connectRealtimeUpdates((event, payload) => {
      const described = describeRealtimeEventVi(event, payload);
      if (described) {
        pushAppNotification(described.titleVi, described.bodyVi);
        void showSystemNotification(described.titleVi, described.bodyVi, '/');
      }
      void loadHubData();
    });

    const onOnline = () => {
      void loadHubData();
    };
    window.addEventListener('online', onOnline);
    return () => {
      disconnectWs();
      window.removeEventListener('online', onOnline);
    };
  }, [session, loadHubData, pushAppNotification]);

  useEffect(() => {
    if (!session || !hub) return;
    const checkDueAlarms = () => {
      if (ringingAlarm || activeTab === 'challenge') return;
      const now = new Date();
      const jsDay = now.getDay();
      const isoDay = jsDay === 0 ? 7 : jsDay;
      const nowMins = now.getHours() * 60 + now.getMinutes();
      const ymd = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;

      const candidates: AlarmItem[] = [...(hub.alarms || [])];
      for (const grp of hub.groups || []) {
        for (const sc of grp.schedules || []) {
          if (sc.myDecision !== 'accepted') continue;
          if (sc.myLinkedAlarmId && candidates.some((a) => a.alarmId === sc.myLinkedAlarmId)) {
            continue;
          }
          candidates.push({
            alarmId: sc.myLinkedAlarmId || `group_sched_${sc.scheduleId}`,
            localTime: sc.localTime,
            timeZone: 'Asia/Ho_Chi_Minh',
            weekdays: sc.weekdays,
            enabled: true,
            label: `Hẹn học nhóm ${grp.name} · Môn ${sc.subjectLabelVi}`,
            subjectCode: sc.subjectCode,
            revision: 1,
            iosSyncStatus: sc.iosSyncStatus,
            iosSyncLabelVi: sc.iosSyncLabelVi,
            shortcutUrl: sc.shortcutUrl,
            wakeChallengeUrl: '',
          });
        }
      }

      for (const alarm of candidates) {
        if (!alarm.enabled) continue;
        if (alarm.weekdays?.length && !alarm.weekdays.includes(isoDay)) continue;
        const [rawH, rawM] = (alarm.localTime || '').split(':');
        const schedH = Number(rawH);
        const schedM = Number(rawM);
        if (!Number.isFinite(schedH) || !Number.isFinite(schedM)) continue;
        const schedMins = schedH * 60 + schedM;
        const diffMins = nowMins - schedMins;
        if (diffMins < 0 || diffMins > 2) continue;

        const firedKey = `mindclock.web.rang.${alarm.alarmId}.${ymd}.${alarm.localTime}`;
        try {
          if (localStorage.getItem(firedKey) === '1') continue;
          localStorage.setItem(firedKey, '1');
        } catch {
          return;
        }
        setRingingAlarm(alarm);
        const isStudy = /hẹn học|học cùng|giờ học|nhóm/i.test(alarm.label || '');
        void showSystemNotification(
          isStudy ? `Đến giờ hẹn học ${alarm.localTime}!` : `Chuông báo thức ${alarm.localTime}`,
          `${alarm.label || 'Đến giờ học bài'} — Chạm để mở câu hỏi tắt chuông!`,
          `/?action=start-challenge&alarmId=${encodeURIComponent(alarm.alarmId)}`
        );
        break;
      }
    };

    checkDueAlarms();
    const timer = window.setInterval(checkDueAlarms, 1000);
    const onVis = () => {
      if (document.visibilityState === 'visible') {
        checkDueAlarms();
      }
    };
    document.addEventListener('visibilitychange', onVis);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener('visibilitychange', onVis);
    };
  }, [session, hub, ringingAlarm, activeTab]);

  if (bootstrapping) {
    return (
      <div className="app-shell">
        <div className="skeleton-box" />
        <div className="skeleton-box" />
      </div>
    );
  }

  if (!session) {
    return (
      <AuthScreen
        onAuthenticated={(next) => {
          setSession(next);
          if (launchParams.isStartChallenge) {
            setActiveTab('challenge');
          }
        }}
      />
    );
  }

  const liveCoins = hub?.walletCoins ?? session.user.coins;
  const focusMins = hub?.todayFocusMinutes ?? 0;
  const unreadCount = notifications.filter((n) => n.unread).length;

  return (
    <div className="app-shell">
      <header className="top-bar">
        <div className="brand-group">
          <img
            src="/icons/icon-192.svg"
            alt="MindClock"
            width={38}
            height={38}
            style={{ borderRadius: 10, flexShrink: 0 }}
          />
          <div style={{ minWidth: 0 }}>
            <h1 className="brand-title">{session.user.alias}</h1>
            <p className="brand-sub">
              {session.user.gradeBand} · {liveCoins} Xu · {focusMins}p học
            </p>
          </div>
        </div>

        <nav className="desktop-nav-tabs" aria-label="Điều hướng máy tính">
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'alarms' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('alarms')}
          >
            Hẹn giờ &amp; Nhóm
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'focus' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('focus')}
          >
            Ca học
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'challenge' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('challenge')}
          >
            Giải bài
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'cafe' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('cafe')}
          >
            Quán Cafe
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'profile' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('profile')}
          >
            Hồ sơ
          </button>
        </nav>

        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', justifyContent: 'flex-end' }}>
          {!iosEnv.isIos && (
            <a
              href="/download/mindclock-android.apk"
              className="btn btn-amber btn-compact"
            >
              Tải Android
            </a>
          )}
          <button
            type="button"
            className={`btn btn-compact ${unreadCount > 0 ? 'btn-amber' : 'btn-secondary'}`}
            onClick={() => {
              setShowNotifTray((v) => !v);
              setNotifications((prev) => prev.map((n) => ({ ...n, unread: false })));
            }}
          >
            {unreadCount > 0 ? `Báo tin (${unreadCount})` : 'Báo tin'}
          </button>
          {!iosEnv.isHomeScreen && (
            <button
              type="button"
              className="btn btn-secondary btn-compact"
              onClick={() => {
                setOnboardingHidden(false);
                setGuideVisible(true);
                setActiveTab('alarms');
              }}
            >
              {iosEnv.isIos ? 'Cài iPhone' : 'Màn hình chính'}
            </button>
          )}
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            onClick={async () => {
              await iosApi.logout();
              setSession(null);
              setHub(null);
            }}
          >
            Thoát
          </button>
        </div>
      </header>

      {session.user.emailVerified === false && activeTab !== 'profile' && (
        <div className="notice-banner notice-warn">
          <span>
            Hộp thư <strong>{session.user.email}</strong> chưa xác thực mã 6 số.
          </span>
          <button
            type="button"
            className="btn btn-amber btn-compact"
            onClick={() => setActiveTab('profile')}
          >
            Nhập mã xác thực
          </button>
        </div>
      )}

      {showNotifTray && (
        <section className="card" aria-label="Bảng thông báo mới">
          <div className="section-heading">
            <span>Thông báo hẹn học &amp; nhóm</span>
            <button
              type="button"
              className="btn btn-ghost btn-compact"
              onClick={() => setShowNotifTray(false)}
            >
              Đóng
            </button>
          </div>
          {notifications.length === 0 ? (
            <div style={{ fontSize: '0.88rem', color: 'var(--ink-muted)' }}>
              Chưa có thông báo mới. Khi bạn bè hẹn học nhóm hoặc giải cứu câu sai, tin nhắn sẽ hiện rõ tại đây.
            </div>
          ) : (
            notifications.map((n) => (
              <div key={n.id} className="sub-box-soft" style={{ marginBottom: 8 }}>
                <div style={{ fontWeight: 800, fontSize: '0.92rem' }}>{n.titleVi}</div>
                <div style={{ fontSize: '0.86rem', marginTop: 2 }}>{n.bodyVi}</div>
              </div>
            ))
          )}
        </section>
      )}

      {pendingSyncCount > 0 && (
        <div className="notice-banner notice-warn">
          <span>Còn {pendingSyncCount} bài vừa giải sẽ tự gửi lên nhóm ngay khi có mạng.</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadHubData}>
            Gửi ngay
          </button>
        </div>
      )}

      {ringingAlarm && (
        <WebAlarmRingerModal
          alarm={ringingAlarm}
          onOpenQuestionToStop={(aid) => {
            setRingingAlarm(null);
            setActiveAlarmId(aid);
            setFromRingingAlarm(true);
            setActiveTab('challenge');
          }}
          onDismissNormalOrAutoStop={() => {
            setRingingAlarm(null);
            setFromRingingAlarm(false);
          }}
        />
      )}

      {activeTab === 'challenge' ? (
        <WakeChallengeScreen
          alarmId={activeAlarmId}
          groups={hub?.groups}
          fromRingingAlarm={fromRingingAlarm}
          onSolveWindowExpired={() => {
            const matched =
              hub?.alarms.find((a) => a.alarmId === activeAlarmId) ||
              (activeAlarmId
                ? {
                    alarmId: activeAlarmId,
                    localTime: '06:00',
                    timeZone: 'Asia/Ho_Chi_Minh',
                    weekdays: [1, 2, 3, 4, 5, 6, 7],
                    enabled: true,
                    label: 'Báo thức chưa hoàn thành câu hỏi',
                    subjectCode: 'TOAN',
                    revision: 1,
                    iosSyncStatus: 'synced',
                    iosSyncLabelVi: 'Đã đồng bộ với Đồng hồ iPhone',
                    shortcutUrl: '',
                    wakeChallengeUrl: '',
                  }
                : null);
            if (matched) {
              setRingingAlarm(matched);
            }
          }}
          onFinishedAndBack={() => {
            const cleanUrl = new URL(window.location.href);
            cleanUrl.searchParams.delete('action');
            cleanUrl.searchParams.delete('alarmId');
            window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
            setFromRingingAlarm(false);
            setActiveTab('alarms');
            void loadHubData();
          }}
        />
      ) : activeTab === 'cafe' ? (
        <CafeGameScreen
          user={session.user}
          coins={liveCoins}
          todayFocusMinutes={focusMins}
          onRefreshHub={loadHubData}
        />
      ) : activeTab === 'focus' ? (
        <FocusShiftScreen
          topicCatalog={hub?.topicCatalog}
          initialShift={hub?.activeFocusShift}
          todayFocusMinutes={focusMins}
          groups={hub?.groups}
          onRefreshHub={loadHubData}
        />
      ) : activeTab === 'profile' ? (
        <ProfileScreen
          user={session.user}
          hub={hub}
          env={iosEnv}
          onUserUpdated={(nextUser) => {
            const nextSession: StoredAuthSession = {
              ...session,
              user: nextUser,
            };
            saveStoredSession(nextSession);
            setSession(nextSession);
          }}
          onOpenInstallGuide={() => {
            setOnboardingHidden(false);
            setGuideVisible(true);
            setActiveTab('alarms');
          }}
          onLogout={async () => {
            await iosApi.logout();
            setSession(null);
            setHub(null);
          }}
        />
      ) : (
        <>
          {guideVisible && hub && (
            <IosOnboardingGuide
              env={iosEnv}
              shortcutConfig={hub.shortcutConfig}
              onHideGuide={() => {
                setOnboardingHidden(true);
                setGuideVisible(false);
              }}
            />
          )}

          {loadingHub && !hub && (
            <div>
              <div className="skeleton-box" />
              <div className="skeleton-box" />
            </div>
          )}

          {hubErrorVi && !hub && (
            <div className="card">
              <h2 className="section-heading">Chưa tải được dữ liệu</h2>
              <p style={{ marginTop: 0 }}>{hubErrorVi}</p>
              <button type="button" className="btn btn-primary btn-full" onClick={loadHubData}>
                Thử lại
              </button>
            </div>
          )}

          {hub && (
            <AlarmsAndGroupsScreen
              hub={hub}
              onRefreshHub={loadHubData}
              onOpenSetupGuide={() => {
                setOnboardingHidden(false);
                setGuideVisible(true);
              }}
              onStartWakeChallengeNow={(aid) => {
                setActiveAlarmId(aid);
                setFromRingingAlarm(false);
                setActiveTab('challenge');
              }}
              onTriggerAlarmRing={(alarm) => {
                setRingingAlarm(alarm);
              }}
              onOpenFocusShift={() => {
                setActiveTab('focus');
              }}
            />
          )}
        </>
      )}

      <nav className="bottom-nav" aria-label="Điều hướng chính">
        <div className="bottom-nav-inner">
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'alarms' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('alarms')}
          >
            Hẹn giờ
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'focus' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('focus')}
          >
            Ca học
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'cafe' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('cafe')}
          >
            Quán Cafe
          </button>
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'profile' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('profile')}
          >
            Hồ sơ
          </button>
        </div>
      </nav>
    </div>
  );
};
