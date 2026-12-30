# MEDICONNECT – Infrastructure Réseau & Serveur LAMP Sécurisé (Conformité RGPD)

Projet académique de 3ᵉ année en Cybersécurité (**INSA Hauts-de-France – 3A ICY**) portant sur la conception et le durcissement d'une plateforme de gestion de candidatures conforme aux exigences du **RGPD** (sécurité dès la conception, principe du moindre privilège, chiffrement en transit).

**Équipe** : Noah *(Parties 1 & 2 – Architecture réseau & Serveur LAMP)* · Rayyan *(Parties 3 & 4 – Application & Logs)* · Taha *(Parties 5 & 6 – PIA CNIL & Conformité RGPD)*

---

## Architecture globale

L'infrastructure repose sur un sous-réseau dédié (`172.20.10.0/28`) composé de trois machines aux rôles strictement cloisonnés :

| Machine | Rôle | Adresse IP | Masque | Passerelle / DNS |
| --- | --- | --- | --- | --- |
| **Serveur LAMP** | Debian 13 – Apache2, PHP 8.4, MariaDB 11.8 | `172.20.10.12` | `255.255.255.240` (`/28`) | `172.20.10.1` |
| **Poste Admin / RH** | Administration SSH & interface RH | `172.20.10.13` | `255.255.255.240` (`/28`) | `172.20.10.1` |
| **Poste Candidat** | Dépôt de candidatures en HTTPS uniquement | `172.20.10.14` | `255.255.255.240` (`/28`) | `172.20.10.1` |

Le schéma réseau éditable est disponible dans [`partie1-reseau/schema_reseau_mediconnect.drawio`](partie1-reseau/schema_reseau_mediconnect.drawio).

---

## Mesures de sécurité mises en œuvre

### 1. Cloisonnement réseau & Pare-feu (`partie1-reseau/`)
- **Politique par défaut restrictive** : `ufw default deny incoming` / `ufw default allow outgoing`.
- **Flux entrants autorisés** :
  - `TCP 443` (HTTPS) et `TCP 80` (redirection permanente vers HTTPS uniquement).
  - `TCP 22` (SSH) **strictement restreint à l'IP d'administration `172.20.10.13`**.
  - `TCP 3306` (MariaDB) bloqué depuis tout le réseau.

### 2. Serveur LAMP & Durcissement (`partie2-lamp/`)
- **Chiffrement en transit (HTTPS / TLS)** :
  - Certificat SSL généré via OpenSSL, redirection permanente `301` HTTP → HTTPS.
  - Protocoles obsolètes désactivés : `SSLProtocol -all +TLSv1.2 +TLSv1.3` (rejet de TLS 1.1 vérifié).
- **Durcissement Apache2 & PHP 8.4** :
  - Masquage de l'empreinte serveur : `ServerTokens Prod`, `ServerSignature Off`, `expose_php = Off`.
  - Désactivation du listage de répertoires (`Options -Indexes`) et de l'affichage des erreurs (`display_errors = Off`, `log_errors = On`).
  - En-têtes de sécurité HTTP : `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN`.
- **Durcissement MariaDB 11.8** :
  - `mariadb-secure-installation` appliqué (suppression des utilisateurs anonymes, de la base `test` et du login `root` distant).
  - Écoute restreinte à l'interface locale (`bind-address = 127.0.0.1`).
  - Compte applicatif dédié `mediconnect_app@localhost` limité au strict nécessaire (`SELECT, INSERT, UPDATE, DELETE` uniquement — aucun droit `CREATE`, `DROP` ou `GRANT`).

---

## Preuves de validation

### Scan de ports (`nmap`) depuis `Poste-Candidat` (`172.20.10.14`)
Seuls les ports `80/tcp` et `443/tcp` sont ouverts ; les 998 autres ports (dont SSH `22` et MariaDB `3306`) sont filtrés par UFW :

![Scan Nmap depuis Poste-Candidat](captures/nmap-scan-final.png)

### Refus de connexion SSH depuis `Poste-Candidat`
La connectivité réseau (`ping`) est fonctionnelle, mais toute tentative SSH depuis un poste non-administrateur est bloquée :

![Test IP, Ping et refus SSH](captures/poste-candidat-ip-ping-ssh-refused.png)

### Vérification HTTPS, en-têtes de sécurité et rejet TLS 1.1
Redirection `301`, `Server: Apache` sans version ni OS, en-têtes HSTS / `nosniff` / `SAMEORIGIN`, et rejet de TLS 1.1 :

![Vérification curl et OpenSSL](captures/https-headers-tls-check.png)

---

## Structure du dépôt

```text
.
├── partie1-reseau/
│   ├── schema_reseau_mediconnect.drawio
│   ├── ufw-rules.sh
│   └── README.md
├── partie2-lamp/
│   ├── apache/
│   │   ├── 000-default.conf
│   │   └── mediconnect-ssl.conf
│   ├── hardening.sh
│   └── README.md
├── captures/
│   ├── nmap-scan-final.png
│   ├── poste-candidat-ip-ping-ssh-refused.png
│   └── https-headers-tls-check.png
└── .gitignore
```
