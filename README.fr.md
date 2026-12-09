# shay-docker

Dépôt de déploiement de **Shay**, un lecteur RSS moderne. Il assemble le [frontend](https://github.com/chemel/shay-frontend) Angular et le [backend](https://github.com/chemel/shay-backend) Symfony dans une seule image Docker basée sur [FrankenPHP](https://frankenphp.dev/).

*Read in English: [README.md](README.md)*

## Architecture

La stack, définie dans [compose.yml](compose.yml), lance trois services :

| Service       | Rôle                                                                                         |
|---------------|----------------------------------------------------------------------------------------------|
| `app`         | FrankenPHP (Caddy) qui sert l'application Angular et l'API Symfony sous `/api`               |
| `feed-worker` | Même image, exécute `app:feed:fetch --daemon` pour récupérer les flux RSS en arrière-plan    |
| `db`          | PostgreSQL 16                                                                                |

Deux volumes conservent les données : `db_data` (base de données) et `caddy_data` (certificats TLS).

Au démarrage, le conteneur `app` ([docker/entrypoint.sh](docker/entrypoint.sh)) préchauffe le cache, met à jour le schéma de la base, génère la paire de clés JWT si elle n'existe pas, puis initialise l'application (premier utilisateur, catégories et flux par défaut).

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

```sh
cp .env.example .env
```

Puis modifier `.env` :

```sh
# Adresse du site
#   :80              → HTTP simple sur le port 80 (tests, local)
#   app.exemple.fr   → HTTPS automatique via Let's Encrypt
# Ne jamais laisser cette valeur vide.
SERVER_NAME=:80

# Ports de l'hôte associés aux ports HTTP et HTTPS du conteneur
HOST_HTTP_PORT=80
HOST_HTTPS_PORT=443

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

L'application est disponible sur http://localhost (ou sur `https://<SERVER_NAME>` si un domaine est configuré). Si `HOST_HTTP_PORT` a été modifié, utiliser `http://localhost:<HOST_HTTP_PORT>`.

Suivre les logs :

```sh
docker compose logs -f app
```

### 4. Première connexion

Au premier démarrage, un utilisateur par défaut est créé avec les identifiants **`admin` / `admin`**.

> [!WARNING]
> Changer ce mot de passe immédiatement, surtout si l'instance est accessible publiquement.

Pour créer d'autres utilisateurs :

```sh
docker compose exec app php bin/console app:user-create
```

## HTTPS automatique

Renseigner le domaine dans `.env` :

```sh
SERVER_NAME=app.exemple.fr
```

puis redémarrer (`docker compose up -d`). Caddy obtient et renouvelle seul le certificat. Les certificats sont conservés dans le volume `caddy_data`.

Le HTTPS automatique nécessite que les ports de l'hôte soient `80` et `443` (valeurs par défaut) pour que Let's Encrypt puisse valider le domaine.

## Mise à jour

```sh
git pull
git submodule update --init --recursive
docker compose up -d --build
```

Pour suivre le dernier commit des branches des sous-modules :

```sh
git submodule update --remote
```

## Sauvegarde et restauration

Sauvegarder la base :

```sh
docker compose exec db pg_dump -U shay shay > backup.sql
```

Restaurer :

```sh
docker compose exec -T db psql -U shay shay < backup.sql
```

## Commandes utiles

```sh
docker compose ps                                   # état des services
docker compose logs -f feed-worker                  # logs de la récupération des flux
docker compose exec app php bin/console <commande>  # console Symfony
docker compose exec db psql -U shay shay            # shell PostgreSQL
docker compose down                                 # arrêt (les volumes sont conservés)
```

## Licence

MIT, voir [LICENSE](LICENSE).
