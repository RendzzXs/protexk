#!/usr/bin/env bash
set -euo pipefail

PANEL_DIR="/var/www/pterodactyl"
STATE_DIR="/var/lib/renclouds-theme-all"
ORIG_DIR="$STATE_DIR/original"
BACKUP_DIR="/root/renclouds-theme-all-backup-$(date +%F-%H%M%S)"

MARK_START="# RENCLOUDS-THEME-ALL-START"
MARK_END="# RENCLOUDS-THEME-ALL-END"

find_nginx_conf() {
  local candidate
  for candidate in \
    /etc/nginx/sites-enabled/pterodactyl.conf \
    /etc/nginx/sites-available/pterodactyl.conf \
    /etc/nginx/conf.d/pterodactyl.conf
  do
    if [ -f "$candidate" ] && grep -q "$PANEL_DIR" "$candidate"; then
      echo "$candidate"
      return 0
    fi
  done

  grep -rl "$PANEL_DIR" /etc/nginx/ 2>/dev/null | head -n 1 || true
}

require_env() {
  NGINX_CONF="$(find_nginx_conf)"
  if [ -z "${NGINX_CONF:-}" ] || [ ! -f "$NGINX_CONF" ]; then
    echo "Config Nginx Pterodactyl tidak ditemukan otomatis."
    exit 1
  fi
}

backup_nginx() {
  mkdir -p "$ORIG_DIR" "$BACKUP_DIR"
  local key
  key="$(basename "$NGINX_CONF")"
  if [ ! -f "$ORIG_DIR/$key" ]; then
    cp -p "$NGINX_CONF" "$ORIG_DIR/$key"
  fi
  cp -p "$NGINX_CONF" "$BACKUP_DIR/$key"
}

write_snippet() {
  mkdir -p /etc/nginx/snippets
  cat <<'EOF' > /etc/nginx/snippets/renclouds-glass-all.html
<style id="renclouds-glass-all-css">
  :root {
    --rc-bg: #050814;
    --rc-glass: rgba(11, 18, 36, 0.56);
    --rc-glass-strong: rgba(15, 23, 42, 0.72);
    --rc-border: rgba(56, 189, 248, 0.25);
    --rc-text: #f1f5f9;
  }

  html, body, #app, #root, .wrapper, .content-wrapper {
    background:
      radial-gradient(circle at 15% 12%, rgba(56, 189, 248, 0.16), transparent 42%),
      radial-gradient(circle at 85% 88%, rgba(168, 85, 247, 0.14), transparent 45%),
      var(--rc-bg) !important;
    color: var(--rc-text) !important;
  }

  /* Admin layout + Client/Dashboard cards */
  .main-sidebar, .left-side, .main-header, .main-header .navbar, .main-header .logo,
  .box, .panel, .card, .callout, .info-box, .small-box, .modal-content,
  [class*="ServerRow"], [class*="ServerCard"], [class*="GreyRowBox"],
  [class*="TitledGreyBox"], [class*="ContentBox"], [class*="LoginFormContainer"] {
    background: var(--rc-glass) !important;
    backdrop-filter: blur(14px) saturate(140%) !important;
    -webkit-backdrop-filter: blur(14px) saturate(140%) !important;
    border-color: var(--rc-border) !important;
    box-shadow: 0 14px 36px rgba(0, 0, 0, 0.35) !important;
  }

  input, textarea, select, .form-control {
    background: var(--rc-glass-strong) !important;
    color: var(--rc-text) !important;
    border-color: rgba(148, 163, 184, 0.28) !important;
  }
</style>
EOF
}

