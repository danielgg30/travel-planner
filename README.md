# Travel Planner IA

Planeador de viajes por México con Rails 8. La app propone tres opciones de viaje con itinerario y costo estimado usando **Gemini**; ya no usa IA local.

## Requisitos

- Ruby 3.3.5
- PostgreSQL
- Una API key de **Google AI Studio / Gemini**

No se necesita Node.

## Configuración local

```bash
cp .env.example .env
# Edita .env y coloca tu GEMINI_API_KEY
bin/setup
bin/dev
```

Abre `http://localhost:3000`.

Variables de IA:

| Variable | Obligatoria | Valor por defecto |
|---|---|---|
| `GEMINI_API_KEY` | Sí | — |
| `GEMINI_MODEL` | No | `gemini-3.5-flash-lite` |

La app usa Gemini en todos los entornos; no hay proveedor local de respaldo. Si falta `GEMINI_API_KEY`, la app arranca pero el job de IA fallará y mostrará el error en la conversación.

## Heroku

La API key se configura como config var; no se guarda en el repositorio.

```bash
heroku config:set GEMINI_API_KEY="tu-api-key" GEMINI_MODEL="gemini-3.5-flash-lite"
heroku config:set RAILS_MASTER_KEY="contenido-de-config/master.key"
heroku config:set RAILS_SERVE_STATIC_FILES=enabled RAILS_LOG_TO_STDOUT=enabled
```

La app usa Solid Cache, Solid Queue y Solid Cable con conexiones separadas. En Heroku configura las URLs de esas conexiones (pueden apuntar a la misma base de datos de Heroku):

```bash
DB_URL=$(heroku config:get DATABASE_URL)
heroku config:set CACHE_DATABASE_URL="$DB_URL" QUEUE_DATABASE_URL="$DB_URL" CABLE_DATABASE_URL="$DB_URL"
```

`DATABASE_URL` la proporciona Heroku Postgres. También necesitas `RAILS_MASTER_KEY` (el contenido de `config/master.key` en tu entorno local).

El [Procfile](Procfile) ejecuta `db:prepare` en el release y arranca Solid Queue dentro de Puma, para que los jobs de IA se procesen en el dyno web:

```text
release: bin/rails db:prepare
web: SOLID_QUEUE_IN_PUMA=true bundle exec puma -C config/puma.rb
```

Si usas una dyno worker separada en lugar de Solid Queue dentro de Puma, ejecuta `bin/jobs` allí y ajusta el `Procfile`.

Si despliegas con el stack de contenedores de Heroku (Dockerfile) en lugar de buildpack, el `Procfile` no se usa: configura `SOLID_QUEUE_IN_PUMA=true` como config var para que los jobs de IA corran dentro de Puma.

Después de configurar las variables:

```bash
heroku run bin/rails db:prepare
heroku open
```

## Pruebas

La suite no llama a Gemini: los tests de IA usan stubs.

```bash
bin/rails test
```

## Assets y diseño

Las imágenes optimizadas están en `app/assets/images/`, las fuentes en `app/assets/fonts/` y Font Awesome se sirve localmente. La app tiene modo claro/oscuro con switch persistente y una página de créditos en `/creditos`.
