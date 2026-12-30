# MEDICONNECT – Infrastructure Réseau & Serveur LAMP Sécurisé (Conformité RGPD)

Projet académique de 3ᵉ année en Cybersécurité (**INSA Hauts-de-France – 3A ICY**) portant sur la conception, le déploiement et le durcissement d'une plateforme de gestion de candidatures conforme aux exigences du **RGPD** (sécurité dès la conception, principe du moindre privilège, chiffrement en transit).

**Équipe** :
- **Noah** – *Partie 1 (Architecture réseau & pare-feu)* & *Partie 2 (Serveur LAMP & durcissement)* · Suivi Kanban
- **Rayyan** – *Partie 3 (Formulaire sécurisé)* & *Partie 4 (Droits d'accès & journalisation)*
- **Taha** – *Partie 5 (PIA CNIL)* & *Partie 6 (Synthèse & conformité RGPD)*

---

## Partie 1 – Architecture réseau & Pare-feu (`partie1-reseau/`)

### 1. Plan d'adressage (`172.20.10.0/28`)

| Machine | Rôle | Adresse IP | Masque | Passerelle | DNS |
| --- | --- | --- | --- | --- | --- |
| **Serveur LAMP** | Apache2, PHP 8.4, MariaDB 11.8 (VM Debian 13) | `172.20.10.12` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |
| **Poste Admin / RH** | Administration SSH & interface RH (Hôte Windows) | `172.20.10.13` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |
| **Poste Candidat** | Dépôt de candidatures en HTTPS (VM Debian 13) | `172.20.10.14` | `255.255.255.240` (`/28`) | `172.20.10.1` | `172.20.10.1` |

- Schéma réseau : [`partie1-reseau/schema_reseau_mediconnect.drawio`](partie1-reseau/schema_reseau_mediconnect.drawio) · [Export PDF](partie1-reseau/schema_reseau_mediconnect.drawio.pdf)
- Script pare-feu UFW : [`partie1-reseau/ufw-rules.sh`](partie1-reseau/ufw-rules.sh)

### 2. Matrice de flux

| Source | Destination | Protocole / Port | Autorisé | Justification |
| --- | --- | --- | --- | --- |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 443 | **Oui** | Dépôt d'une candidature en HTTPS (données personnelles chiffrées en transit) |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 80 | **Oui** | Redirection automatique HTTP → HTTPS uniquement |
| Poste candidat (`172.20.10.14`) | Serveur LAMP (`172.20.10.12`) | TCP 22 | **Non** | Administration SSH interdite depuis un poste candidat |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 443 | **Oui** | Accès à l'interface RH et d'administration en HTTPS |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 80 | **Oui** | Redirection automatique HTTP → HTTPS uniquement |
| Poste admin / RH (`172.20.10.13`) | Serveur LAMP (`172.20.10.12`) | TCP 22 | **Oui** | Administration SSH limitée à l'IP du poste admin |
| Tous les postes (`172.20.10.0/28`) | Serveur LAMP (`172.20.10.12`) | TCP 3306 | **Non** | MariaDB liée à `127.0.0.1` uniquement (aucun accès distant) |
| Tous les postes (`172.20.10.0/28`) | Serveur LAMP (`172.20.10.12`) | Tout autre port | **Non** | Politique par défaut `ufw default deny incoming` (moindre privilège) |
| Serveur LAMP (`172.20.10.12`) | Passerelle / Internet (`172.20.10.1`) | UDP/TCP 53, TCP 80/443 | **Oui** | Résolution DNS et mises à jour de sécurité Debian (`apt`) |

### 3. Preuves de validation réseau & pare-feu

#### Configuration IP fixe, routage et règles UFW sur `Server-LAMP` (`172.20.10.12`)
![IP fixe, ping et UFW sur Server-LAMP](captures/server-lamp-ip-ufw.png)

#### Accès SSH autorisé depuis le Poste Admin (`172.20.10.13`)
![Test-NetConnection port 22 depuis Admin](captures/admin-ssh-allowed.png)

#### Refus SSH depuis le `Poste-Candidat` (`172.20.10.14`)
![IP fixe, ping et refus SSH depuis Poste-Candidat](captures/poste-candidat-ip-ping-ssh-refused.png)

#### Scan de ports `nmap` depuis `Poste-Candidat` (`80/tcp` et `443/tcp` ouverts, `998` ports filtrés dont SSH `22` et MariaDB `3306`)
![Scan Nmap final depuis Poste-Candidat](captures/nmap-scan-final.png)

---

## Partie 2 – Serveur LAMP & Durcissement (`partie2-lamp/`)

### 1. Synthèse du durcissement appliqué

| Composant | Configuration appliquée | Vérification |
| --- | --- | --- |
| **Apache2 (HTTPS)** | Certificat SSL auto-signé (`/etc/ssl/mediconnect/mediconnect.crt`), `SSLProtocol -all +TLSv1.2 +TLSv1.3`, redirection permanente HTTP (`80`) → HTTPS (`443`) | `curl -I http://172.20.10.12` (`301`), `openssl s_client -tls1_1` rejeté |
| **En-têtes HTTP & Apache** | `ServerTokens Prod`, `ServerSignature Off`, `Options -Indexes`, `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN` | `curl -I -k https://172.20.10.12` (`Server: Apache`, sans version ni OS) |
| **PHP 8.4** | `expose_php = Off`, `display_errors = Off`, `log_errors = On` (`/etc/php/8.4/apache2/php.ini`) | Aucun en-tête `X-Powered-By` exposé |
| **MariaDB 11.8** | `mariadb-secure-installation`, `bind-address = 127.0.0.1`, base `mediconnect`, utilisateur `mediconnect_app@localhost` limité à `SELECT, INSERT, UPDATE, DELETE` | `SHOW GRANTS FOR 'mediconnect_app'@'localhost'` |

- Fichiers de configuration : [`partie2-lamp/apache/000-default.conf`](partie2-lamp/apache/000-default.conf) · [`partie2-lamp/apache/mediconnect-ssl.conf`](partie2-lamp/apache/mediconnect-ssl.conf)
- Script reproductible de durcissement : [`partie2-lamp/hardening.sh`](partie2-lamp/hardening.sh)

### 2. Preuves de validation LAMP & durcissement

#### Redirection HTTP → HTTPS, en-têtes de sécurité et rejet TLS 1.1 (`curl -I` + `openssl s_client`)
![Vérification HTTPS, en-têtes et rejet TLS 1.1](captures/https-headers-tls-check.png)

#### Durcissement MariaDB – Compte `mediconnect_app@localhost` à droits minimaux (`SHOW GRANTS`)
![MariaDB SHOW GRANTS](captures/mariadb-show-grants.png)

---

## Structure du dépôt

```text
.
├── partie1-reseau/
│   ├── schema_reseau_mediconnect.drawio
│   ├── schema_reseau_mediconnect.drawio.pdf
│   ├── ufw-rules.sh
│   └── README.md
├── partie2-lamp/
│   ├── apache/
│   │   ├── 000-default.conf
│   │   └── mediconnect-ssl.conf
│   ├── hardening.sh
│   └── README.md
├── captures/
│   ├── server-lamp-ip-ufw.png
│   ├── admin-ssh-allowed.png
│   ├── poste-candidat-ip-ping-ssh-refused.png
│   ├── nmap-scan-final.png
│   ├── https-headers-tls-check.png
│   └── mariadb-show-grants.png
└── .gitignore
```
