#!/bin/sh
# Copy only the public app files into dist/ (nothing else from the repo is published)
set -e
rm -rf dist && mkdir -p dist
cp index.html app.html staff.html staff-new.html staff-old.html privacy.html terms.html refund.html delete-account.html _headers sw.js icon-192.png icon-512.png icon-maskable.png badge-96.png manifest.webmanifest staff.webmanifest staff-icon-192.png staff-icon-512.png dist/
cp -r lib dist/
cp -r icons3d dist/
cp -r banners dist/
cp -r cats dist/
# Android app (Trusted Web Activity) needs /.well-known/assetlinks.json to hide the address bar
cp -r .well-known dist/
# Flutter version of the customer app (same as the Android app) at /web/ — built by .github/workflows/native-site.yml
# into branch native-site. If it can't be fetched, the rest of the site still deploys.
( mkdir -p dist/web && curl -fsSL --retry 3 https://codeload.github.com/thirumalaiyogi-dotcom/Gold/tar.gz/refs/heads/native-site \
  | tar -xz --strip-components=1 -C dist/web && rm -f dist/web/build-web.log ) || { echo "native-site not available, skipping /web/"; rm -rf dist/web; }

# Main address opens the App: "/" → /web/ (only when the /web/ build is present). The old one-page website stays at /classic.html.
if [ -f dist/web/index.html ]; then
  mv dist/index.html dist/classic.html
  cp home.html dist/index.html
fi
