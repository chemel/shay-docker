# shay-docker

Dépôt de déploiement de **Shay** : il assemble le frontend Angular et le backend Symfony dans une seule image Docker basée sur [FrankenPHP](https://frankenphp.dev/).

## Prérequis

- Docker et Docker Compose v2
- Pour le HTTPS : un nom de domaine pointant vers le serveur, ports **80** et **443** ouverts

## Installation

### 1. Récupérer le projet avec ses sous-modules

```sh
git clone --recurse-submodules https://github.com/chemel/shay-docker.git shay-docker
cd shay-docker
```

### 2. Créer le fichier `.env`

Créer un fichier `.env` à la racine :

```sh
# Adresse du site
#   :80              → HTTP simple sur le port 80 (tests, local)
#   app.exemple.fr   → HTTPS automatique via Let's Encrypt
# Ne jamais laisser cette valeur vide.
SERVER_NAME=:80

# Symfony
APP_ENV=prod
APP_SECRET=<chaîne aléatoire>
DATABASE_URL=postgresql://shay:<mot-de-passe>@db/shay?serverVersion=16&charset=utf8

# PostgreSQL
POSTGRES_DB=shay
POSTGRES_USER=shay
POSTGRES_PASSWORD=<mot-de-passe>
```

Le mot de passe de `DATABASE_URL` doit être identique à `POSTGRES_PASSWORD`. Pour générer des valeurs aléatoires :

```sh
openssl rand -hex 16
```

### 3. Builder et démarrer

```sh
docker compose up -d --build
```

L'application est disponible sur http://localhost (ou sur `https://<SERVER_NAME>` si un domaine est configuré).

Suivre les logs :

```sh
docker compose logs -f app
```

## HTTPS automatique

Il suffit de renseigner le domaine dans `.env` :

```sh
SERVER_NAME=app.exemple.fr
```

puis de redémarrer (`docker compose up -d`). Caddy obtient et renouvelle seul le certificat. Les certificats sont conservés dans le volume `caddy_data`.

## Mise à jour

```sh
git pull
git submodule update --init --recursive
docker compose up -d --build
```

Pour suivre la dernière version des branches des sous-modules :

```sh
git submodule update --remote
```

Sauvegarde de la base :

```sh
docker compose exec db pg_dump -U shay shay > backup.sql
```

Restauration :

```sh
docker compose exec -T db psql -U shay shay < backup.sql
```

## Commandes utiles

```sh
docker compose ps                                   # état des services
docker compose exec app php bin/console <commande>  # console Symfony
docker compose exec db psql -U shay shay            # shell PostgreSQL
docker compose down                                 # arrêt (les volumes sont conservés)
```

## Licence

MIT — voir [LICENSE](LICENSE).
