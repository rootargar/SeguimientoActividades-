# Guía de Instalación de Redmine

## Requisitos del sistema

| Componente | Versión requerida |
|---|---|
| **OS** | Windows 10/11 o Ubuntu 20.04+ |
| **Ruby** | 3.2 - 3.4 |
| **PostgreSQL** | 14+ |
| **Bundler** | 2.0+ (incluido con Ruby) |
| **Git** | 2.0+ |

---

## Windows (PowerShell)

### Instalación rápida

1. Abrir **PowerShell como Administrador**
2. Ejecutar:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\install_redmine_windows.ps1
```

El script automáticamente:
- Instala Chocolatey (si no existe)
- Instala Ruby, PostgreSQL, Git e ImageMagick (si faltan)
- Crea la base de datos y el usuario
- Descarga Redmine en `C:\Redmine`
- Configura y migra la base de datos
- Crea un acceso directo `iniciar_redmine.bat`

### Parámetros opcionales

```powershell
.\install_redmine_windows.ps1 -InstallDir "D:\MiRedmine" -DbPass "mi_password_seguro" -DbPort 5433
```

| Parámetro | Default | Descripción |
|---|---|---|
| `-InstallDir` | `C:\Redmine` | Directorio de instalación |
| `-DbName` | `redmine` | Nombre de la base de datos |
| `-DbUser` | `redmine` | Usuario de PostgreSQL |
| `-DbPass` | `redmine_password` | Contraseña de PostgreSQL |
| `-DbHost` | `127.0.0.1` | Host de PostgreSQL |
| `-DbPort` | `5432` | Puerto de PostgreSQL |

### Iniciar Redmine en Windows

**Opción 1:** Doble clic en `C:\Redmine\iniciar_redmine.bat`

**Opción 2:** Desde PowerShell:
```powershell
cd C:\Redmine
$env:RAILS_ENV = "production"
bundle exec rails server -b 0.0.0.0
```

### Instalación manual en Windows

Si prefieres instalar paso a paso:

#### 1. Instalar Ruby
Descargar **Ruby+Devkit 3.3.x (x64)** desde [rubyinstaller.org](https://rubyinstaller.org/downloads/) e instalar con MSYS2.

#### 2. Instalar PostgreSQL
Descargar desde [postgresql.org](https://www.postgresql.org/download/windows/) o con Chocolatey:
```powershell
choco install postgresql16 -y
```

#### 3. Crear base de datos
```powershell
psql -h 127.0.0.1 -U postgres
```
```sql
CREATE ROLE redmine LOGIN ENCRYPTED PASSWORD 'redmine_password' NOINHERIT;
CREATE DATABASE redmine WITH ENCODING='UTF8' OWNER=redmine;
\q
```

> **Nota Windows:** Usar `127.0.0.1` en lugar de `localhost` para evitar problemas con IPv6.

#### 4. Descargar Redmine
```powershell
git clone --branch 6.0-stable --depth 1 https://github.com/redmine/redmine.git C:\Redmine
cd C:\Redmine
```

#### 5. Configurar base de datos
Crear `config\database.yml`:
```yaml
production:
  adapter: postgresql
  database: redmine
  host: 127.0.0.1
  port: 5432
  username: redmine
  password: "redmine_password"
  encoding: utf8
```

#### 6. Instalar dependencias
```powershell
bundle config set --local without "development test"
bundle install
```

#### 7. Inicializar la aplicación
```powershell
$env:RAILS_ENV = "production"
bundle exec rake generate_secret_token
bundle exec rake db:migrate
$env:REDMINE_LANG = "es"
bundle exec rake redmine:load_default_data
```

#### 8. Iniciar
```powershell
$env:RAILS_ENV = "production"
bundle exec rails server -b 0.0.0.0
```

---

## Linux (Ubuntu/Debian)

### Instalación rápida

```bash
sudo bash install_redmine.sh
```

### Instalación manual

#### 1. Instalar dependencias
```bash
sudo apt-get update
sudo apt-get install -y build-essential libpq-dev libmagickwand-dev imagemagick git curl
```

#### 2. Crear la base de datos
```bash
sudo -u postgres psql
```
```sql
CREATE ROLE redmine LOGIN ENCRYPTED PASSWORD 'redmine_password' NOINHERIT;
CREATE DATABASE redmine WITH ENCODING='UTF8' OWNER=redmine;
\q
```

#### 3. Descargar Redmine
```bash
git clone --branch 6.0-stable --depth 1 https://github.com/redmine/redmine.git /opt/redmine
cd /opt/redmine
```

#### 4. Configurar y migrar
```bash
cp config/database.yml.example config/database.yml
# Editar config/database.yml con los datos de conexión
bundle config set --local without 'development test'
bundle install
bundle exec rake generate_secret_token
RAILS_ENV=production bundle exec rake db:migrate
RAILS_ENV=production REDMINE_LANG=es bundle exec rake redmine:load_default_data
```

#### 5. Iniciar
```bash
bundle exec rails server -e production -b 0.0.0.0
```

---

## Acceso inicial

- **URL:** http://localhost:3000
- **Usuario:** admin
- **Contraseña:** admin

## Post-instalación

1. Cambiar la contraseña del administrador inmediatamente
2. Configurar el correo electrónico en `config/configuration.yml`
3. Crear proyectos y usuarios desde la interfaz web
4. Para producción, configurar con Puma + Nginx/IIS como proxy reverso

## Referencia

- Repositorio oficial: https://github.com/redmine/redmine
- Documentación: https://www.redmine.org/guide
