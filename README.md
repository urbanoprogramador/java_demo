```markdown
# Desarrollo con Docker — instrucciones para levantar desde cero

Este README explica cómo levantar el entorno de desarrollo (Maven + Tomcat) usando docker-compose con volúmenes declarados en `docker-compose.dev.yml`. Incluye instrucciones tanto para Bash (Linux / WSL / macOS) como para PowerShell (Windows).

Requisitos
- Docker y Docker Compose instalados.
- Estar en la raíz del proyecto (donde están `docker-compose.dev.yml` y `dev.ps1`/Makefile si existen).

Resumen del flujo
- `maven` (contenedor "durmiendo") permite entrar y ejecutar maven manualmente.
- `builder` (contenedor one-shot) ejecuta `mvn` y escribe el exploded WAR en el volumen `build-output`.
- `app` (Tomcat) monta `src/main/webapp` para edición en caliente y, si existe un exploded WAR en `build-output`, copia `WEB-INF/lib` y `WEB-INF/classes` al `webapps/ROOT/WEB-INF` antes de arrancar.

Comandos — paso a paso

A. Bash / WSL / macOS (ejecutar uno a uno)
1) Levantar servicios (maven dormido + Tomcat):
   docker-compose -f docker-compose.dev.yml up -d maven app

2) Generar exploded WAR (escribe en build-output):
   docker-compose -f docker-compose.dev.yml run --rm builder -DskipTests -Dproject.build.directory=/build-output/target package war:exploded

3) (Opcional) Si compilaste dentro de `jsf-maven`, copia el resultado al volumen:
   docker exec -it jsf-maven bash -c "mkdir -p /build-output/target && cp -a /workspace/target/* /build-output/target/ || true && ls -la /build-output/target"

4) Reiniciar Tomcat para forzar deploy:
   docker restart jsf-dev

5) Ver logs en vivo:
   docker logs -f --tail 200 jsf-dev

B. PowerShell (Windows) — usa `--` antes de los `-D`
1) Levantar:
   docker-compose -f docker-compose.dev.yml up -d maven app

2) Generar exploded WAR:
   docker-compose -f docker-compose.dev.yml run --rm builder -- -DskipTests -Dproject.build.directory=/build-output/target package war:exploded

3) (Opcional) Copiar target si compilaste en el contenedor:
   docker exec jsf-maven bash -c "mkdir -p /build-output/target && cp -a /workspace/target/* /build-output/target/ || true && ls -la /build-output/target"

4) Reiniciar Tomcat:
   docker restart jsf-dev

5) Ver logs:
   docker logs -f --tail 200 jsf-dev

Comandos útiles adicionales
- Entrar al contenedor maven:
  docker exec -it jsf-maven bash

  Dentro:
    cd /workspace
    mvn -DskipTests -Dproject.build.directory=/build-output/target package war:exploded
    exit

- Parar y bajar contenedores:
  docker-compose -f docker-compose.dev.yml down

- Eliminar volúmenes (pérdida de cache/build):
  docker volume rm build-output maven-repo

Notas y troubleshooting
- Si en PowerShell recibes "Unknown lifecycle phase -DskipTests", significa que PowerShell/docke­r-compose interpreta `-D` como suyo. Usa la variante con `--` (ver arriba) o compila dentro del contenedor maven.
- Si `WEB-INF/lib` sigue vacío en Tomcat después del build: ejecuta el paso de copia (si compilas en el contenedor) y reinicia Tomcat.
- Si quieres que Tomcat use directamente el exploded en `build-output` sin copiar, se puede ajustar el compose para montar `build-output` dentro de `webapps/ROOT` — avísame si prefieres esa estrategia.

Flujo rápido recomendado
1) docker-compose -f docker-compose.dev.yml up -d maven app
2) (Bash) docker-compose -f docker-compose.dev.yml run --rm builder -DskipTests -Dproject.build.directory=/build-output/target package war:exploded
   (PowerShell) docker-compose -f docker-compose.dev.yml run --rm builder -- -DskipTests -Dproject.build.directory=/build-output/target package war:exploded
3) docker restart jsf-dev
4) docker logs -f --tail 200 jsf-dev

¿Prefieres que te genere un script PowerShell (`dev.ps1`) con estas funciones para ejecutar `Up`, `Build`, `Deploy`, `Logs` como comandos? Si sí, lo preparo y te lo muestro para que lo pegues en la raíz.
```