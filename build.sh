#!/usr/bin/env bash

set -euo pipefail

default_image_base=pathogensurveillance/amrsearch
image_base=$default_image_base
push=false

usage() {
  printf 'Usage: %s [--image-base REPOSITORY] [--push]\n' "$0"
  printf '  --image-base REPOSITORY  Image repository without a tag (default: %s)\n' "$default_image_base"
  printf '  --push                   Publish the images after all builds succeed\n'
}

while (( $# > 0 )); do
  case "$1" in
    --image-base)
      if [[ -z ${2:-} || $2 == -* ]]; then
        printf '%s\n' '--image-base requires an image repository.' >&2
        usage >&2
        exit 1
      fi
      image_base=$2
      shift 2
      ;;
    --push)
      push=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

cd -- "$(dirname -- "$0")"

version_for_commit() {
  local repository=$1

  git -C "$repository" describe --exact-match --tags HEAD 2>/dev/null \
    || git -C "$repository" rev-parse --short HEAD
}

amrsearch_version=$(sed -n '/<artifactId>paarsnp<\/artifactId>/{n;s/.*<version>\([^<]*\)<\/version>.*/\1/p;}' pom.xml)
amr_library_version=$(version_for_commit libraries)
full_image="${image_base}:${amrsearch_version}_${amr_library_version}"

build_image() {
  local image=$1
  shift

  docker build \
    --build-arg "AMR_LIBRARY_VERSION=${amr_library_version}" \
    --tag "$image" "$@" .
  echo "Built $image"
  images+=("$image")
}

images=()
build_image "$full_image"

for scheme in libraries/*.toml; do
  species_code=${scheme##*/}
  species_code=${species_code%.toml}
  if [[ $species_code =~ ^[0-9]+$ ]]; then
    build_image "${full_image}_${species_code}" --build-arg "SPECIES_CODE=${species_code}"
  fi
done

if "$push"; then
  for image in "${images[@]}"; do
    docker push "$image"
  done
fi
