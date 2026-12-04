#!/usr/bin/env bash
set -euo pipefail

OPTIONS_FILE="/data/options.json"
export NIGHTLIGHT_STATE_DIR="/data/nightlight"
mkdir -p "${NIGHTLIGHT_STATE_DIR}"

export RTSP_URL="$(jq -r '.rtsp_url // empty' "${OPTIONS_FILE}")"
export CRIB_ROI="$(jq -r '.crib_roi // "0.10,0.05,0.90,0.95"' "${OPTIONS_FILE}")"
export CHILD_NAME="$(jq -r '.child_name // empty' "${OPTIONS_FILE}")"
export MQTT_TOPIC_PREFIX="$(jq -r '.mqtt_topic_prefix // "home/baby/sleep"' "${OPTIONS_FILE}")"
RESP_ENABLED_BOOL="$(jq -r 'if .resp_enabled == false then "0" else "1" end' "${OPTIONS_FILE}")"
export RESP_ENABLED="${RESP_ENABLED_BOOL}"

export WEB_HOST="0.0.0.0"
export WEB_PORT="8848"

# Auto-discover Mosquitto MQTT from Home Assistant Supervisor if available
if [ -n "${SUPERVISOR_TOKEN:-}" ]; then
    MQTT_JSON="$(curl -sf -H "Authorization: Bearer ${SUPERVISOR_TOKEN}" http://supervisor/services/mqtt || true)"
    if [ -n "${MQTT_JSON}" ] && [ "$(echo "${MQTT_JSON}" | jq -r '.result // empty')" = "ok" ]; then
        export MQTT_BROKER="$(echo "${MQTT_JSON}" | jq -r '.data.host // empty')"
        export MQTT_PORT="$(echo "${MQTT_JSON}" | jq -r '.data.port // 1883')"
        export MQTT_USER="$(echo "${MQTT_JSON}" | jq -r '.data.username // empty')"
        export MQTT_PASSWORD="$(echo "${MQTT_JSON}" | jq -r '.data.password // empty')"
        echo "[nightlight] Auto-configured MQTT broker: ${MQTT_BROKER}:${MQTT_PORT}"
    fi
fi

if [ -z "${RTSP_URL}" ]; then
    echo "[nightlight] ERROR: rtsp_url is empty. Configure it in the add-on Configuration tab."
    exit 1
fi

echo "[nightlight] Starting web UI on :${WEB_PORT} and tracker for ${RTSP_URL} (ROI=${CRIB_ROI})..."
python3 -m nightlight.web &
WEB_PID=$!

python3 -m nightlight.tracker &
TRACKER_PID=$!

cleanup() {
    kill "${TRACKER_PID}" "${WEB_PID}" 2>/dev/null || true
    wait || true
}
trap cleanup SIGTERM SIGINT

wait -n "${WEB_PID}" "${TRACKER_PID}"
cleanup
exit 1
