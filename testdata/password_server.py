"""A small server of SSH for the tests of the login with a password, written on Paramiko,
since a server of OpenSSH checks the passwords only when root runs it.

    pip3 install --target /tmp/cromo-ssh-py paramiko
    PYTHONPATH=/tmp/cromo-ssh-py python3 testdata/password_server.py [port]

It takes the user anna with the password secret, and the user ask with the same password
given as the answer to a question. A command gives back its own text. The tests find it
with CROMO_TEST_SSH_PASSWORD=localhost:2224.
"""
import os
import socket
import sys
import threading

import paramiko

here = os.path.dirname(os.path.abspath(__file__))
host_key = paramiko.RSAKey.from_private_key_file(os.path.join(here, 'id_rsa_pem'))


class Server(paramiko.ServerInterface):
    def get_allowed_auths(self, username):
        return 'keyboard-interactive' if username == 'ask' else 'password,keyboard-interactive'

    def check_auth_password(self, username, password):
        if username == 'anna' and password == 'secret':
            return paramiko.AUTH_SUCCESSFUL
        return paramiko.AUTH_FAILED

    def check_auth_interactive(self, username, submethods):
        if username != 'ask':
            return paramiko.AUTH_FAILED
        query = paramiko.InteractiveQuery('Login', 'Answer the question')
        query.add_prompt('Password: ', False)
        return query

    def check_auth_interactive_response(self, responses):
        if len(responses) == 1 and responses[0] == 'secret':
            return paramiko.AUTH_SUCCESSFUL
        return paramiko.AUTH_FAILED

    def check_channel_request(self, kind, chanid):
        return paramiko.OPEN_SUCCEEDED if kind == 'session' else paramiko.OPEN_FAILED_ADMINISTRATIVELY_PROHIBITED

    def check_channel_exec_request(self, channel, command):
        def answer():
            channel.sendall(b'you said: ' + command + b'\n')
            channel.send_exit_status(0)
            channel.close()
        threading.Thread(target=answer, daemon=True).start()
        return True


def serve(client):
    transport = paramiko.Transport(client)
    transport.add_server_key(host_key)
    try:
        transport.start_server(server=Server())
        while transport.is_active():
            channel = transport.accept(1)
    except Exception as error:
        print('error:', error, flush=True)
    finally:
        transport.close()


port = int(sys.argv[1]) if len(sys.argv) > 1 else 2224
listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
listener.bind(('0.0.0.0', port))
listener.listen(16)
print(f'paramiko {paramiko.__version__} on port {port}', flush=True)
while True:
    client, _ = listener.accept()
    threading.Thread(target=serve, args=(client,), daemon=True).start()
