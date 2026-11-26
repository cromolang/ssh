#!/bin/sh
# A server of OpenSSH for the tests, run by the user, without root: sh testdata/server.sh [port].
# It takes the keys of testdata/authorized_keys for the user that runs it, and stops with Ctrl+C.
# The tests find it with CROMO_TEST_SSH=localhost:2222:$USER.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
port="${1:-2222}"
work="${TMPDIR:-/tmp}/cromo-ssh-test"
rm -rf "$work"
mkdir -p "$work"
cp "$here"/host_* "$here"/authorized_keys "$work"
chmod 600 "$work"/*
cat > "$work/sshd_config" <<EOF
Port $port
ListenAddress 0.0.0.0
HostKey $work/host_ed25519
HostKey $work/host_rsa
HostKey $work/host_ecdsa
AuthorizedKeysFile $work/authorized_keys
PidFile $work/sshd.pid
StrictModes no
UsePAM no
PasswordAuthentication no
Subsystem sftp internal-sftp
LogLevel VERBOSE
$CROMO_TEST_SSHD_OPTIONS
EOF
echo "sshd on port $port, for the user $(id -un)"
exec "$(command -v sshd || echo /usr/sbin/sshd)" -D -e -f "$work/sshd_config"
