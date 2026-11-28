#!/usr/bin/env bash
# menyuyu 異地備份：把每日資料庫備份（/root/backups/pg/menyuyu_db）與本機上傳檔推到另一台機器／雲端。
# 本機每日備份由 /root/backups/pg-backup-all.sh 產生（保留 14 份），但與網站在同一顆硬碟，
# 硬碟壞了會一起遺失；這支腳本才是真正的異地備份。
#
# 設定方式（擇一，設好後自動生效，不用改程式）：
#   A. rclone（支援 Google Drive／S3／R2／B2…）：
#        rclone config                                  # 建一個 remote，例如取名 offsite
#        echo "offsite:menyuyu-backup" > /root/menyuyu/.offsite-remote
#   B. rsync over SSH（備到另一台主機，需先 ssh-copy-id）：
#        echo "rsync://backup@203.0.113.5:/backup/menyuyu" > /root/menyuyu/.offsite-remote
#
# 尚未設定目的地時安靜跳過（只寫一行 log）。
set -euo pipefail
cd "$(dirname "$0")/.."
CONF=".offsite-remote"; LOG="logs/offsite-backup.log"; DB_DIR="/root/backups/pg/menyuyu_db"
mkdir -p logs
log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }
[[ -f "$CONF" ]] || { log "尚未設定異地目的地（缺 $CONF），跳過。"; exit 0; }
DEST="$(head -1 "$CONF" | tr -d '[:space:]')"
[[ -n "$DEST" ]] || { log "$CONF 內容為空，跳過。"; exit 0; }
if [[ "$DEST" == rsync://* ]]; then
  T="${DEST#rsync://}"; H="${T%%:*}"; P="${T#*:}"
  [[ -d "$DB_DIR" ]] && rsync -az --timeout=60 "$DB_DIR/" "$H:$P/db/" >> "$LOG" 2>&1
  rsync -az --timeout=60 static/uploads/ "$H:$P/uploads/" >> "$LOG" 2>&1
else
  [[ -d "$DB_DIR" ]] && rclone sync "$DB_DIR" "$DEST/db" --timeout 120s >> "$LOG" 2>&1
  rclone sync static/uploads "$DEST/uploads" --timeout 120s >> "$LOG" 2>&1
fi
log "異地備份完成 → $DEST"
