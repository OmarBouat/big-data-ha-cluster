"""Run with mysqlsh --py --file ... <configure|recover|status> on master1.

Credentials are local, ignored by Git, and never printed. Recovery never forces
quorum and never bootstraps while any cluster member is ONLINE.
"""
import json
import sys
import time

NODES = [('master1', '192.168.56.10'), ('master2', '192.168.56.11'), ('datanode1', '192.168.56.12')]
CLUSTER = 'hiveMetadata'
with open('/vagrant/.secrets/mysql-ha.json') as secret_file:
    credentials = json.load(secret_file)

shell.options['useWizards'] = False

def connection(ip):
    return {'scheme': 'mysql', 'host': ip, 'port': 3306,
            'user': credentials['admin_user'], 'password': credentials['admin_password']}

def connect_any():
    for _, ip in NODES:
        try:
            shell.connect(connection(ip))
            return
        except Exception:
            pass
    raise RuntimeError('No MySQL member is reachable; no recovery was attempted.')

def plain(value):
    if hasattr(value, 'keys'):
        return {str(key): plain(value[key]) for key in value.keys()}
    if isinstance(value, (list, tuple)):
        return [plain(item) for item in value]
    return value

mode = sys.argv[1] if len(sys.argv) > 1 else 'status'
if mode == 'configure':
    for _, ip in NODES:
        dba.configure_instance(connection(ip), {'interactive': False, 'restart': True})
    shell.connect(connection(NODES[0][1]))
    # Refuse to overwrite any existing cluster metadata.
    metadata_count = shell.get_session().run_sql("SELECT COUNT(*) FROM information_schema.SCHEMATA WHERE SCHEMA_NAME='mysql_innodb_cluster_metadata'").fetch_one()[0]
    if metadata_count:
        raise RuntimeError('Cluster metadata already exists. Use recover or status instead.')
    cluster = dba.create_cluster(CLUSTER, {
        'communicationStack': 'MYSQL', 'autoRejoinTries': 3,
        'consistency': 'BEFORE_ON_PRIMARY_FAILOVER', 'gtidSetIsComplete': True})
    for label, ip in NODES[1:]:
        cluster.add_instance(connection(ip), {'recoveryMethod': 'clone', 'label': label})
    print(json.dumps(plain(cluster.status()), indent=2))
elif mode == 'recover':
    # Require every node reachable for complete-outage recovery. Otherwise refuse
    # to guess which unavailable node could contain newer transactions.
    online = []
    gtids = {}
    for _, ip in NODES:
        node = mysql.get_session(connection(ip))
        rows = node.run_sql("SELECT MEMBER_HOST FROM performance_schema.replication_group_members WHERE MEMBER_STATE='ONLINE'").fetch_all()
        online.extend(str(row[0]) for row in rows)
        gtids[ip] = str(node.run_sql('SELECT @@GLOBAL.gtid_executed').fetch_one()[0])
        node.close()
    if online:
        shell.connect(connection(online[0]))
        cluster = dba.get_cluster(CLUSTER)
    else:
        # Select a GTID superset using the server's own comparison function.
        # Refuse recovery if transaction histories have diverged.
        seed = None
        for _, ip in NODES:
            node = mysql.get_session(connection(ip))
            if all(node.run_sql('SELECT GTID_SUBSET(?, ?)', [other, gtids[ip]]).fetch_one()[0] == 1 for other in gtids.values()):
                seed = ip
            node.close()
            if seed:
                break
        if not seed:
            raise RuntimeError('Divergent GTID histories: manual investigation required; no forced recovery.')
        shell.connect(connection(seed))
        cluster = dba.reboot_cluster_from_complete_outage(CLUSTER)
    topology = {v['address']: v for v in plain(cluster.status())['defaultReplicaSet']['topology'].values()}
    for _, ip in NODES:
        entry = topology.get(ip + ':3306', {})
        if entry.get('status') not in ('ONLINE', 'RECOVERING'):
            cluster.rejoin_instance(connection(ip))
    for attempt in range(30):
        status = plain(cluster.status())
        if all(v.get('status') == 'ONLINE' for v in status['defaultReplicaSet']['topology'].values()) and len(status['defaultReplicaSet']['topology']) == 3:
            print(json.dumps(status, indent=2))
            break
        time.sleep(2)
    else:
        raise RuntimeError('MySQL members did not all become ONLINE.')
elif mode == 'status':
    connect_any()
    print(json.dumps(plain(dba.get_cluster(CLUSTER).status()), indent=2))
else:
    raise RuntimeError('Expected configure, recover, or status.')
