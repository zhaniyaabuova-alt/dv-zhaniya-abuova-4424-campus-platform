#!/bin/bash
# Runs ONCE, on the first start of the MySQL StatefulSet (empty data dir),
# inside the official mysql image entrypoint (docker_process_sql runs SQL as root).
# Passwords come from the Secret dv-zhaniya-abuova-4424-mysql-secrets (synced from SSM).
# (no "set -u" here: this file is sourced by the image entrypoint)

docker_process_sql <<-EOSQL
	-- Password policy (my variant: min length 15, special character required)
	INSTALL COMPONENT 'file://component_validate_password';
	SET PERSIST validate_password.length = 15;
	SET PERSIST validate_password.policy = 'MEDIUM';
	SET PERSIST validate_password.special_char_count = 1;
	SET PERSIST validate_password.mixed_case_count = 1;
	SET PERSIST validate_password.number_count = 1;

	CREATE DATABASE IF NOT EXISTS campus;

	-- Tables are created by admin, so app_rw needs no DDL rights (least privilege).
	CREATE TABLE IF NOT EXISTS campus.items (
	  id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
	  title VARCHAR(200) NOT NULL,
	  description TEXT NOT NULL,
	  created_at DATETIME NOT NULL,
	  attachment_key VARCHAR(300) NULL,
	  attachment_name VARCHAR(200) NULL,
	  attachment_type VARCHAR(100) NULL
	);

	-- Users may connect only from the pod network of k3s (10.42.0.0/16).
	CREATE USER 'admin'@'10.42.%'  IDENTIFIED BY '${MYSQL_ADMIN_PASSWORD}';
	CREATE USER 'app_rw'@'10.42.%' IDENTIFIED BY '${MYSQL_APP_RW_PASSWORD}' WITH MAX_USER_CONNECTIONS 50;
	CREATE USER 'app_ro'@'10.42.%' IDENTIFIED BY '${MYSQL_APP_RO_PASSWORD}' WITH MAX_USER_CONNECTIONS 10;
	CREATE USER 'exporter'@'10.42.%' IDENTIFIED BY '${MYSQL_EXPORTER_PASSWORD}' WITH MAX_USER_CONNECTIONS 3;

	-- admin: DDL + DML on the app database only (not a server superuser)
	GRANT ALL PRIVILEGES ON campus.* TO 'admin'@'10.42.%';
	-- app_rw: only DML on the app's tables (no CREATE, ALTER, DROP)
	GRANT SELECT, INSERT, UPDATE, DELETE ON campus.* TO 'app_rw'@'10.42.%';
	-- app_ro: only SELECT (reporting / Grafana)
	GRANT SELECT ON campus.* TO 'app_ro'@'10.42.%';
	-- mysqld-exporter for Prometheus
	GRANT PROCESS, REPLICATION CLIENT ON *.* TO 'exporter'@'10.42.%';
	GRANT SELECT ON performance_schema.* TO 'exporter'@'10.42.%';
	FLUSH PRIVILEGES;
EOSQL
echo "campus init done"
