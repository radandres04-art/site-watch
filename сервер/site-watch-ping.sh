#!/bin/bash
# Будильник запасного сторожа сайта Drive (28.11). Живёт на британском сервере meta-rust:
# /usr/local/bin/site-watch-ping, cron root раз в 10 минут. Копия: ~/Projects/site-watch/сервер/ на Маке.
# Расписание GitHub зовёт сторожа около 3 раз в сутки, поэтому сервер раз в 10 минут кладёт одну новую
# запись (без истории, содержимое как в main) в ветку ping папки radandres04-art/site-watch, и GitHub запускает сторожа.
# Ключ /root/.ssh/site_watch_ping открывает только эту папку (ключ развёртывания), у серверного Claude
# (пользователь avalet) доступа к нему нет. Ошибки: /var/log/site-watch-ping.log (последние 200 строк).
D=/root/site-watch-ping
LOG=/var/log/site-watch-ping.log
exec 9>/tmp/site-watch-ping.lock; flock -n 9 || exit 0
export GIT_SSH_COMMAND="ssh -i /root/.ssh/site_watch_ping -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20"
[ -d "$D/.git" ] || git init -q "$D"
cd "$D" || exit 1
# GitHub берёт описание запуска из самой записи, поэтому в ней содержимое main (свежее, без истории)
R=git@github.com:radandres04-art/site-watch.git
if ! out=$(timeout 60 git fetch -q --depth 1 "$R" main 2>&1); then
  printf '%s %s\n' "$(date '+%F %T')" "fetch: $out" >> "$LOG"; exit 1
fi
tree=$(git rev-parse 'FETCH_HEAD^{tree}')
sha=$(GIT_AUTHOR_NAME=meta-rust GIT_AUTHOR_EMAIL=ping@meta-rust GIT_COMMITTER_NAME=meta-rust GIT_COMMITTER_EMAIL=ping@meta-rust \
      git commit-tree "$tree" -m "ping $(date -u +%FT%TZ)")
if out=$(timeout 60 git push -q -f "$R" "$sha:refs/heads/ping" 2>&1); then
  date +%s > "$D/последний-удачный"
else
  printf '%s %s\n' "$(date '+%F %T')" "$out" >> "$LOG"
  tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
git gc -q --prune=now 2>/dev/null   # старые записи не копим
