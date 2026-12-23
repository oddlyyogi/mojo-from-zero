#!/usr/bin/env bash
# Run every test file. Any failure makes the whole check fail.
status=0
for file in test/test_*.mojo; do
    mojo run -I src "$file" || status=1
done
rm -f test_photo.ppm test_bad.ppm
exit $status
