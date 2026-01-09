# Desarrollo: build y despliegue local con Docker (resumen)

Este documento resume los pasos que usamos para compilar el proyecto Maven dentro de un contenedor, colocar el artifact exploded en una carpeta compartida y montar ese artifact como `ROOT` en Tomcat para desarrollo local (Windows / WSL). Sigue cada comando uno por línea en PowerShell desde la raíz del repo.

## Requisitos
- Docker y Docker Compose instalados.
- PowerShell (o terminal compatible).
- Maven (opcional localmente — aquí usamos el contenedor `maven`).

## Pasos rápidos (desde cero)

1. Parar y eliminar contenedores, redes y volúmenes creados por compose:
```powershell
docker-compose -f docker-compose.dev.yml down -v
```

2. Eliminar contenedores residuales (si existen):
```powershell
docker rm -f jsf-dev jsf-maven || true
```

3. Restaurar el repositorio al último commit (descarta cambios no commitados):
```powershell
git reset --hard HEAD
```

4. Borrar y recrear la carpeta de salida build-output:
```powershell
Remove-Item -Recurse -Force .\build-output -ErrorAction SilentlyContinue
New-Item -ItemType Directory .\build-output
```

5. Asegurar que `docker-compose.dev.yml` monta el exploded artifact como ROOT (ejemplo recomendado):
```yaml
# (ejemplo resumido)
services:
  builder:
    image: maven:3.6.3-jdk-8
    command: ["-DskipTests","package","war:exploded"]
    volumes:
      - ./:/workspace:cached
      - ./build-output:/build-output

  app:
    image: tomcat:8.5-jre8
    ports:
      - "8090:8080"
    volumes:
      - ./build-output/target/jsf-jpa-primefaces:/usr/local/tomcat/webapps/ROOT:cached
      - ./build-output:/build-output:ro
    command: ["catalina.sh","run"]
```
(Coloca la versión completa en `docker-compose.dev.yml`.)

6. Levantar servicios básicos (maven y tomcat) en background:
```powershell
docker-compose -f docker-compose.dev.yml up -d maven app
```

7. Construir dentro del contenedor builder y copiar el exploded artifact a `./build-output` (un solo comando):
```powershell
docker-compose -f docker-compose.dev.yml run --rm -v "$($pwd.Path)\build-output:/build-output" --entrypoint "/bin/sh" builder -c "mvn -DskipTests package war:exploded && mkdir -p /build-output/target && cp -a /workspace/target/. /build-output/target/"
```

8. Comprobar en el host que el artifact exploded existe:
```powershell
dir .\build-output\target
dir .\build-output\target\jsf-jpa-primefaces
```

9. Reiniciar Tomcat para que monte el artifact como ROOT (si corresponde):
```powershell
docker-compose -f docker-compose.dev.yml restart app
```

10. Ver logs de Tomcat y comprobar despliegue:
```powershell
docker-compose -f docker-compose.dev.yml logs --tail=200 app
```

11. Verificar dentro del contenedor que ROOT contiene páginas y dependencias:
```powershell
docker-compose -f docker-compose.dev.yml exec app ls -la /usr/local/tomcat/webapps/ROOT
docker-compose -f docker-compose.dev.yml exec app ls -la /usr/local/tomcat/webapps/ROOT/WEB-INF/lib
```

12. Probar en el contenedor y en el host:
```powershell
docker-compose -f docker-compose.dev.yml exec app curl -I http://localhost:8080/index.xhtml
curl -I http://localhost:8090/index.xhtml
```

## Restaurar archivos borrados por accidente
Si ves `git status` con archivos `deleted`:

- Restaurar del último commit:
```powershell
git restore src/main/webapp
# o si tu Git no soporta 'restore'
git checkout -- src/main/webapp
```

- (Alternativa) copiar desde el exploded artifact generado:
```powershell
Copy-Item -Recurse -Force .\build-output\target\jsf-jpa-primefaces\* .\src\main\webapp\
```

## Nota importante — por qué surgió el 404
Montar `./src/main/webapp` como `/usr/local/tomcat/webapps/ROOT` puede ocultar o sobrescribir archivos locales cuando se realizan operaciones dentro del contenedor. En Windows/WSL esto puede llevar a que páginas `.xhtml` desaparezcan del working tree local (aparición como `deleted` en `git status`) o a que Tomcat tenga `WEB-INF` sin archivos web (404). Para desarrollo, montar el artifact exploded (`./build-output/target/<artifact>`) en `/usr/local/tomcat/webapps/ROOT` es más fiable.

## Comandos útiles para guardar cambios
```powershell
git add -A
git commit -m "Restore webapp files; mount exploded artifact as ROOT in docker-compose for reliable dev deploy"
git push
```

## Consejos finales
- Haz commits frecuentes antes de manipular ficheros con contenedores.
- Automatiza build+deploy con un script (PowerShell) que ejecute mvn y copie a `build-output` antes de reiniciar Tomcat.
- Si prefieres, despliega el WAR directamente en Tomcat para pruebas rápidas:
```powershell
docker cp .\target\jsf-jpa-primefaces.war jsf-dev:/usr/local/tomcat/webapps/ROOT.war
docker-compose -f docker-compose.dev.yml restart app
```

Si quieres, añadimos este fragmento al README principal del repo o creo un archivo `docs/DEVELOPMENT.md` con pasos ampliados. ¿Lo guardo en `README.md` o en `docs/DEVELOPMENT.md`?  