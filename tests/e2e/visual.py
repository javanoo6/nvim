"""Check native Kitty rendering and X11 keyboard delivery in a disposable editor."""

import asyncio
import base64
import contextlib
import ctypes
import json
import os
import shutil
import subprocess

from mcp.client import ClientSession
from mcp.client.stdio import StdioServerParameters, stdio_client

from harness import Audit


class KittyAudit(Audit):
    def _launch_editor(self, args, env):
        self.display_file = self.base / "display"
        env = {**env, "LIBGL_ALWAYS_SOFTWARE": "1"}
        command = [
                "xvfb-run", "-a", "-f", str(self.base / "xauthority"),
                "-s", "-screen 0 1280x900x24 -nolisten tcp",
                "sh", "-c", 'printf "%s\n" "$DISPLAY" "$XAUTHORITY" > "$1"; shift; exec "$@"',
                "kitty-audit", str(self.display_file),
                "kitty", "--config", "NONE", "--title", "nvim-visual-audit",
                "-o", "linux_display_server=x11", "-o", "initial_window_width=1100",
                "-o", "initial_window_height=750", "-o", "remember_window_size=no",
                *args,
        ]
        with (self.base / "terminal.log").open("wb") as log:
            self.proc = subprocess.Popen(
                    command, cwd=self.project, env=env, stdin=subprocess.DEVNULL,
                    stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
            )

    def find_window(self):
        display, authority = self.display_file.read_text().splitlines()
        self.x11_env = {**os.environ, "DISPLAY": display, "XAUTHORITY": authority}
        self.window = self.x11("xdotool", "search", "--onlyvisible", "--name", "^nvim-visual-audit$")
        self.x11("xdotool", "windowfocus", "--sync", self.window)

    def x11(self, *args):
        return subprocess.run(args, env=self.x11_env, check=True, capture_output=True, text=True, timeout=10).stdout.strip()

    def screenshot(self, name):
        path = self.base / f"{name}.png"
        self.x11("import", "-window", self.window, str(path))
        return path


