# Java Debugging in Neovim

Open a Java source file in a Maven/Gradle project and check `:JavaInfo` for an
attached, ready IntelliJ client. Set breakpoints with `<leader>db`, then put the
cursor inside the class to launch.

Source breakpoints persist with the directory/branch session, including conditions,
hit conditions, and log messages. `<leader>Ss` saves them immediately; session
auto-save also captures them on exit and branch changes. Restarting Neovim or
restoring that branch recovers its saved set without launching a debugger.

| Key / command                              | Action                                      |
|--------------------------------------------|---------------------------------------------|
| `<leader>jr`                               | Run the class enclosing the cursor          |
| `<leader>jd`                               | Debug that class                            |
| `<leader>jc`                               | Stop the Java build/program                 |
| `<leader>jl`                               | Toggle build/program output                 |
| `<leader>dc`                               | Continue                                    |
| `<leader>di` / `<leader>dO` / `<leader>do` | Step into / over / out                      |
| `<leader>de`                               | Evaluate the source expression or selection |
| `<leader>du`                               | Toggle the shared DAP UI                    |
| `<leader>dU`                               | Keep the DAP UI open after exit             |
| `<leader>dt`                               | Terminate the current DAP session           |

Source is saved and the IntelliJ server compiles before launch. Build failure
blocks launch and opens output. Build, launch, and adapter requests use the
source workspace's IntelliJ client.

`nvim-dap-ui` is the shared debugger UI for Java, Go, Python, and other DAP
adapters (IntelliJ's own debug panel is disabled). Stack stays on the left;
bottom toggles between Locals/Watches and Console/REPL via `<Tab>` or
`<leader>dr`. In debug panes: `Enter` expands/selects, `e` evaluates, `w` adds a
watch, `dd` removes one, `q` closes the UI, and `?` toggles the key hints popup.
Locals clear on termination even with keep-open enabled; watches persist.

Launching a Spring main class uses a plain JVM, rather than `bootRun`,
`spring-boot:run`, or saved IDE run configurations. Launch selection uses the
class at the cursor and has no main-class picker. Remote attach is unavailable.

Java test debugging uses the same adapter (and IntelliJ's own test runner) through
[Neotest](java-test-workflow.md). See [Java workflow](java-workflow.md) for
workspace health, restart, and project setup.
