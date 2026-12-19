#!/bin/sh
words=$(cat "$FRAMEFOLIO_SITE_DIR"/docs/*.md 2>/dev/null | wc -w | tr -d ' ')
echo "framefolio hook [post_build]: total documentation words = $words"
