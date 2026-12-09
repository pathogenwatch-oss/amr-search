#!/bin/sh

if [ -n "${TAXID:-}" ]; then
    set -- -s "$TAXID" "$@"
fi

exec java -jar /paarsnp/paarsnp.jar "$@"
