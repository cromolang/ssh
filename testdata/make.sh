#!/bin/sh
# Makes the keys of the tests again, with ssh-keygen: sh testdata/make.sh, in the
# folder of the package. They are keys for the tests only, and open nothing.
set -e
cd "$(dirname "$0")"
rm -f id_* host_* known_hosts fingerprints
ssh-keygen -q -t ed25519 -N "" -C "test ed25519" -f id_ed25519
ssh-keygen -q -t ed25519 -N "secret" -C "test with a passphrase" -f id_ed25519_secret
ssh-keygen -q -t rsa -b 2048 -N "" -C "test rsa" -f id_rsa
ssh-keygen -q -t rsa -b 2048 -N "secret" -Z aes256-gcm@openssh.com -C "test rsa gcm" -f id_rsa_secret 2>/dev/null ||
    ssh-keygen -q -t rsa -b 2048 -N "secret" -C "test rsa secret" -f id_rsa_secret
ssh-keygen -q -t ecdsa -b 256 -N "" -C "test p256" -f id_ecdsa256
ssh-keygen -q -t ecdsa -b 384 -N "" -C "test p384" -f id_ecdsa384
ssh-keygen -q -t ecdsa -b 521 -N "" -C "test p521" -f id_ecdsa521
ssh-keygen -q -t rsa -b 2048 -m PEM -N "" -C "test old format" -f id_rsa_pem
ssh-keygen -q -t ed25519 -N "" -C "host" -f host_ed25519
ssh-keygen -q -t rsa -b 2048 -N "" -C "host" -f host_rsa
ssh-keygen -q -t ecdsa -b 256 -N "" -C "host" -f host_ecdsa
for key in id_ed25519 id_ed25519_secret id_rsa id_rsa_secret id_ecdsa256 id_ecdsa384 id_ecdsa521; do
    echo "$key $(ssh-keygen -l -f $key.pub | cut -d' ' -f2)" >> fingerprints
done
# The servers of the tests: a name in clear, one with a port, one hidden, one revoked.
{
    echo "example.com,*.example.org $(cut -d' ' -f1,2 host_ed25519.pub)"
    echo "[other.example.com]:2222 $(cut -d' ' -f1,2 host_rsa.pub)"
    echo "@revoked * $(cut -d' ' -f1,2 id_ecdsa256.pub)"
} > known_hosts
echo "hidden.example.com $(cut -d' ' -f1,2 host_ecdsa.pub)" > hidden
ssh-keygen -q -H -f hidden
cat hidden >> known_hosts
rm -f hidden hidden.old
cat id_ed25519.pub id_ed25519_secret.pub id_rsa.pub id_rsa_secret.pub id_ecdsa256.pub id_ecdsa384.pub id_ecdsa521.pub > authorized_keys
chmod 600 id_* host_*
