#!/usr/bin/env bash
# Configuration du pare-feu UFW sur Server-LAMP (172.20.10.12/28)
set -euo pipefail

sudo ufw default deny incoming
sudo ufw default allow outgoing

# Flux web autorisés (80 pour redirection vers 443 uniquement)
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Administration SSH restreinte au poste Admin / RH uniquement
sudo ufw allow from 172.20.10.13 to any port 22 proto tcp

sudo ufw --force enable
sudo ufw status numbered
