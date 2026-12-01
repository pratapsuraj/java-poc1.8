#!/usr/bin/env bash
# AC1 A pull request that changes, removes or ignores an existing Java or Scala test, however annotated,
# fails the pipeline naming each. Card SBM-14. One case per way a test can be changed, removed or ignored;
# each must fail and name the test as package.Class#method.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
C=com.example.fx.CalcTest
A=com.example.fx.AggTest

e_java_assert()   { sed -i 's/assertEquals(2, base + 1)/assertEquals(3, base + 1)/' "$J/CalcTest.java"; }
e_java_timeout()  { sed -i 's/@Test(timeout = 1000)/@Test(timeout = 5)/' "$J/CalcTest.java"; }
e_qualified_body(){ sed -i 's/assertEquals(1, base);/assertEquals(1, base + 0);/' "$J/CalcTest.java"; }
e_nested()        { sed -i 's/assertEquals(1, 1)/assertEquals(2, 2)/' "$J/CalcTest.java"; }
e_ignore_above()  { sed -i 's/^    @Test(timeout = 1000)$/    @org.junit.Ignore\n    @Test(timeout = 1000)/' "$J/CalcTest.java"; }
e_ignore_inline() { sed -i 's/^    @org.junit.Test$/    @org.junit.Ignore @org.junit.Test/' "$J/CalcTest.java"; }
e_test_removed()  { sed -i '0,/^    @Test$/{/^    @Test$/d}' "$J/CalcTest.java"; }
e_method_deleted(){ sed -i '/^    @Test(timeout = 1000)$/,/^    }$/d' "$J/CalcTest.java"; }
e_file_deleted()  { git rm -q "$J/OtherTest.java"; }
e_class_ignored() { sed -i 's/^public class CalcTest {$/@org.junit.Ignore\npublic class CalcTest {/' "$J/CalcTest.java"; }
e_scala_oneline() { sed -i 's/def oneLine(): Unit = assertEquals(3, n)/def oneLine(): Unit = assertEquals(4, n)/' "$S/AggTest.scala"; }
e_scala_braced()  { sed -i '/def braced/,/^  }$/s/assertEquals(3, n)/assertEquals(4, n)/' "$S/AggTest.scala"; }
e_scala_last()    { sed -i 's/assertEquals("x", "x")/assertEquals("x", "y")/' "$S/AggTest.scala"; }
e_scala_ignore()  { sed -i 's/@Test def braced/@org.junit.Ignore @Test def braced/' "$S/AggTest.scala"; }
e_two_at_once()   { e_java_assert; e_scala_oneline; e_file_deleted; }

run_case java-assert e_java_assert;      expect AC1 "changed assertion in a Java test" fail "changed:$C#addsOne" "!$C#doubles"
run_case java-timeout e_java_timeout;    expect AC1 "changed @Test(timeout) attribute" fail "changed:$C#doubles" "!$C#addsOne"
run_case qualified e_qualified_body;     expect AC1 "changed body of an @org.junit.Test test" fail "changed:$C#qualified"
run_case nested e_nested;                expect AC1 "changed test in a nested class" fail "changed:$C\$Inner#innerWorks"
run_case ignore-above e_ignore_above;    expect AC1 "@Ignore added on the line above @Test" fail "ignored:$C#doubles"
run_case ignore-inline e_ignore_inline;  expect AC1 "@Ignore added on the same line as @org.junit.Test" fail "ignored:$C#qualified"
run_case test-removed e_test_removed;    expect AC1 "@Test taken off a method" fail "removed:$C#addsOne"
run_case method-deleted e_method_deleted; expect AC1 "test method deleted" fail "removed:$C#doubles"
run_case file-deleted e_file_deleted;    expect AC1 "test file deleted" fail "removed:com.example.fx.OtherTest#otherWorks"
run_case class-ignored e_class_ignored;  expect AC1 "@Ignore added on the class" fail "ignored:$C#addsOne" "ignored:$C#doubles" "ignored:$C#qualified"
run_case scala-oneline e_scala_oneline;  expect AC1 "changed one-line Scala test" fail "changed:$A#oneLine" "!$A#braced" "!$A#timed"
run_case scala-braced e_scala_braced;    expect AC1 "changed braced Scala test" fail "changed:$A#braced" "!$A#oneLine"
run_case scala-last e_scala_last;        expect AC1 "changed last one-line Scala test before the class's end" fail "changed:$A#timed"
run_case scala-ignore e_scala_ignore;    expect AC1 "@Ignore added to a Scala test" fail "ignored:$A#braced"
run_case three-at-once e_two_at_once;    expect AC1 "three findings in one pull request, each named" fail "changed:$C#addsOne" "changed:$A#oneLine" "removed:com.example.fx.OtherTest#otherWorks"
exit $fail
