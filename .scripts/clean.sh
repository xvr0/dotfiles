#!/bin/bash

# 1. Set the target directory (defaults to ./unsorted if $1 is empty)
DEST="${1:-./unsorted}"

# 2. Create the directory if it doesn't exist
mkdir -p "$DEST"

# 3. Move only files (-maxdepth 1 keeps it to current dir, -type f ignores folders)
# We use a loop to safely handle filenames with spaces
find . -maxdepth 1 -type f | while read -r file; do
    mv "$file" "$DEST/"
done

echo "Done! Files moved to: $DEST"
