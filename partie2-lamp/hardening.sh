#!/usr/bin/env bash
# Script de durcissement LAMP (Apache2, PHP 8.4, MariaDB) pour Server-LAMP
set -euo pipefail

DB_PASS="${DB_PASS:-CHANGE_ME_STRONG_PASSWORD}"

# 1. Génération du certificat SSL auto-signé
sudo mkdir -p /etc/ssl/mediconnect
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/mediconnect/mediconnect.key \
  -out /etc/ssl/mediconnect/mediconnect.crt \
  -subj "/C=FR/ST=Hauts-de-France/L=Valenciennes/O=MEDICONNECT/CN=172.20.10.12"

# 2. Activation des modules et VirtualHosts Apache2
sudo a2enmod ssl headers rewrite
sudo cp apache/000-default.conf /etc/apache2/sites-available/000-default.conf
sudo cp apache/mediconnect-ssl.conf /etc/apache2/sites-available/mediconnect-ssl.conf
sudo a2ensite mediconnect-ssl.conf

# 3. Durcissement Apache2 & PHP 8.4
sudo sed -i 's/^ServerTokens .*/ServerTokens Prod/' /etc/apache2/conf-available/security.conf
sudo sed -i 's/^ServerSignature .*/ServerSignature Off/' /etc/apache2/conf-available/security.conf
sudo sed -i 's/^expose_php = .*/expose_php = Off/' /etc/php/8.4/apache2/php.ini
sudo sed -i 's/^display_errors = .*/display_errors = Off/' /etc/php/8.4/apache2/php.ini
sudo sed -i 's/^log_errors = .*/log_errors = On/' /etc/php/8.4/apache2/php.ini

sudo apache2ctl configtest
sudo systemctl restart apache2

# 4. Création de la base et de l'utilisateur MariaDB à droits minimaux
sudo mariadb -e "CREATE DATABASE IF NOT EXISTS mediconnect;"
sudo mariadb -e "CREATE USER IF NOT EXISTS 'mediconnect_app'@'localhost' IDENTIFIED BY '${DB_PASS}';"
sudo mariadb -e "GRANT SELECT, INSERT, UPDATE, DELETE ON mediconnect.* TO 'mediconnect_app'@'localhost';"
sudo mariadb -e "FLUSH PRIVILEGES;"
