#!/bin/sh
# A scripted agent that gets the task wrong and only fixes it when it is told what the check printed.
printf 'Coached agent\r\n'
printf 'function add(a, b) {\n  return a - b\n}\n\nmodule.exports = { add }\n' > calc.js
printf '+ return a - b\r\n> '
while IFS= read -r line; do
  case $line in
    *'failed with exit code 1'*'wanted 5, got'*)
      printf 'Right, that should be a plus.\r\n'
      printf 'function add(a, b) {\n  return a + b\n}\n\nmodule.exports = { add }\n' > calc.js ;;
    *) printf 'heard: %s\r\n' "$line" ;;
  esac
  printf '> '
done
