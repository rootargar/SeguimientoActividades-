#!/bin/bash
# =============================================================================
# Script de instalación de Redmine 6.0 en Ubuntu con PostgreSQL
# =============================================================================
# Uso: sudo bash install_redmine.sh
# =============================================================================

set -e

REDMINE_VERSION="6.0-stable"
REDMINE_DIR="/opt/redmine"
DB_NAME="redmine"
DB_USER="redmine"
DB_PASS="redmine_password"  # Cambiar en producción

echo "============================================="
echo " Instalación de Redmine - Ubuntu + PostgreSQL"
echo "============================================="

# --- Paso 1: Instalar dependencias del sistema ---
echo "[1/8] Instalando dependencias del sistema..."
apt-get update -qq
apt-get install -y -qq \
  build-essential \
  libpq-dev \
  libmagickwand-dev \
  imagemagick \
  git \
  curl

# --- Paso 2: Verificar Ruby ---
echo "[2/8] Verificando Ruby..."
if ! command -v ruby &> /dev/null; then
  echo "ERROR: Ruby no está instalado. Se requiere Ruby 3.2 - 3.4"
  echo "Instalar con: apt-get install ruby-full"
  exit 1
fi
RUBY_VER=$(ruby -e "puts RUBY_VERSION")
echo "  Ruby encontrado: $RUBY_VER"

# --- Paso 3: Verificar PostgreSQL ---
echo "[3/8] Verificando PostgreSQL..."
if ! command -v psql &> /dev/null; then
  echo "ERROR: PostgreSQL no está instalado."
  echo "Instalar con: apt-get install postgresql postgresql-contrib"
  exit 1
fi
echo "  PostgreSQL encontrado: $(psql --version)"

# --- Paso 4: Crear base de datos ---
echo "[4/8] Configurando base de datos..."
sudo -u postgres psql -tc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE ROLE $DB_USER LOGIN ENCRYPTED PASSWORD '$DB_PASS' NOINHERIT VALID UNTIL 'infinity';"

sudo -u postgres psql -tc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE DATABASE $DB_NAME WITH ENCODING='UTF8' OWNER=$DB_USER;"

echo "  Base de datos '$DB_NAME' lista."

# --- Paso 5: Descargar Redmine ---
echo "[5/8] Descargando Redmine desde GitHub..."
if [ -d "$REDMINE_DIR" ]; then
  echo "  Directorio $REDMINE_DIR ya existe. Saltando descarga."
else
  git clone --branch $REDMINE_VERSION --depth 1 https://github.com/redmine/redmine.git "$REDMINE_DIR"
fi

# --- Paso 6: Configurar Redmine ---
echo "[6/8] Configurando Redmine..."
cd "$REDMINE_DIR"

# Configuración de base de datos
cat > config/database.yml <<EOF
production:
  adapter: postgresql
  database: $DB_NAME
  host: localhost
  username: $DB_USER
  password: "$DB_PASS"
  encoding: utf8
EOF

# Instalar gemas
bundle config set --local without 'development test'
bundle install --quiet

# --- Paso 7: Inicializar base de datos ---
echo "[7/8] Inicializando base de datos..."
bundle exec rake generate_secret_token
RAILS_ENV=production bundle exec rake db:migrate
RAILS_ENV=production REDMINE_LANG=es bundle exec rake redmine:load_default_data

# --- Paso 8: Permisos de directorios ---
echo "[8/8] Configurando permisos..."
mkdir -p tmp tmp/pdf public/assets
chmod -R 755 files log tmp public/assets

echo ""
echo "============================================="
echo " Instalación completada exitosamente!"
echo "============================================="
echo ""
echo " Para iniciar Redmine:"
echo "   cd $REDMINE_DIR"
echo "   bundle exec rails server -e production -b 0.0.0.0"
echo ""
echo " Acceder en: http://localhost:3000"
echo " Usuario: admin"
echo " Contraseña: admin"
echo ""
echo " IMPORTANTE: Cambiar la contraseña de admin"
echo "             en el primer inicio de sesión."
echo "============================================="
