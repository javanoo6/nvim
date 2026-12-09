# Java Test Workflow

IntelliJ resolves project import, test compilation, JDK, and classpaths. `util.neotest_intellij`
keeps Neotest's UI and uses neotest-java only for discovery and test-file detection.
Selected test files are saved first. The bridge asks the server
(`intellij.jvm.resolveTestLaunch`) for IntelliJ's own runner, then starts it through the
`intellij_jvm` DAP adapter on the plain JVM; the server builds the module first, and a build
failure fails the run with the build output. The runner's TeamCity service messages are parsed
with the plugin's own parser and mapped onto Neotest positions. No JUnit Console jar or
`:NeotestJava setup` is needed.

| Keys                                                      | Action                                 |
|-----------------------------------------------------------|----------------------------------------|
| `<leader>tr` / `<leader>tt` / `<leader>tp` / `<leader>tT` | Run nearest / file / package / all     |
| `<leader>td` / `<leader>tf` / `<leader>tP` / `<leader>tD` | Debug those selections                 |
| `<leader>tF`                                              | Rerun failed tests in the active scope |
| `<leader>tq`                                              | Run file methods sequentially          |
| `<leader>to` / `<leader>tO`                               | Show output / toggle output panel      |
| `<leader>ts`                                              | Toggle summary                         |

Debug selections use the owning workspace's IntelliJ JVM adapter and panel.
They close the test summary and never auto-open it; `<leader>ts` opens it manually.
The summary updates as IntelliJ reports individual test completions. Parameterized cases
update their shared method row as they finish, and any failing case makes the method fail.
Failure messages, expected/actual values and the failing source line reach Neotest.

The bridge has been checked with conventional Maven/Gradle `src/test` layouts
and JUnit 5. Custom source sets, TestNG,
dynamic/inherited tests, and multi-module reactor behavior require separate
validation. Discovery IDs do not distinguish same-name overloaded methods;
signature selection uses the first matching method.

See [Java workflow](java-workflow.md) for workspace actions and
[debugging](java-debugging.md) for breakpoint and panel controls.
