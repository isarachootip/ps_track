#!/bin/sh
set -e

echo "Applying Prisma schema to PostgreSQL..."
node /prisma-cli/node_modules/prisma/build/index.js db push --skip-generate --schema=./prisma/schema.prisma

echo "Starting Put & Track server on port ${PORT:-3000}..."
exec node server.js
