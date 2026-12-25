#!/usr/bin/env bash
set -euo pipefail

PANEL_DIR="/var/www/pterodactyl"
STATE_DIR="/var/lib/renclouds-protect"
ORIG_DIR="$STATE_DIR/original"
BACKUP_DIR="/root/renclouds-backup-$(date +%F-%H%M%S)"
VIEW_REL="resources/views/errors/renclouds-403.blade.php"
GUARD_REL="app/Support/RenCloudsGuard.php"
LOG_REL="storage/logs/renclouds-guard.log"

TARGETS=(
  "app/Http/Controllers/Admin/Servers/ServerController.php"
  "app/Http/Controllers/Admin/ServersController.php"
  "app/Http/Controllers/Admin/Servers/ServerTransferController.php"
  "app/Http/Controllers/Admin/UserController.php"
  "app/Http/Controllers/Admin/LocationController.php"
  "app/Http/Controllers/Admin/Nodes/NodeController.php"
  "app/Http/Controllers/Admin/Nests/NestController.php"
  "app/Http/Controllers/Admin/Settings/IndexController.php"
  "app/Http/Controllers/Admin/ApiController.php"
  "app/Http/Controllers/Admin/DatabaseController.php"
  "app/Http/Controllers/Admin/MountController.php"
  "app/Http/Controllers/Api/Client/ApiKeyController.php"
  "app/Http/Controllers/Api/Client/TwoFactorController.php"
  "app/Http/Controllers/Api/Client/Servers/ServerController.php"
  "app/Http/Controllers/Api/Client/Servers/FileController.php"
  "resources/views/layouts/admin.blade.php"
)

require_panel() {
  if [ ! -d "$PANEL_DIR" ]; then
    echo "Folder $PANEL_DIR tidak ditemukan."
    exit 1
  fi
}

save_original_if_missing() {
  mkdir -p "$ORIG_DIR"
  for rel in "${TARGETS[@]}"; do
    src="$PANEL_DIR/$rel"
    dst="$ORIG_DIR/$rel"
    if [ -f "$src" ] && [ ! -f "$dst" ]; then
      mkdir -p "$(dirname "$dst")"
      cp -p "$src" "$dst"
    fi
  done
}

backup_current() {
  mkdir -p "$BACKUP_DIR"
  for rel in "${TARGETS[@]}"; do
    src="$PANEL_DIR/$rel"
    if [ -f "$src" ]; then
      mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
      cp -p "$src" "$BACKUP_DIR/$rel"
    fi
  done
}

clear_laravel_cache() {
  (
    cd "$PANEL_DIR"
    php artisan view:clear
    php artisan config:clear
    php artisan cache:clear
  )
}

