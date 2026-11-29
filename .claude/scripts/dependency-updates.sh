#!/usr/bin/env bash
# The update list for the /upgrade-deps session. Runs versions-maven-plugin
# (online) and prints one line per available update:
#   <artifact> <current> -> <available> [patch|minor|major|new JavaFX line]
# A ${name} line is a version property in the root pom.xml; dependencies and
# plugins that only repeat a property's update are not printed again.
# config/versions-rules.xml hides alpha, beta, RC, EA and milestone versions.
# The whole log is in target/dependency-updates.log.
set -u

cd "$(git rev-parse --show-toplevel)" || exit 1
log=target/dependency-updates.log
mkdir -p target

# Property updates come first, so dependency lines can be matched against them.
if ! ./mvnw -B -ntp -Dversions.outputLineWidth=200 \
  versions:display-property-updates \
  versions:display-dependency-updates \
  versions:display-plugin-updates >"$log" 2>&1; then
  grep -E '^\[ERROR\] [^ ]' "$log" | grep -vE 'Help [0-9]|-e switch|-X switch|-rf :'
  printf 'dependency-updates: Maven failed (full log: %s)\n' "$log"
  exit 1
fi

# patch, minor or major from the first differing segment; a JavaFX major is a
# new JavaFX line.
classify() {
  local name=$1 cur=$2 new=$3 a b
  IFS=.-+ read -r -a a <<<"$cur"
  IFS=.-+ read -r -a b <<<"$new"
  if [[ ${a[0]} != "${b[0]}" ]]; then
    case $name in
      '${javafx.version}' | org.openjfx:*) echo 'new JavaFX line' ;;
      *) echo major ;;
    esac
  elif [[ ${a[1]:-0} != "${b[1]:-0}" ]]; then
    echo minor
  else
    echo patch
  fi
}

update='^\[INFO\][[:space:]]+([^[:space:]]+)[[:space:]]+\.+[[:space:]]+([^[:space:]]+)[[:space:]]+->[[:space:]]+([^[:space:]]+)$'
declare -A printed=() by_property=()
note='' count=0
while IFS= read -r line; do
  line=${line%$'\r'}
  case $line in
    *'--- versions:'* | *'The following '*) note='' ;;&
    *'Require Maven '*' to use the following plugin updates'*)
      note=${line#*Require Maven }
      note=" (needs Maven ${note%% *})"
      continue
      ;;
  esac
  [[ $line =~ $update ]] || continue
  name=${BASH_REMATCH[1]} cur=${BASH_REMATCH[2]} new=${BASH_REMATCH[3]}
  if [[ $name == '${'* ]]; then
    by_property["$cur $new"]=1
  elif [[ -n ${by_property["$cur $new"]+x} ]]; then
    continue
  fi
  out="$name $cur -> $new [$(classify "$name" "$cur" "$new")]$note"
  [[ -n ${printed[$out]+x} ]] && continue
  printed[$out]=1
  count=$((count + 1))
  printf '%s\n' "$out"
done <"$log"

((count)) || echo 'No updates available.'
