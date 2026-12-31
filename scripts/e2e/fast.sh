#!/bin/sh
# A scripted agent: gets the task wrong, sees the check fail, fixes it, then waits for a message.
printf '\033[1;38;5;209m✻ Fast agent\033[0m  %s\r\n\r\n' "$1"
sleep 0.3
printf '\033[2mreading\033[0m calc.js\r\n'
sleep 0.3
printf 'function add(a, b) {\n  return a - b\n}\n\nmodule.exports = { add }\n' > calc.js
printf '\033[32m+ return a - b\033[0m\r\n'
sleep 4.5
printf 'function add(a, b) {\n  return a + b\n}\n\nmodule.exports = { add }\n' > calc.js
printf '# Calc\n\nAdds numbers.\n' > README.md
printf '\033[32m+ return a + b\033[0m\r\n\r\n\033[1mDone.\033[0m\r\n> '
while IFS= read -r line; do printf 'heard: %s\r\n> ' "$line"; done
