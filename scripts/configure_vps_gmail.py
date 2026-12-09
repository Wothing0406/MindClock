#!/usr/bin/env python3
"""Cấu hình nhanh Gmail App Password (16 ký tự) & kiểm tra kết nối SMTP trên VPS MindClock.

Cách dùng từ máy cá nhân:
  python scripts/configure_vps_gmail.py \
      --gmail ten_cua_ban@gmail.com \
      --app-password "abcd efgh ijkl mnop" \
      --vps-host 100.127.204.9 \
      --vps-user quang \
      --vps-password "123"
"""
from __future__ import annotations

import argparse
import os
import re
import smtplib
import sys


def normalize_gmail_app_password(raw_pw: str) -> str:
    clean = (raw_pw or '').strip().replace(' ', '')
    if len(clean) != 16 or not clean.isalnum():
        raise ValueError(
            f'Mật khẩu ứng dụng Gmail phải gồm đúng 16 chữ/số (hiện tại {len(clean)} ký tự sau khi bỏ dấu cách).'
        )
    return clean


def probe_local_smtp_login(gmail_addr: str, clean_pw: str) -> int:
    """Thử đăng nhập thật vào smtp.gmail.com qua cổng 587 (STARTTLS) hoặc 465 (SSL)."""
    last_exc: Exception | None = None
    for port in (587, 465):
        try:
            if port == 465:
                with smtplib.SMTP_SSL('smtp.gmail.com', 465, timeout=12) as client:
                    client.ehlo()
                    client.login(gmail_addr, clean_pw)
            else:
                with smtplib.SMTP('smtp.gmail.com', 587, timeout=12) as client:
                    client.ehlo()
                    client.starttls()
                    client.ehlo()
                    client.login(gmail_addr, clean_pw)
            return port
        except smtplib.SMTPAuthenticationError as exc:
            raise RuntimeError(
                'Google từ chối đăng nhập SMTP. Hãy chắc chắn bạn dùng Mật khẩu ứng dụng 16 ký tự '
                '(không phải mật khẩu đăng nhập Gmail thường) và tài khoản đã bật Xác minh 2 bước.'
            ) from exc
        except Exception as exc:  # noqa: BLE001
            last_exc = exc
    raise RuntimeError(f'Không kết nối được smtp.gmail.com (587/465): {type(last_exc).__name__}')


def upsert_env_text(
    original: str,
    updates: dict[str, str],
) -> str:
    lines = original.splitlines()
    remaining = dict(updates)
    out_lines: list[str] = []
    for line in lines:
        m = re.match(r'^\s*([A-Z0-9_]+)\s*=', line)
        if m and m.group(1) in remaining:
            key = m.group(1)
            out_lines.append(f'{key}={remaining.pop(key)}')
        else:
            out_lines.append(line)
    for key, val in remaining.items():
        out_lines.append(f'{key}={val}')
    return '\n'.join(out_lines).rstrip('\n') + '\n'


def main() -> int:
    parser = argparse.ArgumentParser(description='Cấu hình Gmail SMTP cho VPS MindClock')
    parser.add_argument('--gmail', required=True, help='Địa chỉ Gmail gửi mã 6 số (VD: mindclock.app@gmail.com)')
    parser.add_argument('--app-password', required=True, help='Mật khẩu ứng dụng 16 ký tự của Google')
    parser.add_argument('--sender-name', default='MindClock', help='Tên hiển thị người gửi')
    parser.add_argument('--google-client-id', default='', help='(Tùy chọn) Cập nhật GOOGLE_OAUTH_CLIENT_ID')
    parser.add_argument('--vps-host', default=os.environ.get('MINDCLOCK_VPS_HOST', '100.127.204.9'))
    parser.add_argument('--vps-user', default=os.environ.get('MINDCLOCK_VPS_USER', 'quang'))
    parser.add_argument('--vps-password', default=os.environ.get('MINDCLOCK_VPS_PASSWORD', ''))
    parser.add_argument('--remote-env', default='/home/quang/MindClock/deploy/selfhost/.env')
    parser.add_argument('--verify-only', action='store_true', help='Chỉ kiểm tra đăng nhập Gmail SMTP, không sửa VPS')
    args = parser.parse_args()

    gmail_addr = args.gmail.strip().lower()
    if '@' not in gmail_addr:
        print('Lỗi: Địa chỉ --gmail không hợp lệ.', file=sys.stderr)
        return 1

    try:
        clean_pw = normalize_gmail_app_password(args.app_password)
        best_port = probe_local_smtp_login(gmail_addr, clean_pw)
    except Exception as exc:  # noqa: BLE001
        print(f'Lỗi kiểm tra Gmail: {exc}', file=sys.stderr)
        return 1

    print(f'[OK] Đã xác thực đăng nhập Gmail SMTP thành công qua smtp.gmail.com:{best_port}.')
    if args.verify_only:
        return 0

    if not args.vps_password:
        print('Lỗi: Cần truyền --vps-password hoặc biến môi trường MINDCLOCK_VPS_PASSWORD để cập nhật VPS.', file=sys.stderr)
        return 1

    try:
        import paramiko
    except ImportError:
        print('Lỗi: Chưa cài paramiko (`pip install paramiko`).', file=sys.stderr)
        return 1

    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    ssh.connect(args.vps_host, username=args.vps_user, password=args.vps_password, timeout=15)
    try:
        sftp = ssh.open_sftp()
        with sftp.open(args.remote_env, 'r') as rf:
            raw_env = rf.read().decode('utf-8')

        updates = {
            'SMTP_HOST': 'smtp.gmail.com',
            'SMTP_PORT': str(best_port),
            'SMTP_USER': gmail_addr,
            'SMTP_PASSWORD': clean_pw,
            'SMTP_FROM_EMAIL': f'{args.sender_name.strip()} <{gmail_addr}>',
        }
        if args.google_client_id.strip():
            updates['GOOGLE_OAUTH_CLIENT_ID'] = args.google_client_id.strip()

        updated_env = upsert_env_text(raw_env, updates)
        with sftp.open(args.remote_env, 'w') as wf:
            wf.write(updated_env)
        sftp.close()

        restart_cmd = (
            'cd /home/quang/MindClock && '
            'docker compose --env-file deploy/selfhost/.env '
            '-f deploy/selfhost/docker-compose.selfhost.yml --profile tunnel '
            'up -d api ios-web-api'
        )
        _stdin, stdout, stderr = ssh.exec_command(restart_cmd, timeout=120)
        rc = stdout.channel.recv_exit_status()
        if rc != 0:
            err_txt = stderr.read().decode('utf-8', errors='replace')
            print(f'Lỗi khởi động lại dịch vụ trên VPS: {err_txt}', file=sys.stderr)
            return 1
        print('[OK] Đã cập nhật deploy/selfhost/.env và khởi động lại api + ios-web-api trên VPS!')
        return 0
    finally:
        ssh.close()


if __name__ == '__main__':
    raise SystemExit(main())
