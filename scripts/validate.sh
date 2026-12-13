#!/bin/bash
set -e
curl --fail --retry 10 --retry-delay 3 http://localhost/ | grep -E 'BLUE V1|GREEN V2'
