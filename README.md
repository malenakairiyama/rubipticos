# Rubípticos
 
Sitio para jugar, resolver y administrar **crípticos** (acertijos de palabras en castellano), con puntaje, rachas, tabla de posiciones y un panel de administración que sincroniza el catálogo desde una API JSON.
 
Trabajo Final Integrador 2026 · Taller de Tecnologías de Producción de Software – Ruby.
 
## Grupo 4
 
- Sofia Garehichi 
- Tomás Curcio 
- Malena Kairiyama 
 
## Stack
 
- Ruby 3.3 (la versión exacta está en `.ruby-version`) y Rails 8.1
- SQLite
- Hotwire (Turbo y Stimulus), sin frameworks JS externos
- Bootstrap 5.3 compilado, servido con Propshaft. No hace falta Node (D13)
- Zona horaria `America/Argentina/Buenos_Aires`

## Requisitos
 
- **Linux o macOS:** Ruby 3.3, Bundler, SQLite 3 y Git.
- **Windows:** usar **WSL 2 con Ubuntu**

Para verificar lo instalado:
 
```bash
ruby -v
bundle -v
sqlite3 --version
```
 
## Cómo arrancar la app en local
 
```bash
git clone https://github.com/malenakairiyama/rubipticos.git
cd rubipticos
bin/setup
```
 
`bin/setup` instala las gemas, crea la base, corre las migraciones y carga los seeds. Al terminar, levanta el servidor.
 
Las veces siguientes alcanza con:
 
```bash
bin/dev
```
 
Abrir http://localhost:3000.
 
## Credenciales de prueba
 
Los seeds crean un administrador para probar el panel:
 
| Campo | Valor |
|---|---|
| Email | `admin@test.com` |
| Contraseña | `admin123` |
 
- Login: http://localhost:3000/session/new
- Panel: http://localhost:3000/admin

El sitio público no usa credenciales: el jugador entra en `/elegir-nombre` y queda identificado con una cookie.

## Comandos útiles
 
| Para | Comando |
|---|---|
| Levantar el servidor | `bin/dev` |
| Consola de Rails | `bin/rails console` |
| Correr los tests | `bin/rails test` |
| Revisar estilo | `bin/rubocop` |
| Análisis de seguridad | `bin/brakeman --no-pager` |
| Vulnerabilidades en gemas | `bin/bundler-audit` |
| Reiniciar la base desde cero | `bin/rails db:reset` |
| Volver a cargar los seeds | `bin/rails db:seed` |