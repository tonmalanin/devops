#!/bin/sh
set -eu
printf 'admin:%s\n' "${TARGET_PASSWORD:?Set TARGET_PASSWORD}" | chpasswd
ssh-keygen -A
exec /usr/sbin/sshd -D -e