@contextlib.contextmanager
def keyboard(audit):
    # XTest sends keycodes through XKB and Kitty. Resolve the physical positions
    # in US layout once and reuse the same codes after switching to ЙЦУКЕН.
    audit.x11("setxkbmap", "-layout", "us")
    x11 = ctypes.CDLL("libX11.so.6")
    xtest = ctypes.CDLL("libXtst.so.6")
    display_type = ctypes.c_void_p
    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XOpenDisplay.restype = display_type
    x11.XCloseDisplay.argtypes = [display_type]
    x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
    x11.XStringToKeysym.restype = ctypes.c_ulong
    x11.XKeysymToKeycode.argtypes = [display_type, ctypes.c_ulong]
    x11.XKeysymToKeycode.restype = ctypes.c_ubyte
    x11.XSync.argtypes = [display_type, ctypes.c_int]
    xtest.XTestFakeKeyEvent.argtypes = [display_type, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
    previous_authority = os.environ.get("XAUTHORITY")
    os.environ["XAUTHORITY"] = audit.x11_env["XAUTHORITY"]
    try:
        display = x11.XOpenDisplay(audit.x11_env["DISPLAY"].encode())
    finally:
        if previous_authority is None:
            del os.environ["XAUTHORITY"]
        else:
            os.environ["XAUTHORITY"] = previous_authority
    assert display, "Could not open the private X11 display"
    try:
        keys = {
                key: x11.XKeysymToKeycode(display, x11.XStringToKeysym(key.encode()))
                for key in ("Alt_L", "Control_L", "Shift_L", "a", "c", "s", "h")
        }
        assert all(keys.values()), f"Missing physical keycode: {keys}"

        def press(*chord):
            events = [(key, 1) for key in chord] + [(key, 0) for key in reversed(chord)]
            for key, down in events:
                assert xtest.XTestFakeKeyEvent(display, keys[key], down, 0), "XTest key delivery failed"
            x11.XSync(display, 0)

        yield press
    finally:
        x11.XCloseDisplay(display)


async def matching_pixels(browser, path, color, tolerance=0):
    png = base64.b64encode(path.read_bytes()).decode()
    args = json.dumps([png, color, tolerance])
    result = await browser.call_tool("browser_evaluate", {"function": """async () => {
        const [png, color, tolerance] = ARGS;
        const image = new Image();
        image.src = 'data:image/png;base64,' + png;
        await image.decode();
        const canvas = document.createElement('canvas');
        canvas.width = image.width;
        canvas.height = image.height;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(image, 0, 0);
        const { data } = ctx.getImageData(0, 0, image.width, image.height);
        let matches = 0;
        for (let i = 0; i < data.length; i += 4) {
            if (color.every((value, channel) => Math.abs(data[i + channel] - value) <= tolerance))
                matches++;
        }
        return { matches, fraction: matches / (image.width * image.height) };
    }""".replace("ARGS", args)}, read_timeout_seconds=30)
    output = "\n".join(item.text for item in result.content if item.type == "text")
    if result.is_error or "### Result\n" not in output:
        raise AssertionError(f"Playwright MCP failed to analyze {path.name}: {output[:1200]}")
    return json.loads(output.split("### Result\n", 1)[1].split("\n###", 1)[0])


async def wait_for_pixels(audit, browser, name, color, predicate, tolerance=0, timeout=15):
    deadline = asyncio.get_running_loop().time() + timeout
    while True:
        result = await matching_pixels(browser, audit.screenshot(name), color, tolerance)
        if predicate(result):
            return
        if asyncio.get_running_loop().time() >= deadline:
            raise AssertionError(f"{name}: unexpected rendered pixel count for {color}: {result}")
        await asyncio.sleep(0.3)


async def themes(audit, browser):
    (audit.project / "theme.txt").write_text("TokyoNight visual fixture\n")
    await audit.reset("theme.txt")
    await audit.cmd("colorscheme tokyonight-night")
    await wait_for_pixels(audit, browser, "theme-night", [26, 27, 38], lambda p: p["fraction"] > 0.6)
    await audit.cmd("Themery")
    await audit.raw("j")
    await audit.wait_for('vim.g.colors_name=="tokyonight-storm"')
    await audit.raw("<CR>")
    await wait_for_pixels(audit, browser, "theme-storm", [36, 40, 59], lambda p: p["fraction"] > 0.6)


async def mermaid(audit, browser):
    (audit.project / "diagram.md").write_text(
            "# Mermaid visual fixture\n\n"
            "```mermaid\nflowchart LR\n  A[Start] --> B[Finish]\n"
            "  style A fill:#e600a9,stroke:#e600a9\n"
            "  style B fill:#e600a9,stroke:#e600a9\n```\n"
    )
    await audit.reset("diagram.md")
    color = [230, 0, 169]
    visible = lambda p: p["matches"] > 400
    hidden = lambda p: p["matches"] == 0
    await wait_for_pixels(audit, browser, "mermaid-source", color, hidden, tolerance=8)
    await audit.keys(" mt")
    await audit.wait_for('vim.bo.filetype=="md-render"')
    await wait_for_pixels(audit, browser, "mermaid-preview", color, visible, tolerance=8, timeout=40)
    await audit.raw(":")
    await audit.wait_for('vim.api.nvim_get_mode().mode=="c"')
    await wait_for_pixels(audit, browser, "mermaid-command-line", color, hidden, tolerance=8)
    await audit.raw("<Esc>")
    await wait_for_pixels(audit, browser, "mermaid-restored", color, visible, tolerance=8)


async def modified_keys(audit):
    await audit.cmd('lua require("util.preferences").set("autosave",false)')
    first = audit.project / "first.txt"
    second = audit.project / "second.txt"
    first.write_text("first\n")
    second.write_text("second\n")
    await audit.reset(first.name)
    await audit.reset(second.name)
    with keyboard(audit) as press:
        for layout, letter in (("us", "a"), ("ru", "ф")):
            audit.x11("setxkbmap", "-layout", layout)
            await audit.reset(second.name)
            press("Shift_L", "h")
            await audit.wait_for('vim.fn.expand("%:t")=="first.txt"')
            await audit.cmd('call setline(1, "")')
            await audit.raw("i")
            press("a")
            await audit.wait_for("vim.fn.getline(1)==" + json.dumps(letter, ensure_ascii=False))
            await audit.raw("<Esc>")
            press("Control_L", "s")
            await audit.wait_for("not vim.bo.modified")
            assert first.read_text() == f"{letter}\n", f"{layout}: Ctrl+S did not write the file"
            press("Alt_L", "a")
            await audit.wait_for('vim.bo.buftype=="terminal" and vim.api.nvim_get_mode().mode=="t"')
            press("Alt_L", "c")
            await audit.wait_for('vim.fn.expand("%:t")=="first.txt" and vim.api.nvim_get_mode().mode=="n"')


async def main():
    commands = ("xvfb-run", "Xvfb", "xauth", "kitty", "xdotool", "setxkbmap", "import", "mmdc", "npx")
    missing = [command for command in commands if not shutil.which(command)]
    chrome = shutil.which("google-chrome") or shutil.which("chromium")
    if not chrome:
        missing.append("google-chrome or chromium")
    if missing:
        raise SystemExit("Visual E2E prerequisites missing: " + ", ".join(missing))

    audit = KittyAudit("visual")
    print(f"Evidence: {audit.base}", flush=True)
    playwright = StdioServerParameters(
            command="npx",
            args=["--offline", "--yes", "@playwright/mcp@0.0.86", "--headless", "--isolated",
                  "--executable-path", chrome],
    )
    async with audit, stdio_client(playwright) as streams, ClientSession(*streams) as browser:
        await browser.initialize()
        audit.find_window()
        await themes(audit, browser)
        print("PASS: TokyoNight Night and Storm colors rendered in Kitty", flush=True)
        await mermaid(audit, browser)
        print("PASS: Mermaid rendered, cleared on command-line entry, and returned on exit", flush=True)
        await modified_keys(audit)
        print("PASS: Shift, Control, and Alt keycodes worked in US and Russian XKB layouts", flush=True)


if __name__ == "__main__":
    asyncio.run(main())
