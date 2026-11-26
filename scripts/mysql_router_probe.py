"""Read-only check that Hive's configured MySQL endpoint reaches a writable primary."""
import json
import os
import subprocess
import tempfile
import urllib.parse
import xml.etree.ElementTree as ET

props = {p.findtext('name'): p.findtext('value') for p in ET.parse('/opt/hive/conf/hive-site.xml').getroot().findall('property')}
url = urllib.parse.urlparse(props['javax.jdo.option.ConnectionURL'].removeprefix('jdbc:'))
database = url.path.lstrip('/').replace('`', '``')
fd, path = tempfile.mkstemp(prefix='hive-mysql-probe-', suffix='.cnf')
try:
    with os.fdopen(fd, 'w') as config:
        config.write('[client]\n')
        for key, value in {'host': url.hostname, 'port': str(url.port or 3306),
                           'user': props['javax.jdo.option.ConnectionUserName'],
                           'password': props['javax.jdo.option.ConnectionPassword']}.items():
            config.write(key + '=' + json.dumps(value) + '\n')
    query = ("SELECT JSON_OBJECT('server',@@report_host,'read_only',@@read_only,"
             f"'schema_version',(SELECT SCHEMA_VERSION FROM `{database}`.VERSION LIMIT 1));")
    result = subprocess.run(['mysql', '--defaults-extra-file=' + path, '--batch', '--raw', '--skip-column-names',
                             '--connect-timeout=5', '-e', query], text=True, capture_output=True, timeout=15)
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    data = json.loads(result.stdout.strip())
    if data['read_only'] != 0 or not data['schema_version']:
        raise RuntimeError('Router did not reach a writable Hive metastore primary: ' + str(data))
    print(json.dumps(data))
finally:
    os.unlink(path)
