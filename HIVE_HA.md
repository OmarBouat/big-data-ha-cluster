# Hive and MySQL high availability

## Layout

| Node | Services |
| --- | --- |
| master1 | HiveServer2, Hive Metastore, local MySQL Router, MySQL member |
| master2 | HiveServer2, Hive Metastore, local MySQL Router, MySQL member |
| datanode1 | MySQL member, alongside its existing Hadoop/ZooKeeper services |

The MySQL cluster is named `hiveMetadata`. It uses single-primary Group
Replication with TLS and automatically elects a replacement primary when one
member fails. The primary can change; use `make mysql-status` to find it.

Each Hive Metastore connects to `127.0.0.1:6446/hive_metastore` through its local
Router. A Router follows the elected primary. Hive clients discover HiveServer2
through the existing three-node ZooKeeper quorum.

HiveServer2, Metastore, and Router run under systemd and restart on failure.
Existing client sessions can fail during a server outage: reconnect and retry.
This deployment distributes services across VMs on one physical PC.

## Commands

```bash
vagrant up --no-provision
make start           # Hadoop, then MySQL recovery, Routers, and Hive
make status          # Includes MySQL membership and both Router endpoints
make mysql-status    # Database primary, replicas, and replication state
make mysql-recover   # Starts members and safely recovers/rejoins the cluster
make health          # Full cluster checks, including HDFS block replication
make stop            # Hive, Routers, database members, then Hadoop
```

`make start-hive` also starts and checks the database cluster and local Routers.
`make stop-hive` stops Hive, both Routers, and all three MySQL members.

After a complete database shutdown, the recovery script requires all three
members reachable, compares GTID transaction histories, and chooses a member
containing every committed transaction available in the cluster. It refuses
forced quorum recovery, unreachable members, or divergent histories. Do not
use forced bootstrap or recreate cluster metadata as a routine recovery step.

## Configuration and credentials

- Inventory group: `mysql_nodes`.
- Hive endpoint and cluster settings: `ansible/group_vars/all.yml`.
- MySQL settings: the managed `HIVE MYSQL HA` block in each VM's
  `/etc/mysql/mysql.conf.d/mysqld.cnf` and MySQL's persisted AdminAPI settings.
- Router configuration and keyring: `/var/lib/hive-mysqlrouter/` on each master.
- Administrative credentials: `.secrets/mysql-ha.json`, mode 0600, excluded
  from Git. Preserve this file with the deployment; recovery uses it.
- Pre-migration database dumps and Hive/MySQL configuration copies: `.backups/`,
  excluded from Git. The quiesced dump was taken after Hive stopped.

Nine original Hive metadata tables lacked primary keys. Invisible `my_row_id`
keys were added for Group Replication. Invisible columns are omitted from normal
SELECT * and implicit INSERT column lists. Newly created InnoDB tables without
an explicit primary key receive an invisible key automatically.

The existing MySQL metadata schema was preserved; it was not reinitialized.

## Health interpretation

MySQL health requires three ONLINE members, one primary, and both Routers able
to authenticate as Hive and reach a writable primary. Hive SQL is checked on
both masters and through ZooKeeper discovery.

HDFS under-replicated blocks are checked separately. They can make `make health`
fail even when the MySQL/Hive HA services are healthy. Inspect `make status` for
the block report instead of treating a database restart as a repair for HDFS.

## Validation performed

- Hive `schematool -validate` passed after adding the replication keys.
- Stopped the primary MySQL service on master1. Master2 was elected automatically.
- Both local Routers switched to the new writable primary.
- Through ZooKeeper-discovered HiveServer2, read a database created before the
  failure and created/dropped another database while the original primary was down.
- Restored the failed member and verified all three database members ONLINE.
- Stopped every Hive/Router/MySQL service using `make stop-hive`, then recovered
  the complete database outage and restarted Hive using `make start-hive`.

Temporary test databases were removed. No existing Hive database was deleted.
