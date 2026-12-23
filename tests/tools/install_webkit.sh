#!/usr/bin/env bash
# Install WebKit (or the browsers named as arguments) and the system packages on a CI runner.
# The package download sometimes hangs without an error, so each attempt has a time limit and is repeated.
# Only this setup step repeats. The browser tests themselves never do.
set -u
echo 'Acquire::http::Timeout "30"; Acquire::https::Timeout "30"; Acquire::Retries "3";' \
  | sudo tee /etc/apt/apt.conf.d/99-ci-timeouts > /dev/null
for attempt in 1 2 3; do
  if timeout --kill-after=10 180 npx playwright install --with-deps "${@:-webkit}"; then
    exit 0
  fi
  echo "::warning::WebKit install attempt $attempt failed or reached the 180 s limit"
  sudo pkill -9 apt-get || true
  # A package that is already being set up keeps the lock until it finishes, so let it.
  for _ in $(seq 60); do pgrep -x dpkg > /dev/null || break; sleep 1; done
  sudo dpkg --configure -a || true
done
exit 1
