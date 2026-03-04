# =============================================================================
# Script de instalación de Redmine en Windows con PostgreSQL
# =============================================================================
# Uso: Ejecutar PowerShell como Administrador y correr:
#   Set-ExecutionPolicy Bypass -Scope Process -Force
#   .\install_redmine_windows.ps1
# =============================================================================

param(
    [string]$RedmineVersion = "6.0-stable",
    [string]$InstallDir = "C:\Redmine",
    [string]$DbName = "redmine",
    [string]$DbUser = "redmine",
    [string]$DbPass = "redmine_password",
    [string]$DbHost = "127.0.0.1",
    [int]$DbPort = 5432,
    [string]$PgAdminPass = ""
)

$ErrorActionPreference = "Stop"

# --- Funciones auxiliares ---

function Write-Step {
    param([string]$Step, [string]$Message)
    Write-Host ""
    Write-Host "[$Step] $Message" -ForegroundColor Cyan
    Write-Host ("-" * 50) -ForegroundColor DarkGray
}

function Test-Command {
    param([string]$Command)
    return [bool](Get-Command $Command -ErrorAction SilentlyContinue)
}

function Install-WithChoco {
    param([string]$Package, [string]$DisplayName)
    if (-not (Test-Command "choco")) {
        Write-Host "  Instalando Chocolatey..." -ForegroundColor Yellow
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        # Recargar PATH
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                     [System.Environment]::GetEnvironmentVariable("Path", "User")
    }
    Write-Host "  Instalando $DisplayName con Chocolatey..." -ForegroundColor Yellow
    choco install $Package -y --no-progress
    # Recargar PATH despues de instalar
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                 [System.Environment]::GetEnvironmentVariable("Path", "User")
}

# --- Verificar privilegios de administrador ---

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)
if (-not $isAdmin) {
    Write-Host "ERROR: Este script requiere privilegios de Administrador." -ForegroundColor Red
    Write-Host "Haz clic derecho en PowerShell y selecciona 'Ejecutar como administrador'." -ForegroundColor Yellow
    exit 1
}

Write-Host "=============================================" -ForegroundColor Green
Write-Host " Instalacion de Redmine - Windows + PostgreSQL" -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green

# =============================================================================
# PASO 1: Verificar e instalar Ruby
# =============================================================================
Write-Step "1/8" "Verificando Ruby..."

if (Test-Command "ruby") {
    $rubyVer = ruby -e "puts RUBY_VERSION"
    Write-Host "  Ruby encontrado: $rubyVer" -ForegroundColor Green
} else {
    Write-Host "  Ruby no encontrado. Instalando..." -ForegroundColor Yellow
    Install-WithChoco "ruby" "Ruby"

    if (-not (Test-Command "ruby")) {
        Write-Host "ERROR: No se pudo instalar Ruby automaticamente." -ForegroundColor Red
        Write-Host "Descarga Ruby manualmente desde: https://rubyinstaller.org/downloads/" -ForegroundColor Yellow
        Write-Host "Selecciona 'Ruby+Devkit 3.3.x (x64)' e instala con MSYS2." -ForegroundColor Yellow
        exit 1
    }
    $rubyVer = ruby -e "puts RUBY_VERSION"
    Write-Host "  Ruby instalado: $rubyVer" -ForegroundColor Green
}

# =============================================================================
# PASO 2: Verificar e instalar PostgreSQL
# =============================================================================
Write-Step "2/8" "Verificando PostgreSQL..."

if (Test-Command "psql") {
    $pgVer = psql --version
    Write-Host "  PostgreSQL encontrado: $pgVer" -ForegroundColor Green
} else {
    Write-Host "  PostgreSQL no encontrado. Instalando..." -ForegroundColor Yellow
    Install-WithChoco "postgresql16" "PostgreSQL 16"

    if (-not (Test-Command "psql")) {
        Write-Host "ERROR: No se pudo instalar PostgreSQL automaticamente." -ForegroundColor Red
        Write-Host "Descarga desde: https://www.postgresql.org/download/windows/" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "  PostgreSQL instalado correctamente." -ForegroundColor Green
}

# =============================================================================
# PASO 3: Verificar e instalar Git
# =============================================================================
Write-Step "3/8" "Verificando Git..."

if (Test-Command "git") {
    Write-Host "  Git encontrado." -ForegroundColor Green
} else {
    Install-WithChoco "git" "Git"
}

# =============================================================================
# PASO 4: Verificar e instalar ImageMagick
# =============================================================================
Write-Step "4/8" "Verificando ImageMagick..."

if (Test-Command "magick") {
    Write-Host "  ImageMagick encontrado." -ForegroundColor Green
} else {
    Write-Host "  ImageMagick no encontrado. Instalando..." -ForegroundColor Yellow
    Install-WithChoco "imagemagick" "ImageMagick"
}

# =============================================================================
# PASO 5: Crear base de datos
# =============================================================================
Write-Step "5/8" "Configurando base de datos PostgreSQL..."

# Solicitar contraseña del usuario postgres si no fue proporcionada
if ([string]::IsNullOrEmpty($PgAdminPass)) {
    Write-Host ""
    Write-Host "  Se necesita la contrasena del usuario 'postgres' de PostgreSQL." -ForegroundColor Yellow
    Write-Host "  (Es la que configuraste al instalar PostgreSQL)" -ForegroundColor DarkGray
    $securePass = Read-Host "  Contrasena de postgres" -AsSecureString
    $PgAdminPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePass)
    )
    if ([string]::IsNullOrEmpty($PgAdminPass)) {
        Write-Host "ERROR: La contrasena no puede estar vacia." -ForegroundColor Red
        exit 1
    }
}

