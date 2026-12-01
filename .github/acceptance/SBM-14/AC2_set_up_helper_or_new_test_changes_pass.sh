#!/usr/bin/env bash
# AC2 Set-up, helper or new-test changes pass. Card SBM-14. Each case changes only set-up, fields, helpers,
# imports, comments or whitespace, or adds tests, and must pass with no finding.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

e_before()       { sed -i 's/base = 1;/base = 0 + 1;/' "$J/CalcTest.java"; }
e_helper()       { sed -i 's/return 2 \* x;/return x + x;/' "$J/CalcTest.java"; }
e_field_import() { sed -i 's/^import org.junit.Before;$/import org.junit.Before;\nimport java.util.List;/; s/^    private int base;$/    private int base;\n    private List<String> names;/' "$J/CalcTest.java"; }
e_new_test()     { sed -i 's/^    public static class Inner {$/    @Test\n    public void addedLater() {\n        assertEquals(3, base + 2);\n    }\n\n    public static class Inner {/' "$J/CalcTest.java"; }
e_new_file()     { cat > "$J/NewTest.java" <<'EOF'
package com.example.fx;

import org.junit.Test;

public class NewTest {
    @Test
    public void brandNew() {
    }
}
EOF
}
e_cosmetic()     { sed -i 's/assertEquals(2, base + 1);/assertEquals(2,   base + 1);   \/\/ same check, reformatted/; s/^    @Test(timeout = 1000)$/    \/* @Test in a comment is not a test *\/\n    @Test(timeout = 1000)/' "$J/CalcTest.java"; }
e_scala_setup()  { sed -i 's/{ n = 3 }/{ n = 1 + 2 }/; s/'"'"'marker/'"'"'other/' "$S/AggTest.scala"; }
e_scala_new()    { sed -i 's/^}$/\n  @Test def addedLater(): Unit = assertEquals(1, 1)\n}/' "$S/AggTest.scala"; }
e_all()          { e_before; e_helper; e_field_import; e_new_test; e_new_file; e_cosmetic; e_scala_setup; e_scala_new; }

run_case before e_before;             expect AC2 "@Before set-up changed" pass
run_case helper e_helper;             expect AC2 "helper method changed" pass
run_case field-import e_field_import; expect AC2 "field and import added" pass
run_case new-test e_new_test;         expect AC2 "new test added to an existing class" pass
run_case new-file e_new_file;         expect AC2 "new test file added" pass
run_case cosmetic e_cosmetic;         expect AC2 "whitespace and comments only, an @Test inside a comment" pass
run_case scala-setup e_scala_setup;   expect AC2 "Scala @Before and a symbol literal changed" pass
run_case scala-new e_scala_new;       expect AC2 "new Scala test added at the class's end" pass
run_case all e_all;                   expect AC2 "all of the above in one pull request" pass
exit $fail