write_html_403_view() {
  mkdir -p "$(dirname "$PANEL_DIR/$VIEW_REL")"
  cat <<'EOF' > "$PANEL_DIR/$VIEW_REL"
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>403 - AKSES DI TOLAK OLEH REN CLOUDS !</title>
  <style>
    :root {
      --bg: #050814;
      --card: #0b1224;
      --cyan: #38bdf8;
      --red: #fb7185;
      --amber: #fbbf24;
      --text: #f8fafc;
      --muted: #94a3b8;
    }

    * { box-sizing: border-box; }

    body {
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      padding: 24px;
      overflow: hidden;
      background:
        radial-gradient(circle at 18% 15%, rgba(56, 189, 248, 0.2), transparent 42%),
        radial-gradient(circle at 82% 85%, rgba(251, 113, 133, 0.18), transparent 45%),
        var(--bg);
      color: var(--text);
      font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
    }

    .grid-bg {
      position: fixed;
      inset: 0;
      background-image:
        linear-gradient(to right, rgba(148, 163, 184, 0.06) 1px, transparent 1px),
        linear-gradient(to bottom, rgba(148, 163, 184, 0.06) 1px, transparent 1px);
      background-size: 36px 36px;
      mask-image: radial-gradient(circle at center, #000 35%, transparent 82%);
      pointer-events: none;
      animation: gridDrift 18s linear infinite;
    }

    @keyframes gridDrift {
      from { transform: translate3d(0, 0, 0); }
      to   { transform: translate3d(36px, 36px, 0); }
    }

    .card {
      position: relative;
      width: 100%;
      max-width: 620px;
      background: rgba(11, 18, 36, 0.92);
      border: 1px solid rgba(251, 113, 133, 0.45);
      border-radius: 22px;
      padding: 34px 28px;
      text-align: center;
      backdrop-filter: blur(12px);
      box-shadow:
        0 28px 80px rgba(0, 0, 0, 0.7),
        0 0 0 1px rgba(56, 189, 248, 0.12) inset;
      animation: cardEnter 0.55s cubic-bezier(0.16, 1, 0.3, 1) both;
    }

    .card::after {
      content: "";
      position: absolute;
      left: 16px;
      right: 16px;
      height: 2px;
      background: linear-gradient(90deg, transparent, var(--cyan), var(--red), transparent);
      opacity: 0.65;
      pointer-events: none;
      animation: scanLine 3.6s ease-in-out infinite;
    }

    @keyframes cardEnter {
      from { opacity: 0; transform: translateY(18px) scale(0.97); }
      to   { opacity: 1; transform: translateY(0) scale(1); }
    }

    @keyframes scanLine {
      0%, 100% { top: 14px; opacity: 0.15; }
      50%      { top: calc(100% - 16px); opacity: 0.85; }
    }

    .hero-svg-wrap {
      position: relative;
      width: 124px;
      height: 124px;
      margin: 0 auto 14px;
      display: grid;
      place-items: center;
    }

    .pulse-ring {
      position: absolute;
      inset: 8px;
      border-radius: 999px;
      border: 2px solid rgba(251, 113, 133, 0.55);
      animation: pulseRing 2.2s ease-out infinite;
    }

    @keyframes pulseRing {
      0%   { transform: scale(0.85); opacity: 0.9; }
      100% { transform: scale(1.38); opacity: 0; }
    }

    .shield-float { animation: floatY 3s ease-in-out infinite; }
    @keyframes floatY {
      0%, 100% { transform: translateY(0); }
      50%      { transform: translateY(-6px); }
    }

    .orbit-dash {
      transform-origin: 60px 60px;
      animation: spinSlow 9s linear infinite;
    }
    @keyframes spinSlow {
      from { transform: rotate(0deg); }
      to   { transform: rotate(360deg); }
    }

    .badge {
      display: inline-flex;
      align-items: center;
      gap: 7px;
      padding: 6px 13px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 700;
      letter-spacing: 0.1em;
      color: var(--cyan);
      background: rgba(56, 189, 248, 0.12);
      border: 1px solid rgba(56, 189, 248, 0.35);
      margin-bottom: 12px;
    }

    h1 {
      margin: 0 0 10px;
      font-size: clamp(20px, 3.6vw, 26px);
      letter-spacing: 0.03em;
      line-height: 1.25;
      color: #fecdd3;
      text-shadow: 0 0 24px rgba(251, 113, 133, 0.35);
    }

    .warn-msg {
      margin: 0 auto 12px;
      max-width: 520px;
      padding: 12px 16px;
      border-radius: 14px;
      background: rgba(251, 113, 133, 0.14);
      border: 1px solid rgba(251, 113, 133, 0.45);
      color: #ffe4e6;
      font-size: 15px;
      font-weight: 700;
      line-height: 1.5;
    }

    p {
      margin: 0 auto 22px;
      max-width: 500px;
      color: var(--muted);
      font-size: 13px;
      line-height: 1.65;
    }

    .icon-strip {
      display: flex;
      justify-content: center;
      gap: 10px;
      flex-wrap: wrap;
      margin-bottom: 22px;
    }

    .pill {
      display: inline-flex;
      align-items: center;
      gap: 7px;
      padding: 7px 12px;
      border-radius: 12px;
      font-size: 12px;
      color: #e2e8f0;
      background: rgba(15, 23, 42, 0.85);
      border: 1px solid rgba(148, 163, 184, 0.22);
    }

    .pill svg { color: var(--amber); }

    .actions {
      display: flex;
      justify-content: center;
      gap: 10px;
      flex-wrap: wrap;
    }

    .btn {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      padding: 10px 18px;
      border-radius: 12px;
      font-size: 14px;
      font-weight: 700;
      text-decoration: none;
      transition: transform 0.18s ease, filter 0.18s ease;
    }

    .btn:hover { transform: translateY(-2px); filter: brightness(1.08); }
    .btn-primary { background: linear-gradient(135deg, #38bdf8, #0284c7); color: #04101d; }
    .btn-ghost {
      color: var(--text);
      background: rgba(15, 23, 42, 0.75);
      border: 1px solid rgba(148, 163, 184, 0.3);
    }

    .foot {
      margin-top: 22px;
      padding-top: 14px;
      border-top: 1px solid rgba(148, 163, 184, 0.18);
      display: inline-flex;
      align-items: center;
      gap: 8px;
      font-size: 12px;
      color: var(--muted);
    }

    .cloud-pulse { color: var(--cyan); animation: cloudGlow 2.4s ease-in-out infinite; }
    @keyframes cloudGlow {
      0%, 100% { opacity: 0.65; transform: scale(0.98); }
      50%      { opacity: 1; transform: scale(1.05); }
    }

    .welcome-toast {
      position: fixed;
      right: 20px;
      bottom: 20px;
      z-index: 40;
      display: flex;
      align-items: center;
      gap: 11px;
      max-width: 310px;
      padding: 12px 14px;
      border-radius: 15px;
      background: rgba(11, 18, 36, 0.94);
      border: 1px solid rgba(56, 189, 248, 0.42);
      box-shadow: 0 16px 38px rgba(0, 0, 0, 0.55);
      backdrop-filter: blur(10px);
      pointer-events: none;
      animation: welcomeAutoHide 4.8s cubic-bezier(0.16, 1, 0.3, 1) forwards;
    }

    .welcome-ic {
      flex: 0 0 auto;
      width: 34px;
      height: 34px;
      border-radius: 10px;
      display: grid;
      place-items: center;
      color: var(--cyan);
      background: rgba(56, 189, 248, 0.14);
      border: 1px solid rgba(56, 189, 248, 0.3);
    }

    .welcome-title { font-size: 12px; font-weight: 700; color: #f8fafc; line-height: 1.25; }
    .welcome-sub { font-size: 11px; color: var(--muted); margin-top: 2px; line-height: 1.35; }

    @keyframes welcomeAutoHide {
      0%   { opacity: 0; transform: translate3d(0, 18px, 0) scale(0.96); }
      12%  { opacity: 1; transform: translate3d(0, 0, 0) scale(1); }
      78%  { opacity: 1; transform: translate3d(0, 0, 0) scale(1); }
      100% { opacity: 0; transform: translate3d(0, 14px, 0) scale(0.96); visibility: hidden; }
    }
  </style>
</head>
<body>
  <div class="grid-bg" aria-hidden="true"></div>

  <main class="card">
    <div class="hero-svg-wrap" aria-hidden="true">
      <div class="pulse-ring"></div>
      <svg class="shield-float" width="120" height="120" viewBox="0 0 120 120" fill="none">
        <circle class="orbit-dash" cx="60" cy="60" r="52" stroke="#38bdf8" stroke-opacity="0.45" stroke-width="2" stroke-dasharray="7 9"/>
        <path d="M60 18L94 31V58C94 81 79 97 60 104C41 97 26 81 26 58V31L60 18Z"
              fill="rgba(251, 113, 133, 0.16)" stroke="#fb7185" stroke-width="2.6"/>
        <path d="M48 48L72 72M72 48L48 72" stroke="#fecdd3" stroke-width="4" stroke-linecap="round"/>
      </svg>
    </div>

    <div class="badge">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
        <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/>
        <path d="M12 9v4M12 17h.01"/>
      </svg>
      HTTP 403 • SUPER ADMIN ID 1 ONLY
    </div>

    <h1>AKSES DI TOLAK OLEH REN CLOUDS !</h1>

    <div class="warn-msg">
      Gausah nakal bangsat {{ $namauser ?? (auth()->user()->username ?? auth()->user()->name ?? 'unknown') }} Laporan di catat di Server !
    </div>

    <p>{{ $detail ?? 'Hanya Super Admin (ID 1) yang boleh membuka server orang lain, mengganti password user lain, atau mengakses API Key.' }}</p>

    <div class="icon-strip" aria-hidden="true">
      <span class="pill">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <rect x="3" y="11" width="18" height="11" rx="2"/>
          <path d="M7 11V7a5 5 0 0 1 10 0v4"/>
        </svg>
        Anti Intip Server
      </span>
      <span class="pill">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <circle cx="12" cy="12" r="10"/>
          <path d="M4.93 4.93l14.14 14.14"/>
        </svg>
        Anti Ganti Pass
      </span>
      <span class="pill">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <path d="M21 2l-2 2m-7.61 7.61a5.5 5.5 0 1 1-7.778 7.778 5.5 5.5 0 0 1 7.777-7.777zm0 0L15.5 7.5m0 0l3 3L22 7l-3-3m-3.5 3.5L19 4"/>
        </svg>
        API Key ID 1
      </span>
    </div>

    <div class="actions">
      <a class="btn btn-primary" href="/admin">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
          <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>
        </svg>
        Kembali ke Admin
      </a>
      <a class="btn btn-ghost" href="/">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
          <path d="M19 12H5M12 19l-7-7 7-7"/>
        </svg>
        Beranda
      </a>
    </div>

    <div class="foot">
      <svg class="cloud-pulse" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/>
      </svg>
      REN CLOUDS ANIMATED GUARD
    </div>
  </main>

  <aside class="welcome-toast" aria-hidden="true">
    <span class="welcome-ic">
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
        <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/>
      </svg>
    </span>
    <div>
      <div class="welcome-title">Welcome to Ren Clouds Guard</div>
      <div class="welcome-sub">Proteksi aktif • Notifikasi hilang otomatis</div>
    </div>
  </aside>
</body>
</html>
EOF
}

write_guard_class() {
  mkdir -p "$(dirname "$PANEL_DIR/$GUARD_REL")"
  cat <<'EOF' > "$PANEL_DIR/$GUARD_REL"
<?php

namespace Pterodactyl\Support;

use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Request;

class RenCloudsGuard
{
    public static function requireSuperAdmin(?string $detail = null): void
    {
        $user = Auth::user();
        if (!$user || (int) $user->id !== 1) {
            self::deny($detail ?? 'Menu ini dan akses API Key khusus Super Admin (ID 1).');
        }
    }

    public static function requireOwnerOrSuperAdmin(?int $ownerId, ?string $detail = null): void
    {
        $user = Auth::user();
        if (!$user) {
            self::deny('Sesi tidak valid. Silakan login ulang.');
        }
        if ((int) $user->id === 1) {
            return;
        }
        if ($ownerId === null || (int) $ownerId !== (int) $user->id) {
            self::deny($detail ?? 'Anda tidak diizinkan membuka atau mengubah server milik pengguna lain.');
        }
    }

    public static function deny(string $detail): never
    {
        $user = Auth::user();
        $namauser = $user->username ?? $user->name ?? $user->email ?? 'guest';
        $userId = $user->id ?? 0;

        $line = sprintf(
            "[%s] Gausah nakal bangsat %s Laporan di catat di Server ! | user_id=%s | ip=%s | %s /%s | detail=%s\n",
            now()->toDateTimeString(),
            $namauser,
            $userId,
            Request::ip() ?? '-',
            Request::method(),
            ltrim(Request::path(), '/'),
            $detail
        );

        try {
            file_put_contents(storage_path('logs/renclouds-guard.log'), $line, FILE_APPEND | LOCK_EX);
        } catch (\Throwable $e) {
            Log::warning('RenCloudsGuard log write failed: ' . $e->getMessage());
        }

        $response = response()->view('errors.renclouds-403', [
            'namauser' => $namauser,
            'detail' => $detail,
        ], 403);

        throw new HttpResponseException($response);
    }
}
EOF
}

install_protect() {
  require_panel
  save_original_if_missing
  backup_current
  write_html_403_view
  write_guard_class
  mkdir -p "$(dirname "$PANEL_DIR/$LOG_REL")"
  touch "$PANEL_DIR/$LOG_REL"

  php -r '
  $superAdminFiles = [
      "/var/www/pterodactyl/app/Http/Controllers/Admin/ApiController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Api/Client/ApiKeyController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/LocationController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/Nodes/NodeController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/Nests/NestController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/Settings/IndexController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/DatabaseController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Admin/MountController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Api/Client/TwoFactorController.php",
  ];

  foreach ($superAdminFiles as $file) {
      if (!file_exists($file)) continue;
      $src = file_get_contents($file);
      if (strpos($src, "RenCloudsGuard::requireSuperAdmin()") === false) {
          $src = preg_replace("/namespace ([^;]+);/", "namespace $1;\n\nuse Pterodactyl\\Support\\RenCloudsGuard;", $src, 1);
          $src = preg_replace("/(public function index\([^\)]*\)[^{]*\{)/", "$1\n        RenCloudsGuard::requireSuperAdmin();", $src, 1);
          file_put_contents($file, $src);
      }
  }

  $serverFiles = [
      "/var/www/pterodactyl/app/Http/Controllers/Admin/Servers/ServerController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Api/Client/Servers/ServerController.php",
      "/var/www/pterodactyl/app/Http/Controllers/Api/Client/Servers/FileController.php",
  ];

  foreach ($serverFiles as $file) {
      if (!file_exists($file)) continue;
      $src = file_get_contents($file);
      if (strpos($src, "RenCloudsGuard::requireOwnerOrSuperAdmin") === false) {
          $src = preg_replace("/namespace ([^;]+);/", "namespace $1;\n\nuse Pterodactyl\\Support\\RenCloudsGuard;", $src, 1);
          $src = preg_replace("/(public function (?:view|index)\([^\)]*Server\s+\\\$server[^\)]*\)[^{]*\{)/", "$1\n        RenCloudsGuard::requireOwnerOrSuperAdmin(\$server->owner_id);", $src, 1);
          file_put_contents($file, $src);
      }
  }

  $userFile = "/var/www/pterodactyl/app/Http/Controllers/Admin/UserController.php";
  if (file_exists($userFile)) {
      $src = file_get_contents($userFile);
      if (strpos($src, "RenCloudsGuard::deny") === false) {
          $src = preg_replace("/namespace ([^;]+);/", "namespace $1;\n\nuse Pterodactyl\\Support\\RenCloudsGuard;", $src, 1);
          $block = "if ((\$request->user()?->id ?? 0) !== 1 && (int) \$user->id !== (int) \$request->user()?->id && \$request->filled(\"password\")) { RenCloudsGuard::deny(\"Ganti password pengguna lain hanya boleh oleh Super Admin ID 1.\"); }";
          $src = preg_replace("/(public function update\([^\)]*\)[^{]*\{)/", "$1\n        " . $block, $src, 1);
          file_put_contents($userFile, $src);
      }
  }
  '

  clear_laravel_cache
  echo "INSTALL PROTECT SELESAI."
  echo "Log laporan   : $PANEL_DIR/$LOG_REL"
  echo "Snapshot asli : $ORIG_DIR"
  echo "Backup sesi    : $BACKUP_DIR"
}

uninstall_protect() {
  require_panel
  if [ ! -d "$ORIG_DIR" ]; then
    echo "Snapshot asli tidak ditemukan di $ORIG_DIR. Tidak ada yang di-restore."
    exit 1
  fi

  backup_current
  restored=0
  for rel in "${TARGETS[@]}"; do
    orig="$ORIG_DIR/$rel"
    dst="$PANEL_DIR/$rel"
    if [ -f "$orig" ]; then
      mkdir -p "$(dirname "$dst")"
      cp -p "$orig" "$dst"
      restored=$((restored + 1))
    fi
  done

  rm -f "$PANEL_DIR/$VIEW_REL" "$PANEL_DIR/$GUARD_REL"
  clear_laravel_cache
  echo "UNINSTALL PROTECT SELESAI. File dikembalikan ke asli: $restored"
  echo "Backup sebelum uninstall: $BACKUP_DIR"
}

case "${1:-}" in
  install)
    install_protect
    ;;
  uninstall)
    uninstall_protect
    ;;
  *)
    echo "Pakai: sudo $0 {install|uninstall}"
    exit 1
    ;;
esac
