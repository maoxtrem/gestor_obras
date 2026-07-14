#!/bin/sh
set -eu

if [ ! -x /app/node_modules/.bin/next ]; then
  mkdir -p /app/node_modules
  cp -a /deps/node_modules/. /app/node_modules/
fi

cd /app

cp -a /deps/node_modules/. /app/node_modules/

npm run build
exec npm run start -- --hostname 0.0.0.0 --port 3000
