# SSH and SFTP for Cromo

A client of SSH and of SFTP for a [Cromo](https://cromolang.org) program: it runs commands on a server, opens a shell, and reads and writes the files of the server. Written in Cromo, on `std.net` and `std.crypto`: it brings no library with it, and does not need the program `ssh`.

```sh
cromo get github.com/cromolang/ssh
```

```cromo
import ssh

i32 main() {
    ssh.Client server = ssh.connect("example.com", 22)
    server.loginKey("anna", ssh.readKey("C:/Users/anna/.ssh/id_ed25519", ""))

    ssh.Result r = server.run("uname -a")
    println("{}", r)                          // what the command wrote
    println("exit status {}", r.status)

    server.upload("report.pdf", "/home/anna/report.pdf")
    for (ssh.Entry e in server.listFolder("/var/log")) {
        println("{:>10} {}", e.size, e.name)
    }
    ret 0
}
```

## Connecting

- `ssh.connect(host, port)` gives a `Client`, a connection to the server. It checks the key of the server against the file `.ssh/known_hosts` of the user, as the program `ssh` does: a server that is not in the file, or whose key is not the one written there, is an `Error` that says the fingerprint of the key.
- `ssh.connectWith(host, port, options)` takes an `ssh.Options`:
  - `hosts`: `ssh.Hosts.Known`, the default; `ssh.Hosts.AddNew`, which also takes a server that is not in the file and adds its key to it; `ssh.Hosts.Any`, which trusts every server without looking at its key, as `ssh -o StrictHostKeyChecking=no`: for the devices of a network of one's own, where who is in the middle could pass for the server.
  - `knownHosts`: another file of known servers.
  - `fingerprint`: the key that the server must have, as `"SHA256:..."`; no file is read.
  - `timeout`: how long to wait for the server, in milliseconds, to take the connection and then for each of its answers; without it, as long as it takes.
- `client.hostKey()` is the key of the server, with its `kind` and its `fingerprint()`; `client.banner()` what the server showed before the login.
- `client.close()` closes the connection; the end of the client does it too.

## Logging in

- `client.loginKey(user, key)` with a private key: `ssh.readKey(path, passphrase)` reads one from a file in the format of OpenSSH, `ssh.parseKey(text, passphrase)` from its text. The passphrase is `""` for a key without one. Ed25519, RSA and ECDSA.
- `client.loginPassword(user, password)`, also for the servers that ask the password with a question.

A login that the server refuses is an `Error` that says the ways of login that the server takes; the same client can then try another one.

## Commands

- `client.run(command)` runs a command, read by the shell of the user as with `ssh host command`, and waits for its end. It gives an `ssh.Result`: `status`, the exit status; `output` and `errors`, the bytes that the command wrote; `text()` and `errorText()`, the same as text; `signal`, the signal that ended it, if one did. Printed with `{}` a result is its output.
- `client.runWith(command, input)` gives the command its standard input.
- `client.start(command)` starts a command and gives its `ssh.Session`, without waiting: `client.send(session, bytes)` and `client.sendText(session, text)` write to its input, `client.closeInput(session)` ends it, `client.receive(session)` waits for its next output, empty when there will be no more, `client.receiveErrors(session)` takes what it wrote on its standard error, and `client.finish(session)` waits for its end and gives its exit status. Several sessions can run at once.
- `client.shell(terminal, columns, rows)` opens a shell in a terminal, as `client.shell("xterm", 80, 24)`, and gives its session.

## Files

The names are those of `std.fs`, as methods of the client. The paths are those of the server, with `/`.

- `listFolder(path)` gives the `ssh.Entry` of each file and folder, sorted by name: `name`, `size`, `isFolder`, `isLink`, `permissions`, `modified`, `user` and `group`. `info(path)` gives the one of a path, `linkInfo(path)` the one of a symbolic link itself.
- `exists(path)`, `isFolder(path)`.
- `readBytes(path)`, `readText(path)`, `writeBytes(path, bytes)`, `writeText(path, text)`.
- `download(remote, local)` and `upload(local, remote)` copy a file a piece at a time: a file larger than the memory is fine.
- `createFolder(path)`, `remove(path)` for a file, a link or an empty folder, `rename(from, to)`.
- `realPath(path)`, `readLink(path)`, `createLink(target, path)`, `setPermissions(path, bits)`.
- `openFile(path, mode)`, with the cases of `fs.Mode`, gives an `ssh.RemoteFile` for `readAt(file, position, count)` and `writeAt(file, position, bytes)`; `closeFile(file)` closes it.

## What it speaks

| | |
|---|---|
| Exchange of keys | `curve25519-sha256`, with the strict exchange of OpenSSH 9.6 against the Terrapin attack |
| Keys of the server | Ed25519, ECDSA on P-256, P-384 and P-521, RSA with SHA-256 and SHA-512 |
| Ciphers | `chacha20-poly1305@openssh.com`, AES-GCM with 128 and 256 bits, AES in CTR mode with HMAC-SHA-256 or HMAC-SHA-512 |
| Login | a key of Ed25519, RSA or ECDSA; a password; questions answered with the password |
| Files | SFTP version 3, the one of OpenSSH |

Only the algorithms of today: no RSA with SHA-1, no CBC, no Diffie-Hellman on small groups. A server from before 2014 may have none of them, and then the connection says so.

## Limits of this version

- A client is for one thread at a time: each thread that talks to the server has its own connection.
- No agent of SSH, no certificates, no forwarding of ports, no compression, and no server: this package is a client.
- A private key in the old format of PEM, the one that starts with `-----BEGIN RSA PRIVATE KEY-----`, is not read: `ssh-keygen -p -f file` writes it in the format of OpenSSH.
- A server is known by the name given to `connect`; the lines of `known_hosts` for its address alone are not looked at, nor those of an authority of certificates.
- `runWith` sends all the input and then reads the output: a command that writes a lot before it has read its input can stop both sides. `start`, `send` and `receive` let the program take turns.
- The private keys are kept in memory in clear while the program has them.
- The package was tried against OpenSSH 8.2 and Paramiko 3.5, on Windows and on Linux, and its first exchange of keys against the server of GitHub. It is new: it was not reviewed by others yet.

## The versions

| This package | Cromo |
|---|---|
| v0.2.0 | 0.99.0 or later |
| v0.1.0 | 0.98.2 or later |

## Developing it

```sh
sh testdata/make.sh     # once: the keys of the tests, made by ssh-keygen
cromo test ssh.cro
```

The keys of the tests are not in the repository: `testdata/make.sh` makes them in `testdata`, with the `ssh-keygen` of OpenSSH, which Windows, Linux and macOS have; on Windows `sh` is the one of Git. They are keys for the tests only, and open nothing. The tests whose name starts with `server` talk to a server, and do nothing when there is none:

```sh
sh testdata/server.sh 2222        # a server of OpenSSH run by the user, without root
CROMO_TEST_SSH=localhost:2222:$USER cromo test ssh.cro
```

`CROMO_TEST_SSH_REKEYS=1` goes with a server started with `CROMO_TEST_SSHD_OPTIONS="RekeyLimit 256K"`, to check that the keys are made again during a transfer, and `CROMO_TEST_SSH_PASSWORD=localhost:2224` with the server of `testdata/password_server.py`, for the login with a password.

## License

MIT: see `LICENSE`.
