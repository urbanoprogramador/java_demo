.PHONY: up build build-pw copy deploy restart logs shell clean

DC=docker-compose -f docker-compose.dev.yml

up:
	$(DC) up -d maven app

# Build exploded into the Docker volume (/build-output/target).
# Use 'build-pw' in PowerShell if docker-compose eats -D args.
build:
	$(DC) run --rm builder -DskipTests -Dproject.build.directory=/build-output/target package war:exploded

# PowerShell-safe variant (put -- before maven args)
build-pw:
	$(DC) run --rm builder -- -DskipTests -Dproject.build.directory=/build-output/target package war:exploded

# If you used the sleeping maven container to build, copy workspace/target -> build-output
copy:
	docker exec -it jsf-maven bash -c "mkdir -p /build-output/target && cp -a /workspace/target/* /build-output/target/ || true && ls -la /build-output/target"

# Copy (if needed) and restart Tomcat to force reload
deploy: copy
	docker restart jsf-dev

restart:
	docker restart jsf-dev

logs:
	docker logs -f --tail 200 jsf-dev

# Shell into the sleeping maven container
shell:
	docker exec -it jsf-maven bash

# Stop and remove containers (does not remove volumes by default)
clean:
	$(DC) down