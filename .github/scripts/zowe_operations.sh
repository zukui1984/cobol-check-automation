#!/bin/bash
# zowe_operations.sh - runs on GitHub, uploads COBOL Check to the mainframe
set -e

USER_LOWER=$(echo "$ZOWE_USERNAME" | tr '[:upper:]' '[:lower:]')
HOME_DIR="/z/$USER_LOWER"
TARGET="$HOME_DIR/cobolcheck"

# Test the login once. Stop here if it fails, so the user ID is not locked.
if ! zowe zos-files list uss-files "$HOME_DIR" > /dev/null; then
  echo "ERROR: login failed. Check the secrets ZOWE_USERNAME and ZOWE_PASSWORD."
  exit 1
fi
echo "Login OK"

# Create the folder if it does not exist
if zowe zos-files list uss-files "$TARGET" > /dev/null 2>&1; then
  echo "Directory already exists."
else
  echo "Directory does not exist. Creating it..."
  zowe zos-files create uss-directory "$TARGET"
fi

# Upload the files. The .jar is a Java program, so it must stay binary.
zowe zos-files upload dir-to-uss "./cobol-check" "$TARGET" --recursive --binary-files "cobol-check-0.2.16.jar"

echo "Verifying upload:"
zowe zos-files list uss-files "$TARGET"
