# Partie 2 – Serveur LAMP & Durcissement

## Stack installée
- **Apache2** (avec modules `ssl`, `headers`, `rewrite`)
- **PHP 8.4** (`libapache2-mod-php`, `php-mysql`)
- **MariaDB 11.8** (`mariadb-server`)
- **OpenSSL**

## Vérifications exécutées
```bash
# Redirection HTTP -> HTTPS (301) et en-têtes de sécurité
curl -I http://172.20.10.12
curl -I -k https://172.20.10.12

# Rejet de TLS 1.1
openssl s_client -connect 172.20.10.12:443 -tls1_1 </dev/null

# Vérification écoute locale et droits minimaux MariaDB
grep bind-address /etc/mysql/mariadb.conf.d/50-server.cnf
sudo mariadb -e "SHOW GRANTS FOR 'mediconnect_app'@'localhost';"
```
