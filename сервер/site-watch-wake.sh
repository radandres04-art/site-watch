#!/bin/bash
# Будильник запасного сторожа (28.11): /usr/local/bin/site-watch-wake, cron root раз в 10 минут.
# Расписание GitHub зовёт сторожа около 3 раз в сутки, поэтому сервер раз в 10 минут запускает его сам
# (workflow_dispatch на main). Токен /root/.site-watch-token, только у root, права только Actions: запускать,
# останавливать, выключать сторожа и стирать историю запусков; кода и секретов не даёт (выключение ловит
# пункт .state в check.sh на Маке). Ошибки: /var/log/site-watch-wake.log (200 строк).
# Токен кончился или отозван: строка в журнале, а запуск по расписанию GitHub сам напишет, что будильник молчит.
D=/root/site-watch-wake
LOG=/var/log/site-watch-wake.log
TOKEN_FILE=/root/.site-watch-token
mkdir -p "$D" && chmod 700 "$D"
exec 9>"$D/.lock"; flock -n 9 || exit 0
ошибка() {
  printf '%s %s\n' "$(date '+%F %T')" "$1" >> "$LOG"
  tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  exit 1
}
[ -s "$TOKEN_FILE" ] || ошибка "нет токена $TOKEN_FILE"
# токен идёт curl через stdin (printf встроен в bash), а не в командной строке: её видят все пользователи сервера
code=$(printf 'Authorization: Bearer %s\n' "$(tr -d '[:space:]' < "$TOKEN_FILE")" | \
  curl -sS -o "$D/ответ" -w '%{http_code}' --max-time 30 -X POST -H @- \
  -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" \
  https://api.github.com/repos/radandres04-art/site-watch/actions/workflows/watch.yml/dispatches \
  -d '{"ref":"main"}' 2>&1) || ошибка "сеть: $code"
case "$code" in 2??) ;; *) false ;; esac || ошибка "GitHub ответил $code: $(head -c 300 "$D/ответ")"
date +%s > "$D/последний-удачный"
