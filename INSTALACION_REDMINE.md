# Guía de Instalación de Redmine

## Requisitos del sistema

| Componente | Versión requerida | Tu equipo |
|---|---|---|
| **OS** | Ubuntu 20.04+ | Ubuntu 24.04 LTS |
| **Ruby** | 3.2 - 3.4 | 3.3.6 |
| **PostgreSQL** | 14+ | 16.11 |
| **Bundler** | 2.0+ | (incluido con Ruby) |

## Instalación rápida (script automático)

```bash
sudo bash install_redmine.sh
```

El script realizará todos los pasos automáticamente.

## Instalación manual paso a paso

### 1. Instalar dependencias del sistema

```bash
sudo apt-get update
sudo apt-get install -y build-essential libpq-dev libmagickwand-dev imagemagick git curl
```

### 2. Crear la base de datos

```bash
sudo -u postgres psql
```

```sql
CREATE ROLE redmine LOGIN ENCRYPTED PASSWORD 'redmine_password' NOINHERIT;
CREATE DATABASE redmine WITH ENCODING='UTF8' OWNER=redmine;
\q
```

### 3. Descargar Redmine

```bash
git clone --branch 6.0-stable --depth 1 https://github.com/redmine/redmine.git /opt/redmine
cd /opt/redmine
```

### 4. Configurar base de datos

```bash
cp config/database.yml.example config/database.yml
```

Editar `config/database.yml` con los datos de conexión:

```yaml
production:
  adapter: postgresql
  database: redmine
  host: localhost
  username: redmine
  password: "redmine_password"
  encoding: utf8
```

### 5. Instalar dependencias Ruby

```bash
bundle config set --local without 'development test'
bundle install
```

### 6. Inicializar la aplicación

```bash
bundle exec rake generate_secret_token
RAILS_ENV=production bundle exec rake db:migrate
RAILS_ENV=production REDMINE_LANG=es bundle exec rake redmine:load_default_data
```

### 7. Configurar permisos

```bash
mkdir -p tmp tmp/pdf public/assets
chmod -R 755 files log tmp public/assets
```

### 8. Iniciar Redmine

```bash
bundle exec rails server -e production -b 0.0.0.0
```

Acceder en: **http://localhost:3000**

- **Usuario:** admin
- **Contraseña:** admin

## Post-instalación

1. Cambiar la contraseña del administrador inmediatamente
2. Configurar el correo electrónico en `config/configuration.yml`
3. Crear proyectos y usuarios desde la interfaz web
4. Para producción, configurar con Puma + Nginx como proxy reverso

## Referencia

- Repositorio oficial: https://github.com/redmine/redmine
- Documentación: https://www.redmine.org/guide
