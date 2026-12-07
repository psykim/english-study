#!/usr/bin/env bash
# 영어 공부 확인용 인스턴스: 켜기·점검·끄기.
# 8765 는 다른 쓰임이 있어 8775 에 따로 띄운다. 이 스크립트가 띄운 것만 끈다.
#   verify.sh launch   # 띄우고 준비될 때까지 기다림, 증거 폴더 경로 출력
#   verify.sh doctor   # 읽기 전용 점검: 이 인스턴스를 몰아도 되는가
#   verify.sh stop     # 띄운 것만 끔. 증거 폴더는 남김
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
PORT="${VERIFY_PORT:-8775}"
URL="http://127.0.0.1:${PORT}/"
STATE="${ROOT}/.verify"
PIDFILE="${STATE}/server.pid"
RUNFILE="${STATE}/current-run"

port_pid() { lsof -nP -iTCP:"${PORT}" -sTCP:LISTEN -t 2>/dev/null | head -1; }

# $1 이 $2 이거나 $2 의 자손인가
descends_from() {
  local p="$1"
  while [ -n "$p" ] && [ "$p" -gt 1 ]; do
    [ "$p" = "$2" ] && return 0
    p="$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')"
  done
  return 1
}

doctor() {
  local ok=1 pid want
  pid="$(port_pid || true)"
  want="$( [ -f "$PIDFILE" ] && cat "$PIDFILE" || echo '')"
  echo "포트 ${PORT}: ${pid:-비어 있음}"
  if [ -z "$pid" ]; then echo "✗ 서버 없음 — verify.sh launch 먼저"; ok=0; fi
  if [ -n "$pid" ] && [ -z "$want" ]; then echo "✗ 이 스크립트가 띄운 기록이 없음 — 남의 서버일 수 있어 몰지 않는다"; ok=0; fi
  if [ -n "$pid" ] && [ -n "$want" ] && ! descends_from "$pid" "$want"; then
    echo "✗ 포트 주인(${pid})이 이 스크립트가 띄운 프로세스(${want})가 아님 — 몰지 않는다"; ok=0
  fi
  if curl -fsS --max-time 5 "$URL" 2>/dev/null | grep -q 'id="channels"'; then echo "✓ 페이지에 채널 줄(#channels)이 있음"; else echo "✗ 페이지가 채널 줄을 내지 않음"; ok=0; fi
  local nch
  if nch="$(curl -fsS --max-time 5 "${URL}data/videos.json" 2>/dev/null | python3 -I -c 'import json,sys; print(len(json.load(sys.stdin)["channels"]))' 2>/dev/null)"; then
    echo "✓ data/videos.json 해석됨(채널 ${nch}개)"
  else echo "✗ data/videos.json 을 받거나 해석하지 못함"; ok=0; fi
  echo "커밋: $(git -C "$ROOT" rev-parse --short HEAD) $(git -C "$ROOT" status --porcelain | grep -q . && echo '(작업 트리 변경 있음)' || echo '(깨끗함)')"
  echo "주의: 브라우저에서 *.supabase.co 를 막은 뒤 연다 — 막지 않으면 운영 진도 DB에 새 줄을 쓴다 (SKILL.md 3절)"
  [ -f "$RUNFILE" ] && echo "증거 폴더: $(cat "$RUNFILE")"
  [ "$ok" = 1 ] && echo "판정: 몰아도 됨" || { echo "판정: 몰지 않음"; return 1; }
}

launch() {
  mkdir -p "$STATE"
  if [ -n "$(port_pid || true)" ]; then echo "포트 ${PORT} 이 이미 쓰이는 중 — 먼저 doctor/stop 으로 확인"; exit 1; fi
  local run="${STATE}/runs/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$run"
  echo "$run" > "$RUNFILE"
  ( cd "$ROOT" && nohup python3 -m http.server "$PORT" --bind 127.0.0.1 > "${run}/server.log" 2>&1 < /dev/null & echo $! > "$PIDFILE" )
  for _ in $(seq 1 40); do
    if curl -fsS --max-time 2 "$URL" 2>/dev/null | grep -q 'id="channels"'; then
      echo "준비됨: ${URL}"; echo "증거 폴더: ${run}"; return 0
    fi
    sleep 0.25
  done
  echo "✗ 10초 안에 준비되지 않음 — ${run}/server.log 확인"; stop; exit 1
}

stop() {
  if [ -f "$PIDFILE" ]; then
    local pid; pid="$(cat "$PIDFILE")"
    pkill -TERM -P "$pid" 2>/dev/null || true
    kill -TERM "$pid" 2>/dev/null || true
    for _ in $(seq 1 20); do [ -z "$(port_pid || true)" ] && break; sleep 0.25; done
    rm -f "${PIDFILE:?}"
  fi
  [ -f "$RUNFILE" ] && echo "끔. 증거는 남김: $(cat "$RUNFILE")"
  [ -n "$(port_pid || true)" ] && { echo "⚠ 포트 ${PORT} 에 아직 프로세스가 있음 — 이 스크립트가 띄운 것이 아니면 손대지 않는다"; return 1; } || true
}

case "${1:-}" in
  launch) launch ;;
  doctor) doctor ;;
  stop) stop ;;
  *) echo "쓰는 법: verify.sh launch | doctor | stop"; exit 2 ;;
esac