install_all() {
  require_env
  backup_nginx
  write_snippet

  if ! grep -q "$MARK_START" "$NGINX_CONF"; then
    python3 - "$NGINX_CONF" "$MARK_START" "$MARK_END" <<'PY'
import sys, re
path, start, end = sys.argv[1:4]
src = open(path, "r", encoding="utf-8").read()
block = f"""
{start}
    sub_filter_once on;
    sub_filter_types text/html;
    sub_filter '</body>' '<!-- rc-inject --></body>';
    # Jika pakai proxy_pass ke upstream terkompresi, pastikan backend tidak kirim gzip ke sub_filter
{end}
"""
# Sisipkan sub_filter di dalam blok server { ... } sebelum penutup terakhir
idx = src.rfind("}")
if idx == -1:
    sys.exit(1)
snippet = f"""
{start}
    sub_filter_once on;
    sub_filter_types text/html;
    sub_filter '</head>' '<link rel="stylesheet" href="/renclouds-glass-all.css"></head>';
{end}
"""
# Lebih aman: map/location statis untuk CSS di /etc/nginx/snippets/
new_src = src[:idx] + snippet + src[idx:]
open(path, "w", encoding="utf-8").write(new_src)
PY
  fi

  cat <<'EOF' > /etc/nginx/snippets/renclouds-glass-all.css
:root{--rc-bg:#050814;--rc-glass:rgba(11,18,36,.56);--rc-glass-strong:rgba(15,23,42,.72);--rc-border:rgba(56,189,248,.25);--rc-text:#f1f5f9}
html,body,#app,#root,.wrapper,.content-wrapper{background:radial-gradient(circle at 15% 12%,rgba(56,189,248,.16),transparent 42%),radial-gradient(circle at 85% 88%,rgba(168,85,247,.14),transparent 45%),var(--rc-bg)!important;color:var(--rc-text)!important}
.main-sidebar,.left-side,.main-header,.main-header .navbar,.main-header .logo,.box,.panel,.card,.callout,.info-box,.small-box,.modal-content,[class*="ServerRow"],[class*="ServerCard"],[class*="GreyRowBox"],[class*="TitledGreyBox"],[class*="ContentBox"],[class*="LoginFormContainer"]{background:var(--rc-glass)!important;backdrop-filter:blur(14px) saturate(140%)!important;-webkit-backdrop-filter:blur(14px) saturate(140%)!important;border-color:var(--rc-border)!important;box-shadow:0 14px 36px rgba(0,0,0,.35)!important}
input,textarea,select,.form-control{background:var(--rc-glass-strong)!important;color:var(--rc-text)!important;border-color:rgba(148,163,184,.28)!important}
EOF

  # Tambahkan location /renclouds-glass-all.css jika belum ada
  if ! grep -q "location = /renclouds-glass-all.css" "$NGINX_CONF"; then
    python3 - "$NGINX_CONF" <<'PY'
import sys
path = sys.argv[1]
src = open(path, "r", encoding="utf-8").read()
idx = src.rfind("}")
loc = """
    location = /renclouds-glass-all.css {
        alias /etc/nginx/snippets/renclouds-glass-all.css;
        default_type text/css;
    }
"""
open(path, "w", encoding="utf-8").write(src[:idx] + loc + src[idx:])
PY
  fi

  nginx -t
  systemctl reload nginx
  echo "INSTALL ALL THEME SELESAI ($NGINX_CONF). Backup: $BACKUP_DIR"
}

uninstall_all() {
  require_env
  backup_nginx
  local key
  key="$(basename "$NGINX_CONF")"
  if [ -f "$ORIG_DIR/$key" ]; then
    cp -p "$ORIG_DIR/$key" "$NGINX_CONF"
  fi
  rm -f /etc/nginx/snippets/renclouds-glass-all.css /etc/nginx/snippets/renclouds-glass-all.html
  nginx -t
  systemctl reload nginx
  echo "UNINSTALL ALL THEME SELESAI. Backup: $BACKUP_DIR"
}

case "${1:-}" in
  install)   install_all ;;
  uninstall) uninstall_all ;;
  *)
    echo "Pakai: $0 {install|uninstall}"
    exit 1
    ;;
esac
