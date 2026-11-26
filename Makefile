.PHONY: help setup provision start start-all stop restart status health clean destroy start-zk start-jn init-ha start-hive stop-hive hive-setup mysql-status mysql-recover spark-setup test spark-pi jupyterlab hbase-setup start-hbase stop-hbase

# Load local credentials when present; keep .env out of version control.
-include .env
export

export ANSIBLE_NOCOWS := 1

INVENTORY := ansible/inventory/hosts.ini
PLAYBOOK_DIR := ansible/playbooks
ANSIBLE = ansible-playbook -i $(INVENTORY)
VARS = --extra-vars="@ansible/group_vars/all.yml"
HEALTH_ARGS ?=

help:
	@echo "Hadoop HA Cluster - Ansible Management"
	@echo ""
	@echo "Available commands:"
	@echo "  make setup       - Create VMs and provision with Ansible"
	@echo "  make provision   - Run Ansible provisioning only"
	@echo "  make start       - Start all cluster services"
	@echo "  make stop        - Stop all cluster services"
	@echo "  make restart     - Restart all cluster services"
	@echo "  make status      - Check cluster status"
	@echo "  make health      - Verify cluster health, HA, storage, and Hive SQL"
	@echo "  make clean       - Stop cluster and clean data"
	@echo "  make destroy     - Destroy all VMs"
	@echo ""
	@echo "Individual service commands:"
	@echo "  make start-hive - Start MySQL and both Hive services"
	@echo "  make stop-hive  - Stop Hive services, then MySQL"
	@echo "  make mysql-status - Show MySQL cluster members and primary"
	@echo "  make mysql-recover - Safely recover a complete database outage"
	@echo "  make hive-setup - Configure Hive (requires initialized MySQL schema)"
	@echo "  make hbase-setup - Install and configure HBase HA"
	@echo "  make start-hbase - Start HBase HMasters and RegionServers"
	@echo "  make stop-hbase  - Stop HBase RegionServers and HMasters"
	@echo "  make start-zk    - Start ZooKeeper only"
	@echo "  make start-jn    - Start JournalNodes only"
	@echo "  make init-ha     - Initialize HA (first time only)"
	@echo "  make spark-setup - Install and configure Spark on YARN"
	@echo "  make spark-pi    - Run Spark Pi on YARN"
	@echo "  make jupyterlab  - Start JupyterLab on master1"

setup:
	@echo "Creating VMs and provisioning with Ansible..."
	vagrant up

provision:
	@echo "Running Ansible provisioning..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/site.yml $(VARS)

start-zk:
	@echo "Starting ZooKeeper cluster..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/start-zookeeper.yml $(VARS)

start-jn:
	@echo "Starting JournalNodes..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/start-journalnodes.yml $(VARS)

init-ha:
	@echo "Initializing HA cluster..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/initialize-ha.yml $(VARS)

spark-setup:
	@echo "Installing and configuring Spark on YARN..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/spark-setup.yml $(VARS)

start:
	@echo "Starting Hadoop HA cluster..."
	@$(MAKE) start-zk
	@$(MAKE) start-jn
	@$(ANSIBLE) $(PLAYBOOK_DIR)/start-cluster.yml $(VARS)
	@$(MAKE) start-hive

stop:
	@$(MAKE) stop-hive
	@echo "Stopping Hadoop HA cluster..."
	$(ANSIBLE) $(PLAYBOOK_DIR)/stop-cluster.yml $(VARS)

restart: stop
	@$(MAKE) start

status:
	@$(ANSIBLE) $(PLAYBOOK_DIR)/status.yml $(VARS)

health:
	@$(ANSIBLE) $(PLAYBOOK_DIR)/health.yml $(VARS) $(HEALTH_ARGS)
	@echo "HEALTHY: all cluster health checks passed."

clean:
	@$(MAKE) stop
	@echo "Cleaning data directories..."
	@vagrant ssh master1 -c 'sudo rm -rf /opt/hadoop/hdfs/* /opt/hadoop/journal/* /opt/hadoop/tmp/*'
	@vagrant ssh master2 -c 'sudo rm -rf /opt/hadoop/hdfs/* /opt/hadoop/journal/* /opt/hadoop/tmp/*'
	@vagrant ssh datanode1 -c 'sudo rm -rf /opt/hadoop/hdfs/* /opt/hadoop/journal/* /opt/hadoop/tmp/*'
	@vagrant ssh datanode2 -c 'sudo rm -rf /opt/hadoop/hdfs/* /opt/hadoop/tmp/*'

destroy:
	@echo "Destroying all VMs..."
	vagrant destroy -f

# Quick test
test:
	@echo "Running MapReduce Pi test..."
	@vagrant ssh master1 -c 'sudo -iu hadoop bash -c "/opt/hadoop/bin/hadoop jar /opt/hadoop/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar pi 2 100"'

spark-pi:
	@echo "Running Spark Pi on YARN..."
	@vagrant ssh master1 -c 'sudo -iu hadoop bash -c "source /home/hadoop/.bashrc && /opt/spark/bin/spark-submit --master yarn --deploy-mode cluster --class org.apache.spark.examples.SparkPi /opt/spark/examples/jars/spark-examples_2.12-3.5.4.jar 10"'

jupyterlab:
	@echo "Starting JupyterLab on master1..."
	@vagrant ssh master1 -c 'sudo -iu hadoop bash -c "bash /home/hadoop/start-jupyterlab.sh"'

# Initialization is explicit: routine startup must never format HA state.
start-all: start

start-hive:
	$(ANSIBLE) $(PLAYBOOK_DIR)/start-hive.yml $(VARS)

stop-hive:
	$(ANSIBLE) $(PLAYBOOK_DIR)/stop-hive.yml $(VARS)

hive-setup:
	$(ANSIBLE) $(PLAYBOOK_DIR)/hive-setup.yml $(VARS)

mysql-status:
	@vagrant ssh master1 -c 'sudo mysqlsh --py --file /vagrant/scripts/mysql_ha_admin.py status'

mysql-recover:
	@$(ANSIBLE) $(PLAYBOOK_DIR)/mysql-start.yml $(VARS)

hbase-setup:
	$(ANSIBLE) $(PLAYBOOK_DIR)/hbase-setup.yml $(VARS)

start-hbase:
	$(ANSIBLE) $(PLAYBOOK_DIR)/start-hbase.yml $(VARS)

stop-hbase:
	$(ANSIBLE) $(PLAYBOOK_DIR)/stop-hbase.yml $(VARS)
