#!/bin/sh
# A scripted agent that never finishes.
printf '\033[1;36m● Slow agent\033[0m  %s\r\n\r\n' "$1"
i=0
while :; do
  i=$((i + 1))
  printf '\033[2mthinking\033[0m step %s\r\n' "$i"
  sleep 0.5
done
