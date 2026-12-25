#!/bin/bash
# Runs inside the image: checks the tools, creates webOS TV sample apps with ares-generate,
# a build script and Enact, and packages them with webos-build.
set -euo pipefail

uname -m
node --version
npm --version
yarn --version
pnpm --version
ares --version | grep -x "Version: $WEBOS_CLI_VERSION"
enact --version | grep "Version $ENACT_CLI_VERSION"
# The install script of the webOS CLI ran
test "$(stat -c %a /usr/local/lib/node_modules/@webos-tools/cli/files/conf/ares.json)" = "666"

# Only the native TypeScript compiler of this platform is left, and it works
typescript="/usr/local/lib/node_modules/@enact/cli/node_modules/@typescript"
ls "$typescript"
test "$(ls "$typescript")" = "typescript-linux-$(node -p process.arch)"
/usr/local/lib/node_modules/@enact/cli/node_modules/.bin/tsc --version

# Extracts an .ipk file, an ar archive, and its control and data archives into a folder
unpack() {
  rm -rf "$2"
  node -e 'const fs = require("fs"); const [file, out] = process.argv.slice(1); const buf = fs.readFileSync(file);
    if (buf.toString("latin1", 0, 8) !== "!<arch>\n") throw new Error(file + " is not an ar archive");
    fs.mkdirSync(out, { recursive: true });
    for (let pos = 8; pos + 60 <= buf.length;) {
      const name = buf.toString("latin1", pos, pos + 16).trim().replace(/\/$/, "");
      const size = parseInt(buf.toString("latin1", pos + 48, pos + 58), 10);
      fs.writeFileSync(out + "/" + name, buf.subarray(pos + 60, pos + 60 + size));
      pos += 60 + size + (size % 2);
    }' "$1" "$2"
  test "$(cat "$2/debian-binary")" = "2.0"
  mkdir "$2/control" "$2/data"
  tar -xzf "$2/control.tar.gz" -C "$2/control"
  tar -xzf "$2/data.tar.gz" -C "$2/data"
}

# --- A web app with a JS service, the same way as in the README -------------------------

cd "$HOME/app"
ares-generate -t basic -p "id=net.mobiledevops.sample" -p "version=1.0.0" -p "title=Sample" sample
cd sample
ares-generate -t js_service -s net.mobiledevops.sample.service service
# Files of the project that don't belong into the package
echo '{ "name": "sample", "private": true }' > package.json
mkdir -p .git node_modules/dependency
touch .git/HEAD node_modules/dependency/index.js
# The created files have to belong to the owner of the project folder
chown -R 1234:1234 .

webos-build 2>&1 | tee /tmp/build.log
ipk="net.mobiledevops.sample_1.0.0_all.ipk"
test -s "$ipk"
test "$(stat -c %u:%g "$ipk")" = "1234:1234"
if find . -user 0 | grep -q .; then
  echo "webos-build left files of root in the project" >&2
  exit 1
fi

unpack "$ipk" /tmp/sample
grep -x "Package: net.mobiledevops.sample" /tmp/sample/control/control
grep -x "Version: 1.0.0" /tmp/sample/control/control
grep -x "Architecture: all" /tmp/sample/control/control
app="/tmp/sample/data/usr/palm/applications/net.mobiledevops.sample"
test -s "$app/index.html"
test -s "$app/icon.png"
grep '"id": "net.mobiledevops.sample"' "$app/appinfo.json"
for path in .git node_modules service "$ipk"; do
  if [ -e "$app/$path" ]; then
    echo "The package contains $path" >&2
    exit 1
  fi
done
test -s /tmp/sample/data/usr/palm/services/net.mobiledevops.sample.service/services.json
test -s /tmp/sample/data/usr/palm/services/net.mobiledevops.sample.service/helloworld_service.js
grep -q '"net.mobiledevops.sample.service"' /tmp/sample/data/usr/palm/packages/net.mobiledevops.sample/packageinfo.json
ares-package --info "$ipk"

