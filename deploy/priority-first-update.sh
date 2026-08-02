#!/bin/sh
set -eu

app_dir=/opt/1panel/apps/sub2api/sub2api
service=sub2api
container=1Panel-sub2api
image=ghcr.io/zc12120/sub2api:priority-first
backup_root=/opt/1panel/backup/service-deploy/sub2api-priority-first-updates
health_timeout_seconds=120
update_started=0
update_succeeded=0

if [ "$(id -u)" -ne 0 ]; then
	echo "Run this command as root." >&2
	exit 1
fi

cd "$app_dir"
current_id="$(docker inspect "$container" --format '{{.Image}}')"

docker compose --env-file .env pull "$service"
next_id="$(docker image inspect "$image" --format '{{.Id}}')"
if [ "$current_id" = "$next_id" ]; then
	echo "Sub2API is already on the newest priority-first image."
	exit 0
fi

mkdir -p "$backup_root"
stamp="$(date -u '+%Y%m%dT%H%M%SZ')"
backup_dir="$(mktemp -d "$backup_root/$stamp.XXXXXX")"
cp docker-compose.yml "$backup_dir/docker-compose.yml"
rollback_image="local/sub2api:rollback-$stamp"
docker tag "$current_id" "$rollback_image"

rollback() {
	trap - EXIT
	echo "Health check failed; restoring $rollback_image." >&2
	docker tag "$rollback_image" "$image"
	docker compose --env-file .env up -d --no-deps --force-recreate "$service"
}

on_exit() {
	status=$?
	if [ "$update_started" -eq 1 ] && [ "$update_succeeded" -ne 1 ]; then
		rollback || true
	fi
	exit "$status"
}

trap on_exit EXIT

update_started=1
docker compose --env-file .env up -d --no-deps --force-recreate "$service"
deadline=$(( $(date +%s) + health_timeout_seconds ))
while [ "$(date +%s)" -lt "$deadline" ]; do
	health="$(docker inspect "$container" --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}')"
	if [ "$health" = "healthy" ] && curl -fsS --max-time 5 http://127.0.0.1:8080/health >/dev/null; then
		update_succeeded=1
		echo "Updated successfully to $next_id. Backup: $backup_dir"
		exit 0
	fi
	sleep 2
done

exit 1
