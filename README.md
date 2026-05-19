# WordPress E-Commerce — Runbook

WordPress + WooCommerce e-commerce site running on Docker Compose with Nginx reverse proxy.

**Live site:** <https://aleksandrsbelkins.tech>

## Stack

- WordPress 6.x with WooCommerce (Apache + mod_php)
- MariaDB 11
- Nginx 1.27 (reverse proxy + CDN cache headers)
- Cloudflare (DNS + CDN + SSL)
- Docker image: `aleksandrsbelkins/wordpress-app:latest` (Docker Hub)

## Architecture

```
                    ┌─────────────┐
                    │    User     │
                    └──────┬──────┘
                           │ HTTPS
                    ┌──────▼──────┐
                    │  Cloudflare │  CDN + SSL termination
                    │   CDN/WAF   │  Static assets cached here
                    └──────┬──────┘
                           │ HTTPS (Origin Certificate)
                    ┌──────▼──────┐
                    │    Nginx    │  Reverse proxy
                    │   :80/:443  │  Cache-Control headers
                    └──────┬──────┘
                           │ HTTP
               ┌───────────▼───────────┐
               │  WordPress (Apache)   │  PHP + WooCommerce
               │       :80             │
               └───────────┬───────────┘
                           │
                    ┌──────▼──────┐
                    │   MariaDB   │  Database
                    │    :3306    │
                    └─────────────┘
```

## Prerequisites

- Ubuntu 22.04+ server (1 GB RAM minimum)
- Docker + Docker Compose installed
- Domain pointed to server IP via Cloudflare

## Deploy on a new server

### 1. Install Docker

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

### 2. Clone the repository

```bash
git clone https://github.com/belkinsAleksandrs/wordpress-app.git /opt/wp-app
cd /opt/wp-app
```

### 3. Add swap (required for 1 GB RAM servers)

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
sudo sysctl vm.swappiness=10
echo 'vm.swappiness=10' | sudo tee -a /etc/sysctl.conf
```

### 4. Configure environment

```bash
cp .env.example .env
nano .env  # set DB passwords, admin credentials
```

### 5. Add SSL certificate (Cloudflare Origin Certificate)

```bash
mkdir -p nginx/ssl
# Paste your Cloudflare Origin Certificate:
nano nginx/ssl/cert.pem
nano nginx/ssl/key.pem
chmod 600 nginx/ssl/key.pem
```

### 6. Start the application

```bash
docker compose up -d
```

### 7. Fix upload directory permissions

```bash
# www-data (UID=33, GID=33) is the Apache web server user inside the container
sudo chown -R 33:33 wp-content/uploads/
sudo chmod -R 775 wp-content/uploads/
```

### 8. Verify

```bash
docker compose ps              # all containers should be Up
curl -I https://yourdomain.com # should return HTTP 200
```

## Update site URL after deploy

If moving to a new server/domain, update URLs using wp-cli (recommended):

```bash
docker compose exec wordpress wp search-replace 'https://OLD_URL' 'https://NEW_URL' \
  --all-tables --allow-root
docker compose up -d --force-recreate wordpress
```

Or directly via MariaDB if wp-cli fails (OOM with large sites):

```bash
source .env
docker compose exec db mariadb -u"$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" -e "
UPDATE wp_options SET option_value = REPLACE(option_value, 'https://OLD_URL', 'https://NEW_URL');
UPDATE wp_posts SET post_content = REPLACE(post_content, 'https://OLD_URL', 'https://NEW_URL');
UPDATE wp_posts SET guid = REPLACE(guid, 'https://OLD_URL', 'https://NEW_URL');
UPDATE wp_postmeta SET meta_value = REPLACE(meta_value, 'https://OLD_URL', 'https://NEW_URL');
"
docker compose up -d --force-recreate wordpress
```

## Backup

Backups managed via **UpdraftPlus** plugin (Settings → UpdraftPlus Backups).  
Manual DB backup:

```bash
source .env
docker compose exec db mariadb-dump -u"$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" > backup_$(date +%Y%m%d).sql
```

## Plugins

| Plugin                   | Purpose                               |
| ------------------------ | ------------------------------------- |
| WooCommerce              | E-commerce engine                     |
| Kadence Blocks           | Page builder blocks                   |
| WP Super Cache           | Page caching                          |
| Autoptimize              | JS/CSS minification and deferral      |
| Wordfence                | Security / WAF                        |
| UpdraftPlus              | Automated backups                     |
| Google Site Kit          | Analytics                             |
| WooCommerce PDF Invoices | PDF invoices attached to order emails |
| WP Mail SMTP             | Transactional email via Gmail SMTP    |
