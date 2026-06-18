#!/bin/bash
set -e

MW_DIR="/opt/mikrowizard"
NGINX_CONF_DIR="$MW_DIR/nginx/conf.d"
NGINX_CERTS_DIR="$MW_DIR/nginx/certs"

echo "------------------------------------------------"
echo "  Installing MikroWizard (Automated Installer)"
echo "------------------------------------------------"
sleep 1

echo "[1/8] Creating directory structure..."
sudo mkdir -p $NGINX_CONF_DIR
sudo mkdir -p $NGINX_CERTS_DIR
sudo mkdir -p $MW_DIR

echo "[2/8] Installing Docker and Docker Compose..."
sudo apt update -y
sudo apt install -y docker.io docker-compose-plugin
sudo systemctl enable docker --now

echo "[3/8] Writing docker-compose.yml..."
sudo tee $MW_DIR/docker-compose.yml > /dev/null << 'EOF'
version: "3.8"

services:
  postgres:
    image: postgres:15
    restart: unless-stopped
    environment:
      POSTGRES_USER: mikrowizard
      POSTGRES_PASSWORD: Sentient123&
      POSTGRES_DB: mikrowizarddb
    volumes:
      - pgdata:/var/lib/postgresql/data
    networks:
      - mikronet

  redis:
    image: redis/redis-stack-server:latest
    restart: unless-stopped
    command: ["redis-stack-server"]
    volumes:
      - redisdata:/data
    networks:
      - mikronet

  mikroman:
    image: mikrowizard/mikroman:latest
    restart: unless-stopped
    depends_on:
      - postgres
      - redis
    environment:
      DATABASE_HOST: postgres
      DATABASE_PORT: 5432
      DATABASE_NAME: mikrowizarddb
      DATABASE_USER: mikrowizard
      DATABASE_PASSWORD: Sentient123
      REDIS_URL: redis://redis:6379
      SECRET_KEY: Sentientnet
      ALLOWED_HOSTS: "localhost,127.0.0.1"
    volumes:
      - mikroman_logs:/app/logs
    networks:
      - mikronet

  mikrofront:
    image: mikrowizard/mikrofront:latest
    restart: unless-stopped
    depends_on:
      - mikroman
    environment:
      REACT_APP_BACKEND_URL: http://mikroman:8000
    networks:
      - mikronet

  nginx:
    image: nginx:stable
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/conf.d:/etc/nginx/conf.d:ro
      - ./nginx/certs:/etc/nginx/certs:ro
    depends_on:
      - mikrofront
      - mikroman
    networks:
      - mikronet

volumes:
  pgdata:
  redisdata:
  mikroman_logs:

networks:
  mikronet:
    driver: bridge
EOF

echo "[4/8] Creating Nginx configuration..."
sudo tee $NGINX_CONF_DIR/mikrowizard.conf > /dev/null << 'EOF'
server {
    listen 80;
    server_name _;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name _;

    ssl_certificate /etc/nginx/certs/fullchain.pem;
    ssl_certificate_key /etc/nginx/certs/privkey.pem;

    location /api/ {
        proxy_pass http://mikroman:8000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }

    location / {
        proxy_pass http://mikrofront:3000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

echo "[5/8] Creating placeholder SSL certificates..."
sudo tee $NGINX_CERTS_DIR/fullchain.pem > /dev/null <<< "DUMMY CERT - REPLACE WITH REAL CERT"
sudo tee $NGINX_CERTS_DIR/privkey.pem > /dev/null <<< "DUMMY KEY - REPLACE WITH REAL KEY"

echo "[6/8] Setting permissions..."
sudo chmod -R 755 $MW_DIR
sudo chmod 600 $NGINX_CERTS_DIR/*

echo "[7/8] Starting MikroWizard Docker stack..."
cd $MW_DIR
sudo docker compose up -d

echo "[8/8] Installation completed!"
echo "------------------------------------------------"
echo " MikroWizard installed successfully!"
echo "------------------------------------------------"
echo " Access via: http://YOUR-SERVER-IP"
echo " HTTPS requires uploading real certificates to:"
echo "   $NGINX_CERTS_DIR"
echo ""
echo " Logs:"
echo "   docker compose logs -f mikroman"
echo "   docker compose logs -f mikrofront"
echo "   docker compose logs -f nginx"
echo ""
echo " To restart:"
echo "   docker compose restart"
echo "------------------------------------------------"
