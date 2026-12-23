#!/bin/bash
# 무료 Apple 계정으로 설치한 아이폰 앱은 7일 뒤 열리지 않는다. 그 전에 다시 설치한다.
#
#   tool/ios_reinstall.sh            3일 이하로 남았을 때만, 지난번과 같은 버전을 다시 설치한다(자동 실행용)
#   tool/ios_reinstall.sh --force    남은 기간과 상관없이 같은 버전을 다시 설치한다
#   tool/ios_reinstall.sh --latest   지금 커밋된 최신 버전을 설치한다
#   tool/ios_reinstall.sh --setup    맥이 3시간마다 자동으로 확인하게 한다. 프로젝트를 옮기면 다시 실행한다
#   tool/ios_reinstall.sh --remove   자동 확인을 끈다
#
# 아이폰의 UDID는 .ios-reinstall/device에 한 줄로 적는다(iOS 17 이상, git에 올리지 않는다).
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export LANG=ko_KR.UTF-8

bundle=com.chaerui.famo
root=$(cd "$(dirname "$0")/.." && pwd)
state=$root/.ios-reinstall
source_dir=$state/source
label=$bundle.ios-reinstall
plist=$HOME/Library/LaunchAgents/$label.plist
profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mode=${1:-auto}
mkdir -p "$state"

say() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }

case $mode in
  auto | --force | --latest) ;;
  --setup)
    mkdir -p "$(dirname "$plist")"
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    rm -f "$plist"
    plutil -create xml1 "$plist"
    plutil -insert Label -string "$label" "$plist"
    plutil -insert ProgramArguments -json '["/bin/bash"]' "$plist"
    plutil -insert ProgramArguments.1 -string "$root/tool/ios_reinstall.sh" "$plist"
    plutil -insert StartInterval -integer 10800 "$plist"
    plutil -insert StandardOutPath -string "$state/log.txt" "$plist"
    plutil -insert StandardErrorPath -string "$state/log.txt" "$plist"
    launchctl bootstrap "gui/$(id -u)" "$plist"
    say "3시간마다 확인하도록 등록했습니다"
    exit
    ;;
  --remove)
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    rm -f "$plist"
    say "자동 확인을 껐습니다"
    exit
    ;;
  *)
    echo "모르는 옵션: $mode" >&2
    exit 2
    ;;
esac

# 남은 시간(시간 단위). 설치한 적이 없으면 0.
hours_left=0
if [ -f "$state/expires" ]; then
  hours_left=$((($(cat "$state/expires") - $(date +%s)) / 3600))
fi
if [ "$mode" = auto ] && [ "$hours_left" -gt 72 ]; then exit; fi

# 자동 실행이 실패하면 하루 넘게 남았을 때는 조용히 다음을 기다리고, 급하면 알린다.
fail() {
  say "실패: $* (남은 시간 ${hours_left}시간)"
  if [ "$mode" = auto ] && [ "$hours_left" -le 48 ]; then
    osascript -e 'on run a' -e 'display notification (item 1 of a) with title "famo 아이폰 재설치"' -e 'end run' \
      "$* ${hours_left}시간 뒤 앱이 열리지 않아요." || true
  fi
  exit 1
}

# 두 번 겹쳐 돌지 않게 한다. 남은 잠금은 그 프로세스가 없으면 무시한다.
if [ -f "$state/pid" ] && kill -0 "$(cat "$state/pid")" 2>/dev/null; then
  say "이미 실행 중입니다"
  exit
fi
echo $$ > "$state/pid"
kept=$(mktemp -d "$state/profiles.XXXXXX")
finish() {
  # 새 설치 허가를 받지 못했으면 쓰던 것을 되돌린다.
  find "$kept" -name '*.mobileprovision' -exec mv -n {} "$profiles/" \; 2>/dev/null || true
  rm -rf "$kept" "$state/pid"
}
trap finish EXIT

[ -s "$state/device" ] || fail ".ios-reinstall/device에 아이폰 UDID가 없습니다."
[ -f "$root/.env.json" ] || fail ".env.json이 없습니다."
device=$(tr -d '[:space:]' < "$state/device")

# 빌드는 오래 걸리므로 아이폰이 닿는지 먼저 본다.
xcrun devicectl device info details --device "$device" --timeout 40 --json-output "$state/device.json" > /dev/null 2>&1 ||
  fail "아이폰을 찾지 못했습니다. 같은 와이파이에 있는지 확인해 주세요."
tunnel=$(plutil -extract result.connectionProperties.transportType raw "$state/device.json" 2>/dev/null || echo 모름)
say "아이폰 연결: $tunnel"

# 개발 중인 파일이 섞이지 않게 커밋된 코드만 따로 꺼내 빌드한다.
if [ "$mode" = --latest ] || [ ! -s "$state/commit" ]; then
  commit=$(git -C "$root" rev-parse HEAD)
else
  commit=$(cat "$state/commit")
fi
git -C "$root" worktree prune
if [ -e "$source_dir/.git" ]; then
  git -C "$source_dir" checkout --quiet --force --detach "$commit" || fail "코드를 꺼내지 못했습니다."
else
  git -C "$root" worktree add --quiet --detach "$source_dir" "$commit" || fail "코드를 꺼내지 못했습니다."
fi

# 저장된 설치 허가가 있으면 Xcode가 그대로 다시 써서 기한이 늘지 않는다. 잠시 치워 새로 받게 한다.
for file in "$profiles"/*.mobileprovision; do
  [ -e "$file" ] || continue
  id=$(security cms -D -i "$file" 2>/dev/null | plutil -extract Entitlements.application-identifier raw - 2>/dev/null || true)
  case $id in *."$bundle") mv "$file" "$kept/" ;; esac
done

say "빌드 시작: $(git -C "$root" log -1 --format='%h %s' "$commit")"
(cd "$source_dir" && flutter build ios --release --dart-define-from-file="$root/.env.json") > "$state/build.txt" 2>&1 ||
  fail "빌드하지 못했습니다. .ios-reinstall/build.txt를 확인해 주세요."
app=$source_dir/build/ios/iphoneos/Runner.app
security cms -D -i "$app/embedded.mobileprovision" > "$kept/new.plist" 2>/dev/null
grep -q "$device" "$kept/new.plist" || fail "이 아이폰이 설치 허가에 없습니다. 케이블로 연결해 한 번 설치해 주세요."
expires=$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$(plutil -extract ExpirationDate raw "$kept/new.plist")" +%s)
rm -f "$kept"/*.mobileprovision

xcrun devicectl device install app --device "$device" --timeout 180 "$app" > "$state/install.txt" 2>&1 ||
  fail "설치하지 못했습니다. 아이폰 잠금을 풀어 주세요."
echo "$expires" > "$state/expires"
echo "$commit" > "$state/commit"
say "설치했습니다. $(date -r "$expires" '+%m월 %d일 %H:%M')까지 쓸 수 있습니다"
