#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $# -ne 1 || "$1" != */*:* || "$1" == *:latest ]]; then
    echo "Usage: $0 <registry/namespace/image:tag or dockerhub-user/image:tag>" >&2
    exit 1
fi
docker build --pull -t "$1" .
docker push "$1"
