#!/usr/bin/env bash
set -euo pipefail

PANEL_DIR="/var/www/pterodactyl"
STATE_DIR="/var/lib/renclouds-protect"
ORIG_DIR="$STATE_DIR/original"
BACKUP_DIR="/root/renclouds-backup-$(date +%F-%H%M%S)"
VIEW_REL="resources/views/errors/renclouds-403.blade.php"
GUARD_REL="app/Support/RenCloudsGuard.php"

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
      --bg: #050811;
      --card: #0c1324;
      --border: rgba(248, 113, 113, 0.55);
      --cyan: #38bdf8;
      --red: #f87171;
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
      background:
        radial-gradient(circle at 20% 15%, rgba(56, 189, 248, 0.16), transparent 45%),
        radial-gradient(circle at 80% 85%, rgba(239, 68, 68, 0.16), transparent 45%),
        var(--bg);
      color: var(--text);
      font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
    }
    .card {
      width: 100%;
      max-width: 580px;
      background: rgba(12, 19, 36, 0.94);
      border: 1px solid var(--border);
      border-radius: 18px;
      padding: 32px;
      text-align: center;
      box-shadow: 0 28px 70px rgba(0, 0, 0, 0.65);
    }
    .icons {
      display: flex;
      justify-content: center;
      gap: 12px;
      margin-bottom: 18px;
      flex-wrap: wrap;
    }
    .ic {
      width: 50px;
      height: 50px;
      border-radius: 14px;
      display: grid;
      place-items: center;
      background: rgba(239, 68, 68, 0.12);
      border: 1px solid rgba(248, 113, 113, 0.4);
      color: var(--red);
    }
    .badge {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 5px 12px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 700;
      letter-spacing: 0.08em;
      color: var(--cyan);
      background: rgba(56, 189, 248, 0.12);
      border: 1px solid rgba(56, 189, 248, 0.35);
      margin-bottom: 12px;
    }
    h1 {
      margin: 0 0 10px;
      font-size: 22px;
      line-height: 1.3;
      color: #fecaca;
    }
    p {
      margin: 0 0 22px;
      color: var(--muted);
      font-size: 14px;
      line-height: 1.65;
    }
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
      padding: 10px 16px;
      border-radius: 10px;
      font-size: 14px;
      font-weight: 600;
      text-decoration: none;
      border: 1px solid transparent;
    }
    .btn-primary {
      background: var(--cyan);
      color: #050811;
    }
    .btn-ghost {
      color: var(--text);
      border-color: rgba(148, 163, 184, 0.3);
      background: rgba(15, 23, 42, 0.7);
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
  </style>
</head>
<body>
  <main class="card">
    <div class="icons" aria-hidden="true">
      <span class="ic">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
          <path d="M9.5 9.5l5 5M14.5 9.5l-5 5"/>
        </svg>
      </span>
      <span class="ic">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <rect x="3" y="11" width="18" height="11" rx="2"/>
          <path d="M7 11V7a5 5 0 0 1 10 0v4"/>
        </svg>
      </span>
      <span class="ic">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <circle cx="12" cy="12" r="10"/>
          <path d="M4.93 4.93l14.14 14.14"/>
        </svg>
      </span>
      <span class="ic">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
          <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/>
        </svg>
      </span>
    </div>

    <div class="badge">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
        <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/>
        <line x1="12" y1="9" x2="12" y2="13"/>
        <line x1="12" y1="17" x2="12.01" y2="17"/>
      </svg>
      HTTP 403 • SUPER ADMIN ID 1 ONLY
    </div>

    <h1>AKSES DI TOLAK OLEH REN CLOUDS !</h1>
    <p>{{ $message ?? 'Akses ditolak. Hanya Super Admin (ID 1) yang boleh membuka server orang lain, mengganti password user lain, atau mengakses API Key.' }}</p>

    <div class="actions">
      <a class="btn btn-primary" href="/admin">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
          <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>
        </svg>
        Panel Admin
      </a>
      <a class="btn btn-ghost" href="/">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
          <path d="M19 12H5M12 19l-7-7 7-7"/>
        </svg>
        Beranda
      </a>
    </div>

    <div class="foot">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/>
      </svg>
      REN CLOUDS SHIELD • Admin ID 2+ Diblokir
    </div>
  </main>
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

class RenCloudsGuard
{
    public static function requireSuperAdmin(?string $message = null): void
    {
        $user = Auth::user();
        if (!$user || (int) $user->id !== 1) {
            self::deny($message ?? 'Menu ini dan akses API Key khusus Super Admin (ID 1).');
        }
    }

    public static function requireOwnerOrSuperAdmin(?int $ownerId, ?string $message = null): void
    {
        $user = Auth::user();
        if (!$user) {
            self::deny('Sesi tidak valid. Silakan login ulang.');
        }
        if ((int) $user->id === 1) {
            return;
        }
        if ($ownerId === null || (int) $ownerId !== (int) $user->id) {
            self::deny($message ?? 'Anda tidak diizinkan membuka atau mengubah server milik pengguna lain.');
        }
    }

    public static function deny(string $message): never
    {
        $response = response()->view('errors.renclouds-403', ['message' => $message], 403);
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
