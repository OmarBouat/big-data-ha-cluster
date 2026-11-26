# Hadoop HA Cluster Lab

Infrastructure as code for a four-VM Hadoop cluster, managed with Vagrant and Ansible. The lab includes HDFS and YARN HA, ZooKeeper, Hive with a MySQL-backed metastore, HBase on HDFS, and Spark on YARN.

## Cluster layout

| VM | Address | Main roles |
| --- | --- | --- |
| master1 | 192.168.56.10 | NameNode, ResourceManager, Hive, MySQL/InnoDB Cluster, HBase Master |
| master2 | 192.168.56.11 | NameNode, ResourceManager, Hive, MySQL/InnoDB Cluster, HBase Master |
| datanode1 | 192.168.56.12 | DataNode, NodeManager, ZooKeeper, HBase RegionServer |
| datanode2 | 192.168.56.13 | DataNode, NodeManager, HBase RegionServer |

## Requirements

Install VirtualBox, Vagrant, Ansible, and GNU Make on the host. The Vagrant box and software archives are downloaded locally as needed; the VM state, downloads, credentials, and crime dataset are excluded from Git.

## Configure credentials

Make a private local environment file and set the lab passwords:

```sh
cp .env.example .env
nano .env
```

Set `HADOOP_USER_PASSWORD` and `HIVE_MYSQL_PASSWORD`. Makefile targets load these values for Ansible. Keep `.env` and `.secrets/` private; the MySQL HA helper scripts expect their local credentials under `.secrets/`.

## Start the cluster

For a fresh cluster, create and provision the VMs:

```sh
make setup
```

For VMs that already exist, start services:

```sh
make start
```

Check the cluster:

```sh
make health
make status
```

The health playbook checks service reachability and HA status. Optional playbooks install/configure Hive and HBase:

```sh
make hive-setup
make hbase-setup
make start-hbase
```

Hive schema initialization and MySQL InnoDB Cluster bootstrap have prerequisites; follow [HIVE_HA.md](HIVE_HA.md) and the HBase guide in `outputs/` before running those first-time steps. To stop HBase before stopping the shared Hadoop services, run `make stop-hbase`, then `make stop`.

## Project contents

- `Vagrantfile`: four-VM VirtualBox topology and networking.
- `ansible/`: inventory, shared variables, roles, and service playbooks.
- `scripts/`: MySQL HA helper scripts.
- `hive_crime_load.hql`, `log_analysis.py`, `matrix_multiply.py`: Hive and processing exercises.
- `outputs/`: project reports, screenshots, and generated documentation.
- `*_REPORT.md`, `HIVE_HA.md`: setup notes and analysis reports.

The Los Angeles crime CSV is intentionally not committed because it is large. Download it from [LA Open Data](https://data.lacity.org/api/views/2nrs-mtv8/rows.csv) and place it in the repository root when running the Hive exercise.

## Useful commands

```sh
make help
make spark-setup
make spark-pi
make start-hive
make stop-hive
make mysql-status
make start-hbase
make stop-hbase
```

`make clean` removes HDFS and Hadoop working data inside the VMs. `make destroy` deletes the VMs. Review those effects before running them.
