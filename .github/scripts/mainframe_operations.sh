#!/bin/sh
# mainframe_operations.sh - runs on the mainframe (z/OS UNIX)
# The user ID comes from the workflow as the first parameter.
ZOWE_USERNAME=$1
READY=""
FAILED=0

# Find Java
JAVA_HOME=/usr/lpp/java/J8.0_64
[ -d "$JAVA_HOME" ] || JAVA_HOME=$(ls -d /usr/lpp/java/J*_64 2>/dev/null | head -1)
export JAVA_HOME
export PATH=$PATH:$JAVA_HOME/bin
if ! java -version; then
  echo "ERROR: Java not found. Content of /usr/lpp/java:"
  ls /usr/lpp/java
  exit 1
fi

cd cobolcheck || exit 1
echo "Changed to $(pwd)"
chmod +x cobolcheck scripts/linux_gnucobol_run_tests

# Copy a file into a library. Wait and try again if the library is in use.
copy_file() {
  try=1
  while [ $try -le 6 ]; do
    if cp "$1" "//'$2'"; then
      echo "Copied $1 to $2"
      return 0
    fi
    echo "Library is in use (try $try of 6), waiting 10 seconds"
    sleep 10
    try=$((try + 1))
  done
  echo "ERROR: copy to $2 failed"
  FAILED=1
  return 1
}

# Build the test program and copy it. The job is started later.
build_test() {
  program=$1
  echo "===== $program ====="

  if [ ! -f "src/main/cobol/$program.CBL" ]; then
    echo "$program.CBL is not there yet (comes in a later lab), skipped"
    return
  fi

  # Move the old result away, so it is never used for the wrong program
  [ -f "CC##99.CBL" ] && mv -f "CC##99.CBL" "CC##99.OLD"

  # The NullPointerException after "Successfully generated" is normal on z/OS
  ./cobolcheck -p "$program"

  if [ ! -f "CC##99.CBL" ]; then
    echo "ERROR: CC##99.CBL was not created for $program"
    FAILED=1
    return
  fi

  copy_file "CC##99.CBL" "${ZOWE_USERNAME}.CBL($program)" || return
  copy_file "$program.JCL" "${ZOWE_USERNAME}.JCL($program)" || return
  READY="$READY $program"
}

# 1. Build and copy all programs first
for name in NUMBERS EMPPAY DEPTPAY; do
  build_test "$name"
done

# 2. Then start the jobs. A running job blocks the library for new copies.
echo "===== JOBS ====="
for name in $READY; do
  submit "$name.JCL"
  echo "Submitted job $name.JCL"
done

echo "Mainframe operations completed"
exit $FAILED
