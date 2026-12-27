#!/bin/sh
# mainframe_operations.sh - runs on the mainframe (z/OS UNIX)
# The user ID comes from the workflow as the first parameter.
ZOWE_USERNAME=$1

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

run_cobolcheck() {
  program=$1
  echo "===== $program ====="

  if [ ! -f "src/main/cobol/$program.CBL" ]; then
    echo "$program.CBL is not there yet (comes in a later lab), skipped"
    return
  fi

  # Move the old result away, so it is never used for the wrong program
  [ -f "CC##99.CBL" ] && mv -f "CC##99.CBL" "CC##99.OLD"

  # Build the test program. CC##99.CBL is the real file name, do not change it.
  ./cobolcheck -p "$program"

  if [ ! -f "CC##99.CBL" ]; then
    echo "ERROR: CC##99.CBL was not created for $program"
    return
  fi

  if cp "CC##99.CBL" "//'${ZOWE_USERNAME}.CBL($program)'"; then
    echo "Copied test program to CBL($program)"
  else
    echo "ERROR: copy to CBL($program) failed"
    return
  fi

  if [ ! -f "$program.JCL" ]; then
    echo "$program.JCL not found"
    return
  fi

  if cp "$program.JCL" "//'${ZOWE_USERNAME}.JCL($program)'"; then
    echo "Copied $program.JCL to JCL($program)"
    submit "$program.JCL"
    echo "Submitted job $program.JCL"
  else
    echo "ERROR: copy to JCL($program) failed"
  fi
}

for name in NUMBERS EMPPAY DEPTPAY; do
  run_cobolcheck "$name"
done

echo "Mainframe operations completed"