# Another version, output folder and excluded files, without the service
touch debug.map
webos-build --app-version 1.2.34 --output out --no-services --exclude "*.map"
ipk="out/net.mobiledevops.sample_1.2.34_all.ipk"
test -s "$ipk"
grep '"version": "1.0.0"' appinfo.json
unpack "$ipk" /tmp/version
grep -x "Version: 1.2.34" /tmp/version/control/control
app="/tmp/version/data/usr/palm/applications/net.mobiledevops.sample"
grep '"version": "1.2.34"' "$app/appinfo.json"
for path in debug.map out; do
  if [ -e "$app/$path" ]; then
    echo "The package contains $path" >&2
    exit 1
  fi
done
if [ -e /tmp/version/data/usr/palm/services ]; then
  echo "webos-build --no-services added the service" >&2
  exit 1
fi

# --- An app with a build script, which creates the app in dist --------------------------

cd "$HOME/app"
mkdir -p bundled/public bundled/src
cd bundled
cp ../sample/appinfo.json ../sample/icon.png ../sample/largeIcon.png public/
echo 'document.body.textContent = "Bundled";' > src/main.js
cat > build.js <<'BUILD'
const fs = require("fs");
fs.rmSync("dist", { recursive: true, force: true });
fs.cpSync("public", "dist", { recursive: true });
fs.copyFileSync("src/main.js", "dist/main.js");
fs.writeFileSync("dist/index.html", '<!doctype html><script src="main.js"></script>');
BUILD
echo '{ "name": "bundled", "private": true, "scripts": { "build": "node build.js" } }' > package.json
npm install --package-lock-only
webos-build 2>&1 | tee /tmp/bundled.log
grep 'Installing dependencies with npm' /tmp/bundled.log
grep 'Building the app with the script "build"' /tmp/bundled.log
grep -x 'App: dist' /tmp/bundled.log
unpack net.mobiledevops.sample_1.0.0_all.ipk /tmp/bundled
test -s /tmp/bundled/data/usr/palm/applications/net.mobiledevops.sample/main.js
test ! -e /tmp/bundled/data/usr/palm/applications/net.mobiledevops.sample/build.js

# --- A new Enact app --------------------------------------------------------------------

cd "$HOME/app"
enact create enact-sample
cd enact-sample
# Enact's templates have no appinfo.json
if webos-build > /tmp/wrong.log 2>&1; then
  echo "webos-build accepted an Enact app without appinfo.json" >&2
  exit 1
fi
grep "No appinfo.json in .*webos-meta" /tmp/wrong.log

# The same way as in the README
ares-generate -t webappinfo -p "id=net.mobiledevops.enact" -p "title=Enact Sample" webos-meta
cp ../sample/icon.png ../sample/largeIcon.png webos-meta/
webos-build 2>&1 | tee /tmp/enact.log
grep 'Building the app with the script "pack-p"' /tmp/enact.log
unpack net.mobiledevops.enact_0.0.1_all.ipk /tmp/enact
app="/tmp/enact/data/usr/palm/applications/net.mobiledevops.enact"
test -s "$app/main.js"
test -s "$app/index.html"
test -s "$app/icon.png"
grep '"title": "Enact Sample"' "$app/appinfo.json"

# --- Wrong input has to fail with a clear message ---------------------------------------

mkdir /tmp/empty
cd /tmp/empty
if webos-build > /tmp/wrong.log 2>&1; then
  echo "webos-build accepted a folder without appinfo.json" >&2
  exit 1
fi
grep "No appinfo.json in" /tmp/wrong.log

cd "$HOME/app/sample"
if webos-build --app-version 1.0 > /tmp/wrong.log 2>&1; then
  echo "webos-build accepted an invalid version" >&2
  exit 1
fi
grep "Invalid version: 1.0" /tmp/wrong.log

# An icon that appinfo.json names but doesn't exist
rm largeIcon.png
if webos-build --no-services > /tmp/wrong.log 2>&1; then
  echo "webos-build accepted an app without its icon" >&2
  exit 1
fi
cat /tmp/wrong.log
echo "Sample apps packaged successfully"
