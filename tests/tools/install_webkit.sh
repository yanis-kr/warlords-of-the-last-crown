#!/usr/bin/env bash
# Install WebKit (or the browsers named as arguments) and the system packages on a CI runner.
# The package download sometimes hangs without an error, so each attempt has a time limit and is repeated.
# The downloaded packages stay in a folder that the workflow caches, so later runs do not depend on a slow package server.
# Only this setup step repeats. The browser tests themselves never do.
set -u
echo 'Acquire::http::Timeout "30"; Acquire::https::Timeout "30"; Acquire::Retries "3";' \
  | sudo tee /etc/apt/apt.conf.d/99-ci-timeouts > /dev/null
packages="$HOME/.cache/wotlc-apt"
mkdir -p "$packages/partial"
printf 'Dir::Cache::archives "%s";
APT::Keep-Downloaded-Packages "true";
' "$packages"   | sudo tee /etc/apt/apt.conf.d/99-ci-packages > /dev/null
echo "Packages from the cache: $(find "$packages" -name '*.deb' | wc -l)"
for attempt in 1 2 3; do
  if timeout --kill-after=10 180 npx playwright install --with-deps "${@:-webkit}"; then
    sudo rm -rf "$packages/partial" "$packages/lock"
    sudo chown -R "$(id -u)" "$packages"  # so that the workflow can save them
    exit 0
  fi
  echo "::warning::WebKit install attempt $attempt failed or reached the 180 s limit"
  sudo pkill -9 apt-get || true
  # A package that is already being set up keeps the lock until it finishes, so let it.
  for _ in $(seq 60); do pgrep -x dpkg > /dev/null || break; sleep 1; done
  sudo dpkg --configure -a || true
done
exit 1
