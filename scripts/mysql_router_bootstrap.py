"""Bootstrap the local Hive Router; run as root once on each master."""
import json
import pathlib
import subprocess

home = pathlib.Path('/var/lib/hive-mysqlrouter')
if (home / 'mysqlrouter.conf').exists():
    print('Router configuration already exists; leaving its keyring intact.')
else:
    with open('/vagrant/.secrets/mysql-ha.json') as secret_file:
        credentials = json.load(secret_file)
    command = ['/usr/bin/mysqlrouter', '--bootstrap', credentials['admin_user'] + '@192.168.56.10:3306',
               '--directory', str(home), '--user', 'mysqlrouter',
               '--conf-bind-address', '127.0.0.1', '--conf-base-port', '6446']
    result = subprocess.run(command, input=credentials['admin_password'] + '\n',
                            text=True, capture_output=True, timeout=90)
    print((result.stdout + result.stderr).replace(credentials['admin_password'], '[redacted]'))
    result.check_returncode()
