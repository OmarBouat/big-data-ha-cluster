# Spark Setup Report for Hadoop HA Cluster

## Objective
The objective was to install Apache Spark on the same Hadoop HA cluster and configure it to run on YARN across all four nodes:
- master1
- master2
- datanode1
- datanode2

The setup was done so Spark jobs can be submitted from the Hadoop user account and executed on YARN.

## Environment
- Hadoop 3.3.6
- Spark 3.5.4
- Java 8 OpenJDK
- ZooKeeper for HA coordination
- YARN with Capacity Scheduler
- Ansible for provisioning
- Vagrant virtual machines

## What Was Added

### 1. Spark variables partition
File: ansible/group_vars/all.yml

    spark_version: 3.5.4
    spark_download_url: "https://archive.apache.org/dist/spark/spark-{{ spark_version }}/spark-{{ spark_version }}-bin-hadoop3.tgz"
    spark_install_dir: /opt/spark

This defines the Spark version, download location, and installation path used everywhere in the setup.

### 2. Spark setup playbook partition
File: ansible/playbooks/spark-setup.yml

    ---
    - name: Install and configure Spark on YARN
      hosts: hadoop_cluster
      become: yes
      roles:
        - spark

This playbook allows Spark to be installed independently from the rest of the Hadoop cluster.

### 3. Spark role partition
File: ansible/roles/spark/tasks/main.yml

    - name: Ensure Spark download folder exists
      file:
        path: /vagrant/downloads
        state: directory

    - name: Download Spark to shared folder
      get_url:
        url: "{{ spark_download_url }}"
        dest: "/vagrant/downloads/spark-{{ spark_version }}-bin-hadoop3.tgz"

    - name: Extract Spark
      unarchive:
        src: "/vagrant/downloads/spark-{{ spark_version }}-bin-hadoop3.tgz"
        dest: /opt
        remote_src: yes

    - name: Create Spark symlink
      file:
        src: "/opt/spark-{{ spark_version }}-bin-hadoop3"
        dest: "{{ spark_install_dir }}"
        state: link

    - name: Create Spark runtime directories
      file:
        path: "{{ item }}"
        state: directory
      loop:
        - "{{ spark_install_dir }}/logs"
        - "{{ spark_install_dir }}/work"
        - "{{ spark_install_dir }}/tmp"

    - name: Configure Spark environment in hadoop bashrc
      blockinfile:
        path: "/home/{{ hadoop_user }}/.bashrc"

    - name: Ensure Hadoop login shell sources bashrc
      copy:
        dest: "/home/{{ hadoop_user }}/.bash_profile"

    - name: Configure system-wide Spark profile
      copy:
        dest: /etc/profile.d/spark.sh

    - name: Configure spark-env.sh
      template:
        src: spark-env.sh.j2
        dest: "{{ spark_install_dir }}/conf/spark-env.sh"

    - name: Configure spark-defaults.conf
      template:
        src: spark-defaults.conf.j2
        dest: "{{ spark_install_dir }}/conf/spark-defaults.conf"

This role performs the full Spark installation and configuration on each node.

### 4. Spark environment partition
File: ansible/roles/spark/templates/spark-env.sh.j2

    #!/usr/bin/env bash

    export SPARK_HOME={{ spark_install_dir }}
    export JAVA_HOME={{ java_home }}
    export HADOOP_HOME={{ hadoop_install_dir }}
    export HADOOP_CONF_DIR={{ hadoop_install_dir }}/etc/hadoop
    export YARN_CONF_DIR={{ hadoop_install_dir }}/etc/hadoop

    {% if inventory_hostname == 'master1' %}
    export SPARK_LOCAL_IP={{ master1_ip }}
    {% elif inventory_hostname == 'master2' %}
    export SPARK_LOCAL_IP={{ master2_ip }}
    {% elif inventory_hostname == 'datanode1' %}
    export SPARK_LOCAL_IP={{ datanode1_ip }}
    {% else %}
    export SPARK_LOCAL_IP={{ datanode2_ip }}
    {% endif %}

    export SPARK_DIST_CLASSPATH=$({{ hadoop_install_dir }}/bin/hadoop classpath)
    export SPARK_LOG_DIR={{ spark_install_dir }}/logs
    export SPARK_WORKER_DIR={{ spark_install_dir }}/work

