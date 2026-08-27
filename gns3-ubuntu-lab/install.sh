#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="${GNS3_LAB_IMAGE:-ndp/ubuntu-network-tools:24.04}"
TEMPLATE_NAME="${GNS3_LAB_TEMPLATE:-Ubuntu GNS3 Lab}"
START_COMMAND="/usr/local/sbin/gns3-lab-shell"

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

for command_name in docker curl jq awk; do
    command -v "$command_name" >/dev/null 2>&1 \
        || die "Required command not found: $command_name"
done

docker info >/dev/null 2>&1 \
    || die "Docker is unavailable. Start Docker and ensure $(id -un) can use it."

printf 'Building %s ...\n' "$IMAGE_NAME"
docker build --tag "$IMAGE_NAME" "$SCRIPT_DIR"

CONFIG_FILE="${GNS3_SERVER_CONFIG:-}"
if [[ -z "$CONFIG_FILE" ]]; then
    shopt -s nullglob
    config_candidates=("$HOME"/.config/GNS3/*/gns3_server.conf)
    shopt -u nullglob
    ((${#config_candidates[@]} > 0)) \
        || die "No GNS3 server configuration found. Start GNS3 once, then rerun this script."
    CONFIG_FILE="${config_candidates[${#config_candidates[@]}-1]}"
fi

[[ -r "$CONFIG_FILE" ]] || die "Cannot read GNS3 configuration: $CONFIG_FILE"

config_value() {
    awk -F' *= *' -v wanted="$1" '$1 == wanted {print $2; exit}' "$CONFIG_FILE"
}

API_HOST="$(config_value host)"
API_PORT="$(config_value port)"
API_PROTOCOL="$(config_value protocol)"
API_AUTH="$(config_value auth)"
API_USER="$(config_value user)"
API_PASSWORD="$(config_value password)"

[[ -n "$API_HOST" ]] || API_HOST="127.0.0.1"
[[ "$API_HOST" == "localhost" ]] && API_HOST="127.0.0.1"
[[ -n "$API_PORT" ]] || API_PORT="3080"
[[ -n "$API_PROTOCOL" ]] || API_PROTOCOL="http"
API_BASE="${API_PROTOCOL}://${API_HOST}:${API_PORT}/v2"

curl_args=(-fsS)
if [[ "${API_AUTH,,}" == "true" ]]; then
    [[ -n "$API_USER" && -n "$API_PASSWORD" ]] \
        || die "GNS3 authentication is enabled, but its credentials could not be read."
    curl_args+=(-u "${API_USER}:${API_PASSWORD}")
fi

curl "${curl_args[@]}" "$API_BASE/version" >/dev/null 2>&1 \
    || die "Cannot reach the GNS3 API at $API_BASE. Leave GNS3 running and rerun this script."

templates_json="$(curl "${curl_args[@]}" "$API_BASE/templates")"
template_id="$(jq -r --arg image "$IMAGE_NAME" --arg name "$TEMPLATE_NAME" \
    '[.[] | select(.template_type == "docker" and (.image == $image or .name == $name))][0].template_id // empty' \
    <<<"$templates_json")"

template_payload="$(jq -n \
    --arg name "$TEMPLATE_NAME" \
    --arg image "$IMAGE_NAME" \
    --arg command "$START_COMMAND" \
    '{name:$name, template_type:"docker", compute_id:"local", image:$image,
      adapters:1, category:"guest", console_type:"telnet",
      console_auto_start:false, console_http_port:80, console_http_path:"/",
      console_resolution:"1024x768", default_name_format:"UbuntuNet-{0}",
      start_command:$command, environment:"", extra_hosts:"",
      extra_volumes:["/home/student","/student-files"], custom_adapters:[],
      symbol:":/symbols/docker_guest.svg",
      usage:"Ubuntu 24.04 lab host with persistent network configuration and student files. Includes nano, vim, SSH/SCP, ifupdown, and network tools. Login: student / gns3; change the password with passwd."}')"

if [[ -n "$template_id" ]]; then
    printf 'Updating GNS3 template %s ...\n' "$template_id"
    result="$(curl "${curl_args[@]}" -X PUT -H 'Content-Type: application/json' \
        --data-binary "$template_payload" "$API_BASE/templates/$template_id")"
else
    printf 'Creating GNS3 template ...\n'
    result="$(curl "${curl_args[@]}" -X POST -H 'Content-Type: application/json' \
        --data-binary "$template_payload" "$API_BASE/templates")"
fi

jq -e --arg image "$IMAGE_NAME" \
    '.image == $image and .start_command == "/usr/local/sbin/gns3-lab-shell" and .extra_volumes == ["/home/student", "/student-files"]' \
    <<<"$result" >/dev/null \
    || die "GNS3 returned an unexpected template definition."

printf '\nInstallation complete.\n'
printf 'Template: %s\n' "$(jq -r '.name' <<<"$result")"
printf 'Image:    %s\n' "$IMAGE_NAME"
printf 'Login:    student / gns3 (change this initial password)\n'
printf 'Data:     /home/student and /student-files persist per node\n'
printf 'Network:  edit /etc/network/interfaces for persistent addressing\n'
