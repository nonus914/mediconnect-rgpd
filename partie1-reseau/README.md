# Partie 1 – Architecture réseau & Pare-feu

## Tableau d'adressage (`172.20.10.0/28`)

| Machine | Rôle | Adresse IP | Masque | Passerelle | DNS |
| --- | --- | --- | --- | --- | --- |
| **Serveur LAMP** | Apache, PHP, MariaDB (VM Debian 13) | `172.20.10.12` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |
| **Poste admin et RH** | Administration SSH & interface RH | `172.20.10.13` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |
| **Poste candidat** | Dépôt de candidature (HTTPS) | `172.20.10.14` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |

## Matrice de flux

| Source | Destination | Protocole / Port | Autorisé | Justification |
| --- | --- | --- | --- | --- |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 443 | **Oui** | Dépôt d'une candidature en HTTPS |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 80 | **Oui** | Redirection automatique HTTP → HTTPS |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 22 | **Non** | SSH interdit depuis un poste candidat |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 443 | **Oui** | Accès à l'interface RH en HTTPS |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 80 | **Oui** | Redirection automatique HTTP → HTTPS |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 22 | **Oui** | Administration SSH limitée à l'IP admin |
| Tous les postes (`172.20.10.0/28`) | Serveur LAMP (`172.20.10.12`) | TCP 3306 | **Non** | MariaDB écoutant sur `127.0.0.1` uniquement |
| Tous les postes (`172.20.10.0/28`) | Serveur LAMP (`172.20.10.12`) | Tout autre port | **Non** | Politique par défaut `ufw default deny incoming` |
| Serveur LAMP (`172.20.10.12`) | Passerelle / Internet (`172.20.10.1`) | UDP/TCP 53, TCP 80/443 | **Oui** | Résolution DNS et mises à jour Debian (`apt`) |
