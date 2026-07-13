# SymmetricDS - Sync bidireccional Supabase <-> Neon

## Estructura del repo

```
drp-symmetricds/
  Dockerfile
  engines/
    principal-node.properties   <- conexion a Supabase
    secundario-node.properties  <- conexion a Neon
  sql/
    setup_sync_config.sql       <- config de sincronizacion (correr 1 vez)
```

## 1. Antes de subir el repo: completa los placeholders

En `engines/principal-node.properties`:
- `TU_HOST_DIRECTO_SUPABASE` -> host de conexion DIRECTA de Supabase (no el pooler). Dashboard -> Project Settings -> Database -> Connection string -> "Direct connection".
- `TU_PASSWORD_SUPABASE` -> tu password real
- `TU_APP_RENDER` -> el nombre que le vas a dar a tu servicio en Render (aparece 2 veces en este archivo)

En `engines/secundario-node.properties`:
- `TU_HOST_NEON`, `TU_USUARIO_NEON`, `TU_PASSWORD_NEON` -> los da el dashboard de Neon (Connection Details -> usa la conexion directa, no pooled)
- `TU_APP_RENDER` -> mismo nombre que arriba (aparece 2 veces)

**IMPORTANTE:** no subas este repo a un lugar publico con las contraseñas reales adentro. Si vas a usar GitHub, hazlo privado, o mejor: deja los placeholders en el repo y ajusta las contraseñas reales como variables de entorno en Render, referenciandolas desde los `.properties` con `${VARIABLE}` si quieres mas seguridad (opcional para una demo).

## 2. Subir a un repositorio

```
git init
git add .
git commit -m "Setup SymmetricDS sync Supabase-Neon"
git remote add origin TU_REPO
git push -u origin main
```

## 3. Desplegar en Render

1. Render -> New -> Web Service
2. Conecta tu repositorio
3. Runtime: **Docker** (Render detecta el Dockerfile solo)
4. Plan: Free
5. Deploy

Cuando termine el primer deploy, Render te da la URL publica (algo como `https://drp-symmetricds.onrender.com`). **Si no coincide con lo que pusiste en los `.properties`, actualiza ambos archivos con la URL real y vuelve a desplegar** (los `sync.url`/`registration.url` deben apuntar exactamente a esa URL).

## 4. Verificar que arrancó bien

En el dashboard de Render, pestaña "Logs". Busca líneas mencionando `principal-node` y `secundario-node` iniciando, y que no haya errores de conexión a las bases.

## 5. Correr la configuración de sincronización (una sola vez)

Desde tu PC, con `psql` o con un contenedor Docker temporal (como hicimos antes con `pg_dump`):

```
docker run --rm -v "%cd%\sql:/sql" -e PGPASSWORD=TU_PASSWORD_SUPABASE postgres:17 psql -h TU_HOST_DIRECTO_SUPABASE -U postgres -d postgres -f /sql/setup_sync_config.sql
```

(ajusta la ruta si corres esto desde otro lugar que no sea la carpeta `drp-symmetricds`)

## 6. Probar la sincronización

1. Inserta un registro de prueba directo en Supabase.
2. Espera unos segundos (SymmetricDS sincroniza casi en tiempo real, no cada 15 min como el script anterior).
3. Verifica en Neon (con `psql` o su editor SQL en el dashboard) que el registro llegó.
4. Prueba también en sentido contrario: inserta en Neon, verifica que aparece en Supabase.

## 7. "Encender solo para la demo"

Como pediste: no necesitas dejarlo corriendo todo el tiempo. Render free "duerme" el servicio tras ~15 min sin trafico HTTP. Para reactivarlo antes de tu sustentación, simplemente entra a la URL del servicio en el navegador (o haz clic en "Manual Deploy" -> "Restart" en el dashboard de Render) unos minutos antes de mostrar la demo, y espera a que el log confirme que ambos engines están arriba.

## Nota importante sobre esto

Esta es una configuración inicial funcional, pero SymmetricDS tiene muchas piezas moviéndose (registro de nodos, triggers, conflictos). Es muy probable que la primera vez que lo despliegues aparezcan errores que no anticipamos aquí (igual que nos pasó con versiones de Postgres, rutas, etc. en los pasos anteriores). Cuando eso pase, comparte el log completo y lo resolvemos juntos paso a paso.