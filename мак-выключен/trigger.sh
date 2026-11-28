#!/bin/bash
# Будильник запасного сторожа с Мака (28.11, ок Андрея): расписание GitHub на деле зовёт сторожа около
# 3 раз в сутки вместо раза в 10 минут, поэтому, пока Мак включён, launchd (ru.drive.site-watch-trigger)
# зовёт его сам. Расписание GitHub остаётся запасным, когда Мак выключен или спит.
LOG="$HOME/Library/Logs/site-watch-trigger.log"
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin
if out=$(gh workflow run watch.yml --repo radandres04-art/site-watch 2>&1); then
  date +%s > "$HOME/Library/Logs/site-watch-trigger.ok"
else
  printf '%s %s\n' "$(date '+%F %T')" "$out" >> "$LOG"
  tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
