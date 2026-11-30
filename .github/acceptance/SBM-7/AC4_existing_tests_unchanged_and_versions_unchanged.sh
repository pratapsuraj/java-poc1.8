#!/usr/bin/env bash
# AC4 existing tests unchanged and pass, new tests pass, Java 8 and EMR 5.36 versions unchanged.
# Card SBM-7. This script checks the part the pipeline's other jobs do not:
#  - the root pom.xml keeps Java 8 and the EMR 5.36 versions (Spark 2.4.8, HBase 1.4.13, Hadoop 2.10.1, Scala 2.11.12).
# "Existing tests pass" is the pipeline's java job; "new tests pass" is AC1 to AC3 in the same run.
# The file-level "no existing test file changed" check was dropped by a person's decision on card SBM-13
# (SBM-Q25, as on SBM-6), whose criteria change the set-up of five existing test files. Until card SBM-14
# lands its own check, review guards the steps and assertions of every existing test method.
# The base argument is still accepted, so the pipeline's call is unchanged.
set -u
fail=0

expect() {
  local prop="$1" want="$2" got
  got="$(sed -n "s:.*<$prop>\(.*\)</$prop>.*:\1:p" pom.xml | head -1)"
  if [ "$got" != "$want" ]; then
    echo "FAIL AC4 pom.xml $prop is '$got', expected '$want'"; fail=1
  fi
}
expect java.version 1.8
expect spark.version 2.4.8
expect hbase.version 1.4.13
expect hadoop.version 2.10.1
expect scala.version 2.11.12
expect scala.binary.version 2.11

[ $fail -eq 0 ] && echo "ok   AC4 Java 8 and EMR 5.36 versions unchanged"
exit $fail