This file makes Spark aware of Hadoop, YARN, Java, and the correct node IP.

### 5. Spark defaults partition
File: ansible/roles/spark/templates/spark-defaults.conf.j2

    spark.master                              yarn
    spark.submit.deployMode                   cluster
    spark.yarn.appMasterEnv.JAVA_HOME         {{ java_home }}
    spark.executorEnv.JAVA_HOME               {{ java_home }}
    spark.yarn.appMasterEnv.HADOOP_CONF_DIR    {{ hadoop_install_dir }}/etc/hadoop
    spark.executorEnv.HADOOP_CONF_DIR         {{ hadoop_install_dir }}/etc/hadoop
    spark.yarn.appMasterEnv.YARN_CONF_DIR      {{ hadoop_install_dir }}/etc/hadoop
    spark.executorEnv.YARN_CONF_DIR           {{ hadoop_install_dir }}/etc/hadoop
    spark.yarn.queue                          default
    spark.driver.extraJavaOptions             -Djava.io.tmpdir={{ spark_install_dir }}/tmp
    spark.executor.extraJavaOptions           -Djava.io.tmpdir={{ spark_install_dir }}/tmp

This makes Spark submit jobs to YARN by default.

### 6. YARN scheduler partition
Files:
- ansible/roles/hadoop-namenode/templates/yarn-site.xml.j2
- ansible/roles/hadoop-datanode/templates/yarn-site.xml.j2
- ansible/roles/hadoop-namenode/templates/capacity-scheduler.xml.j2
- ansible/roles/hadoop-datanode/templates/capacity-scheduler.xml.j2

Scheduler configuration added:

    <property>
        <name>yarn.resourcemanager.scheduler.class</name>
        <value>org.apache.hadoop.yarn.server.resourcemanager.scheduler.capacity.CapacityScheduler</value>
    </property>

Default queue definition:

    <property>
        <name>yarn.scheduler.capacity.root.queues</name>
        <value>default</value>
    </property>

    <property>
        <name>yarn.scheduler.capacity.root.default.capacity</name>
        <value>100</value>
    </property>

This enabled Spark jobs to use the default YARN queue.

### 7. Hostname resolution partition
File: ansible/roles/common/tasks/main.yml

    - name: Remove stale hostname mapping from /etc/hosts
      lineinfile:
        path: /etc/hosts
        regexp: '^.*\s{{ inventory_hostname }}(\s.*)?$'
        state: absent

    - name: Ensure hostname maps to host-only IP
      lineinfile:
        path: /etc/hosts
        line: '{{ ansible_host }} {{ inventory_hostname }}'
        insertafter: '^127\.0\.0\.1\s+localhost'
        create: yes

This ensures each node resolves to the correct host-only IP instead of the NAT address.

### 8. Makefile command partition
File: Makefile

    spark-setup:
        @echo "Installing and configuring Spark on YARN..."
        ansible-playbook -i $(INVENTORY) $(PLAYBOOK_DIR)/spark-setup.yml --extra-vars="@ansible/group_vars/all.yml"

    spark-pi:
        @echo "Running Spark Pi on YARN..."
        @vagrant ssh master1 -c 'sudo su - hadoop -c "source /home/hadoop/.bashrc && spark-submit --master yarn --deploy-mode cluster --class org.apache.spark.examples.SparkPi /opt/spark/examples/jars/spark-examples_2.12-3.5.4.jar 10"'

These targets make Spark setup and testing simple.

## Commands Used

### Install Spark
    ansible-playbook -i ansible/inventory/hosts.ini ansible/playbooks/spark-setup.yml --extra-vars="@ansible/group_vars/all.yml"

### Start the Hadoop cluster
    make start

### Verify Spark on each node
    for n in master1 master2 datanode1 datanode2; do
      vagrant ssh "$n" -c 'sudo -i -u hadoop bash -lc "echo HOST=$(hostname); echo SPARK_HOME=$SPARK_HOME; command -v spark-submit; jps"'
    done

### Run SparkPi
    make spark-pi

### Check YARN application status
    yarn application -list -appStates FINISHED,FAILED,KILLED

## Final Result
Spark is installed on all four nodes, integrated with Hadoop YARN, and successfully runs jobs on the cluster.

The final SparkPi application completed successfully with YARN final status SUCCEEDED.
