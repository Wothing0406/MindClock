import React, { useCallback, useEffect, useState } from 'react';
import { AlarmsAndGroupsScreen } from './components/AlarmsAndGroupsScreen';
import { AuthScreen } from './components/AuthScreen';
import { IosOnboardingGuide } from './components/IosOnboardingGuide';
import { WakeChallengeScreen } from './components/WakeChallengeScreen';
import { connectRealtimeUpdates, iosApi } from './lib/apiClient';
import { detectIosEnvironment, parseUrlLaunchParams } from './lib/iosBridge';
import {
  StoredAuthSession,
  isOnboardingHidden,
  loadPendingOutbox,
  loadStoredSession,
  setOnboardingHidden,
} from './lib/offlineStore';
import { HubData } from './types';

export const App: React.FC = () => {
  const launchParams = parseUrlLaunchParams(
    typeof window !== 'undefined' ? window.location.search : ''
  );
  const [session, setSession] = useState<StoredAuthSession | null>(() => loadStoredSession());
  const [bootstrapping, setBootstrapping] = useState<boolean>(Boolean(launchParams.handoffToken));
  const [activeTab, setActiveTab] = useState<'alarms' | 'challenge'>(
    launchParams.isStartChallenge ? 'challenge' : 'alarms'
  );
  const [activeAlarmId, setActiveAlarmId] = useState<string>(launchParams.alarmId);

  const [hub, setHub] = useState<HubData | null>(null);
  const [loadingHub, setLoadingHub] = useState<boolean>(false);
  const [hubErrorVi, setHubErrorVi] = useState<string | null>(null);
  const [guideVisible, setGuideVisible] = useState<boolean>(() => !isOnboardingHidden());
  const [pendingSyncCount, setPendingSyncCount] = useState<number>(
    () => loadPendingOutbox().length
  );

  const iosEnv = detectIosEnvironment();

  // Tự động nhận phiên đăng nhập khi mở lần đầu từ biểu tượng Màn hình chính (?handoff=...)
  useEffect(() => {
    if (!launchParams.handoffToken) return;
    let active = true;
    (async () => {
      try {
        const redeemed = await iosApi.redeemSafariHandoff({ token: launchParams.handoffToken });
        if (!active) return;
        setSession(redeemed);
      } catch {
        // Nếu mã hết hạn, người dùng vẫn ở màn đăng nhập bình thường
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
  }, [session, launchParams.shortcutConfirmedAlarmId]);

  useEffect(() => {
    if (!session) return;
    void loadHubData();
    void iosApi.refreshOfflineDeck();

    const disconnectWs = connectRealtimeUpdates(() => {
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
  }, [session, loadHubData]);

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
              {session.user.gradeBand} · {session.user.coins} Xu
            </p>
          </div>
        </div>

        <div style={{ display: 'flex', gap: 6 }}>
          <button
            type="button"
            className="btn btn-secondary btn-compact"
            onClick={() => {
              setOnboardingHidden(false);
              setGuideVisible(true);
              setActiveTab('alarms');
            }}
          >
            Hướng dẫn iPhone
          </button>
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

      {pendingSyncCount > 0 && (
        <div className="notice-banner notice-warn">
          <span>Còn {pendingSyncCount} bài vừa giải sẽ tự gửi lên nhóm ngay khi có mạng.</span>
          <button type="button" className="btn btn-secondary btn-compact" onClick={loadHubData}>
            Gửi ngay
          </button>
        </div>
      )}

      {activeTab === 'challenge' ? (
        <WakeChallengeScreen
          alarmId={activeAlarmId}
          onFinishedAndBack={() => {
            const cleanUrl = new URL(window.location.href);
            cleanUrl.searchParams.delete('action');
            cleanUrl.searchParams.delete('alarmId');
            window.history.replaceState({}, '', cleanUrl.pathname + cleanUrl.search);
            setActiveTab('alarms');
            void loadHubData();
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
                setActiveTab('challenge');
              }}
            />
          )}
        </>
      )}

      {/* Thanh điều hướng một tay dưới đáy màn hình (tránh vùng thanh điều hướng Safari) */}
      <nav className="bottom-nav" aria-label="Điều hướng chính">
        <div className="bottom-nav-inner">
          <button
            type="button"
            className={`btn btn-compact ${activeTab === 'alarms' ? 'btn-primary' : 'btn-secondary'}`}
            onClick={() => setActiveTab('alarms')}
          >
            Báo thức &amp; Nhóm
          </button>
          <button
            type="button"
            className={`btn btn-compact ${
              activeTab === 'challenge' ? 'btn-primary' : 'btn-secondary'
            }`}
            onClick={() => setActiveTab('challenge')}
          >
            Giải bài mở mắt
          </button>
        </div>
      </nav>
    </div>
  );
};
