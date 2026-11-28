#!/bin/bash
# Будильник запасного сторожа (28.11): /usr/local/bin/site-watch-ping, cron root раз в 10 минут.
# Расписание GitHub зовёт сторожа около 3 раз в сутки, поэтому сервер раз в 10 минут кладёт одну
# запись (без истории, содержимое как в main) в ветку ping, и GitHub запускает сторожа.
# Ключ развёртывания /root/.ssh/site_watch_ping, только у root. Ошибки: /var/log/site-watch-ping.log.
D=/root/site-watch-ping
LOG=/var/log/site-watch-ping.log
R=git@github.com:radandres04-art/site-watch.git
mkdir -p "$D" && chmod 700 "$D"
exec 9>"$D/.lock"; flock -n 9 || exit 0   # не в /tmp: туда может писать любой пользователь
ошибка() {
  printf '%s %s\n' "$(date '+%F %T')" "$1" >> "$LOG"
  tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  exit 1
}
export GIT_SSH_COMMAND="ssh -i /root/.ssh/site_watch_ping -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20"
[ -d "$D/.git" ] || git init -q "$D"
cd "$D" || exit 1
# GitHub берёт описание запуска из самой записи, поэтому в ней содержимое main
out=$(timeout 60 git fetch -q --depth 1 "$R" main 2>&1) || ошибка "fetch: $out"
tree=$(git rev-parse 'FETCH_HEAD^{tree}')
sha=$(GIT_AUTHOR_NAME=ping GIT_AUTHOR_EMAIL=ping@localhost GIT_COMMITTER_NAME=ping GIT_COMMITTER_EMAIL=ping@localhost \
      git commit-tree "$tree" -m "ping $(date -u +%FT%TZ)")
out=$(timeout 60 git push -q -f "$R" "$sha:refs/heads/ping" 2>&1) || ошибка "push: $out"
date +%s > "$D/последний-удачный"
git gc -q --prune=now 2>/dev/null   # старые записи не копим
