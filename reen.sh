#!/usr/bin/env bash
set -euo pipefail

PANEL_DIR="/var/www/pterodactyl"
STATE_DIR="/var/lib/renclouds-theme"
ORIG_DIR="$STATE_DIR/original"
BACKUP_DIR="/root/renclouds-theme-backup-$(date +%F-%H%M%S)"

MARK_START="<!-- RENCLOUDS-THEME-START -->"
MARK_END="<!-- RENCLOUDS-THEME-END -->"

ADMIN_LAYOUT="$PANEL_DIR/resources/views/layouts/admin.blade.php"
CSS_PARTIAL="$PANEL_DIR/resources/views/partials/renclouds-glass-theme.blade.php"

require_panel() {
  if [ ! -d "$PANEL_DIR" ] || [ ! -f "$ADMIN_LAYOUT" ]; then
    echo "Folder panel atau admin.blade.php tidak ditemukan."
    exit 1
  fi
}

backup_files() {
  mkdir -p "$ORIG_DIR" "$BACKUP_DIR"
  if [ ! -f "$ORIG_DIR/admin.blade.php" ]; then
    cp -p "$ADMIN_LAYOUT" "$ORIG_DIR/admin.blade.php"
  fi
  cp -p "$ADMIN_LAYOUT" "$BACKUP_DIR/admin.blade.php"
  if [ -f "$CSS_PARTIAL" ]; then
    cp -p "$CSS_PARTIAL" "$BACKUP_DIR/renclouds-glass-theme.blade.php"
  fi
}

write_theme_partial() {
  mkdir -p "$(dirname "$CSS_PARTIAL")"
  cat <<'EOF' > "$CSS_PARTIAL"
<!-- RENCLOUDS-THEME-START -->
<style id="renclouds-glass-css">
  :root {
    --rc-bg: #050814;
    --rc-glass: rgba(11, 18, 36, 0.58);
    --rc-glass-strong: rgba(15, 23, 42, 0.72);
    --rc-border: rgba(56, 189, 248, 0.24);
    --rc-accent: #38bdf8;
    --rc-text: #f1f5f9;
  }

  body,
  .wrapper,
  .content-wrapper {
    background:
      radial-gradient(circle at 12% 10%, rgba(56, 189, 248, 0.16), transparent 42%),
      radial-gradient(circle at 88% 85%, rgba(168, 85, 247, 0.14), transparent 45%),
      var(--rc-bg) !important;
    color: var(--rc-text) !important;
  }

  /* Sidebar & Header transparan */
  .main-sidebar,
  .left-side,
  .main-header,
  .main-header .navbar,
  .main-header .logo {
    background: var(--rc-glass) !important;
    backdrop-filter: blur(14px) saturate(140%) !important;
    -webkit-backdrop-filter: blur(14px) saturate(140%) !important;
    border-color: var(--rc-border) !important;
  }

  /* Box / Card / Server Card / Panel transparan */
  .box,
  .panel,
  .card,
  .callout,
  .info-box,
  .small-box,
  .modal-content,
  .dropdown-menu,
  [class*="ServerCard"],
  [class*="server-row"],
  [class*="GreyRowBox"] {
    background: var(--rc-glass) !important;
    backdrop-filter: blur(12px) saturate(135%) !important;
    -webkit-backdrop-filter: blur(12px) saturate(135%) !important;
    border: 1px solid var(--rc-border) !important;
    border-radius: 14px !important;
    box-shadow: 0 14px 36px rgba(0, 0, 0, 0.35) !important;
  }

  .box-header,
  .panel-heading,
  .card-header {
    background: transparent !important;
    border-bottom: 1px solid rgba(148, 163, 184, 0.16) !important;
  }

  /* Input & Table */
  .form-control,
  .select2-container--default .select2-selection--single {
    background: var(--rc-glass-strong) !important;
    color: var(--rc-text) !important;
    border-color: rgba(148, 163, 184, 0.25) !important;
  }

  .table > thead > tr > th,
  .table > tbody > tr > td {
    border-top-color: rgba(148, 163, 184, 0.14) !important;
  }

  /* Badge kecil pojok kanan bawah (hilang otomatis) */
  .rc-theme-toast {
    position: fixed;
    right: 18px;
    bottom: 18px;
    z-index: 9999;
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 10px 14px;
    border-radius: 12px;
    background: rgba(11, 18, 36, 0.88);
    border: 1px solid rgba(56, 189, 248, 0.45);
    color: #e2e8f0;
    font-size: 12px;
    font-weight: 600;
    backdrop-filter: blur(10px);
    pointer-events: none;
    animation: rcToastOut 4.2s ease forwards;
  }

  @keyframes rcToastOut {
    0%   { opacity: 0; transform: translateY(10px); }
    15%  { opacity: 1; transform: translateY(0); }
    80%  { opacity: 1; transform: translateY(0); }
    100% { opacity: 0; transform: translateY(8px); visibility: hidden; }
  }
</style>
<div class="rc-theme-toast" aria-hidden="true">
  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2.2">
    <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/>
  </svg>
  Ren Clouds Glass Theme Active
</div>
<!-- RENCLOUDS-THEME-END -->
EOF
}

install_theme() {
  require_panel
  backup_files
  write_theme_partial

  if ! grep -q "partials.renclouds-glass-theme" "$ADMIN_LAYOUT"; then
    php -r '
      $file = "/var/www/pterodactyl/resources/views/layouts/admin.blade.php";
      $src = file_get_contents($file);
      $inc = "\n@includeIf(\"partials.renclouds-glass-theme\")\n";
      if (stripos($src, "</body>") !== false) {
        $src = preg_replace("/<\/body>/i", $inc . "</body>", $src, 1);
      } else {
        $src .= $inc;
      }
      file_put_contents($file, $src);
    '
  fi

  (cd "$PANEL_DIR" && php artisan view:clear && php artisan cache:clear)
  echo "INSTALL THEME SELESAI. Backup: $BACKUP_DIR"
}

uninstall_theme() {
  require_panel
  backup_files

  if [ -f "$ORIG_DIR/admin.blade.php" ]; then
    cp -p "$ORIG_DIR/admin.blade.php" "$ADMIN_LAYOUT"
  else
    sed -i '/partials\.renclouds-glass-theme/d' "$ADMIN_LAYOUT"
  fi

  rm -f "$CSS_PARTIAL"
  (cd "$PANEL_DIR" && php artisan view:clear && php artisan cache:clear)
  echo "UNINSTALL THEME SELESAI. Kembali ke layout awal. Backup: $BACKUP_DIR"
}

case "${1:-}" in
  install)   install_theme ;;
  uninstall) uninstall_theme ;;
  *)
    echo "Pakai: $0 {install|uninstall}"
    exit 1
    ;;
esac