$env:PGPASSWORD = $PgAdminPass

# Verificar si el rol ya existe
$roleExists = & psql -h $DbHost -p $DbPort -U postgres -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DbUser'" 2>$null
if ($roleExists -ne "1") {
    Write-Host "  Creando rol '$DbUser'..."
    & psql -h $DbHost -p $DbPort -U postgres -c "CREATE ROLE $DbUser LOGIN ENCRYPTED PASSWORD '$DbPass' NOINHERIT VALID UNTIL 'infinity';"
} else {
    Write-Host "  Rol '$DbUser' ya existe." -ForegroundColor DarkGray
}

# Verificar si la base de datos ya existe
$dbExists = & psql -h $DbHost -p $DbPort -U postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DbName'" 2>$null
if ($dbExists -ne "1") {
    Write-Host "  Creando base de datos '$DbName'..."
    & psql -h $DbHost -p $DbPort -U postgres -c "CREATE DATABASE $DbName WITH ENCODING='UTF8' OWNER=$DbUser;"
} else {
    Write-Host "  Base de datos '$DbName' ya existe." -ForegroundColor DarkGray
}

$env:PGPASSWORD = $null
Write-Host "  Base de datos lista." -ForegroundColor Green

# =============================================================================
# PASO 6: Descargar Redmine
# =============================================================================
Write-Step "6/8" "Descargando Redmine..."

if (Test-Path $InstallDir) {
    Write-Host "  Directorio $InstallDir ya existe. Saltando descarga." -ForegroundColor DarkGray
} else {
    git clone --branch $RedmineVersion --depth 1 https://github.com/redmine/redmine.git $InstallDir
    Write-Host "  Redmine descargado en $InstallDir" -ForegroundColor Green
}

# =============================================================================
# PASO 7: Configurar y preparar Redmine
# =============================================================================
Write-Step "7/8" "Configurando Redmine..."

Set-Location $InstallDir

# Crear database.yml
$dbConfig = @"
production:
  adapter: postgresql
  database: $DbName
  host: $DbHost
  port: $DbPort
  username: $DbUser
  password: "$DbPass"
  encoding: utf8
"@
$dbConfig | Out-File -FilePath "config\database.yml" -Encoding utf8

Write-Host "  database.yml creado." -ForegroundColor Green

# Instalar gemas
Write-Host "  Instalando dependencias Ruby (bundle install)..."
bundle config set --local without "development test"
bundle install --quiet

# Generar token secreto
Write-Host "  Generando token secreto..."
bundle exec rake generate_secret_token

# Migrar base de datos
Write-Host "  Migrando base de datos..."
$env:RAILS_ENV = "production"
bundle exec rake db:migrate

# Cargar datos por defecto en espanol
Write-Host "  Cargando datos por defecto (espanol)..."
$env:REDMINE_LANG = "es"
bundle exec rake redmine:load_default_data

$env:RAILS_ENV = $null
$env:REDMINE_LANG = $null

# =============================================================================
# PASO 8: Crear directorios necesarios
# =============================================================================
Write-Step "8/8" "Creando directorios..."

$dirs = @("tmp", "tmp\pdf", "public\assets", "files", "log")
foreach ($dir in $dirs) {
    $fullPath = Join-Path $InstallDir $dir
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
    }
}

# --- Crear script de inicio rapido ---
$startScript = @"
@echo off
echo Iniciando Redmine...
echo Acceder en: http://localhost:3000
echo Usuario: admin / Contrasena: admin
echo.
echo Presiona Ctrl+C para detener el servidor.
echo.
cd /d $InstallDir
set RAILS_ENV=production
bundle exec rails server -b 0.0.0.0
"@
$startScript | Out-File -FilePath "$InstallDir\iniciar_redmine.bat" -Encoding ascii

Write-Host ""
Write-Host "=============================================" -ForegroundColor Green
Write-Host " Instalacion completada exitosamente!" -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green
Write-Host ""
Write-Host " Directorio: $InstallDir" -ForegroundColor White
Write-Host ""
Write-Host " Para iniciar Redmine:" -ForegroundColor White
Write-Host "   Opcion 1: Doble clic en $InstallDir\iniciar_redmine.bat" -ForegroundColor Yellow
Write-Host "   Opcion 2: Ejecutar en PowerShell:" -ForegroundColor Yellow
Write-Host "             cd $InstallDir" -ForegroundColor Yellow
Write-Host '             $env:RAILS_ENV = "production"' -ForegroundColor Yellow
Write-Host "             bundle exec rails server -b 0.0.0.0" -ForegroundColor Yellow
Write-Host ""
Write-Host " Acceder en: http://localhost:3000" -ForegroundColor Cyan
Write-Host " Usuario:    admin" -ForegroundColor Cyan
Write-Host " Contrasena: admin" -ForegroundColor Cyan
Write-Host ""
Write-Host " IMPORTANTE: Cambiar la contrasena de admin" -ForegroundColor Red
Write-Host "             en el primer inicio de sesion." -ForegroundColor Red
Write-Host "=============================================" -ForegroundColor Green
