"""E2E regression scenarios for plugins added, consolidated, and removed in the config audit."""

import asyncio
import json


def equal(actual, expected, label):
    if actual != expected:
        raise AssertionError(f"{label}: expected {expected!r}; observed {actual!r}")


async def removed_plugins(audit):
    removed = [
            "dressing.nvim",
            "fidget.nvim",
            "indent-blankline.nvim",
            "nvim-notify",
            "toggleterm.nvim",
            "nvim-cmp",
            "cmp_luasnip",
            "cmp-nvim-lsp",
            "cmp-nvim-lsp-signature-help",
            "cmp-buffer",
            "cmp-path",
            "cmp-cmdline",
            "lspkind.nvim",
    ]
    inventory = await audit.lua(
            '(function() local out={} for name,p in pairs(require("lazy.core.config").plugins) '
            'do out[name]={loaded=p._.loaded~=nil,lazy=p.lazy==true,installed=vim.fn.isdirectory(p.dir)==1} end return out end)()'
    )
    still_present = [name for name in removed if name in inventory]
    assert not still_present, f"Removed plugins still configured in lazy.nvim: {still_present}"

    eager_specs = sorted(name for name, info in inventory.items() if not info["lazy"])
    assert len(eager_specs) <= 16, f"Too many eager plugin specs ({len(eager_specs)}): {eager_specs}"

    must_stay_lazy = [
            "nvim-dap",
            "neo-tree.nvim",
            "blink.cmp",
            "treesj",
            "overseer.nvim",
            "nvim-treesitter-context",
            "nvim-ts-autotag",
            "nvim-highlight-colors",
    ]
    loaded_too_early = [name for name in must_stay_lazy if inventory.get(name, {}).get("loaded")]
    assert not loaded_too_early, f"Lazy plugins loaded at idle startup: {loaded_too_early}"

    # Verify pruned neotest-java result_builder override is absent and upstream owns it.
    sources = await audit.lua(
            '(function() require("lazy").load({plugins={"neotest-java"}}); '
            'local out={} '
            'for _,m in ipairs({"file_checker","root_finder","result_builder"}) do '
            'local v=require("neotest-java.core."..m); '
            'local fn=type(v)=="function" and v or v.find_root; '
            'out[m]=debug.getinfo(fn,"S").source end return out end)()'
    )
    assert "/lua/neotest-java/core/file_checker.lua" in sources["file_checker"], f"Expected local file_checker: {sources}"
    assert "/lua/neotest-java/core/root_finder.lua" in sources["root_finder"], f"Expected local root_finder: {sources}"
    assert "/lazy/neotest-java/" in sources["result_builder"], f"Expected upstream result_builder: {sources}"


async def snacks_ui(audit):
    # 1. snacks.indent on indented Lua buffer vs excluded help buffer.
    (audit.project / "indent.lua").write_text("local function demo()\n  if true then\n    return 1\n  end\nend\n")
    await audit.reset("indent.lua")
    await audit.wait_for('require("snacks").indent.enabled == true')
    indent_ok = await audit.lua('require("snacks").config.indent.filter(0)')
    equal(indent_ok, True, "snacks.indent filter accepts normal Lua buffer")

    # 2. snacks.notifier + EN/RU dismiss (<leader>uN / <leader>гТ).
    for key, label in [(" uN", "English <leader>uN"), (" гТ", "Russian <leader>гТ")]:
        await audit.cmd('lua vim.notify("e2e snacks notify ' + label + '", vim.log.levels.INFO, { title = "Audit" })')
        await audit.wait_for(
                '(function() for _,w in ipairs(vim.api.nvim_list_wins()) do '
                'local b=vim.api.nvim_win_get_buf(w); '
                'if vim.bo[b].filetype=="snacks_notif" then return true end end return false end)()'
        )
        await audit.keys(key)
        await audit.wait_for(
                '(function() for _,w in ipairs(vim.api.nvim_list_wins()) do '
                'local b=vim.api.nvim_win_get_buf(w); '
                'if vim.bo[b].filetype=="snacks_notif" then return false end end return true end)()'
        )

    # 3. vim.ui.input -> snacks_input.
    await audit.cmd('lua _G.e2e_input=nil; vim.ui.input({prompt="E2E: ",default="abc"}, function(v) _G.e2e_input=v end)')
    await audit.wait_for('vim.bo.filetype=="snacks_input"')
    await audit.raw("def<CR>")
    await audit.wait_for("_G.e2e_input ~= nil")
    equal(await audit.lua("_G.e2e_input"), "abcdef", "snacks.input returns edited text")

    # 4. vim.ui.select -> snacks_picker (EN <C-j> and RU <C-о>).
    for nav_key, expected in [("<C-j>", "beta"), ("<C-о>", "beta")]:
        await audit.cmd(
                'lua _G.e2e_select=nil; vim.ui.select({"alpha","beta","gamma"},{prompt="Pick> "}, function(v) _G.e2e_select=v end)'
        )
        await audit.wait_for('vim.bo.filetype=="snacks_picker_input"')
        await audit.raw(nav_key)
        await audit.raw("<CR>")
        await audit.wait_for("_G.e2e_select ~= nil")
        equal(await audit.lua("_G.e2e_select"), expected, f"snacks.picker ui_select with {nav_key}")

    # 5. snacks.terminal persistence + float + EN/RU open/hide.
    await audit.keys("<A-a>")
    await audit.wait_for('vim.bo.filetype=="snacks_terminal"')
    term_info = await audit.lua(
            '{rel=vim.api.nvim_win_get_config(0).relative, num=vim.wo.number, rnum=vim.wo.relativenumber}'
    )
    assert term_info["rel"] != "", f"snacks.terminal should be floating: {term_info}"
    equal(term_info["num"], False, "snacks.terminal hides line numbers")
    equal(term_info["rnum"], False, "snacks.terminal hides relative numbers")
    await audit.raw("echo e2e_snacks_term_ok<CR>", delay=0.6)
    await audit.wait_for(
            '(function() for _,l in ipairs(vim.api.nvim_buf_get_lines(0,0,-1,false)) do '
            'if l:find("e2e_snacks_term_ok",1,true) then return true end end return false end)()',
            timeout=10,
    )
    await audit.raw("<A-c>")
    await audit.wait_for('vim.bo.filetype~="snacks_terminal"')
    # Reopen with Russian <A-ф> and verify persistent buffer retained output.
    await audit.keys("<A-ф>")
    await audit.wait_for('vim.bo.filetype=="snacks_terminal"')
    retained = await audit.lua(
            '(function() for _,l in ipairs(vim.api.nvim_buf_get_lines(0,0,-1,false)) do '
            'if l:find("e2e_snacks_term_ok",1,true) then return true end end return false end)()'
    )
    equal(retained, True, "snacks.terminal persists shell buffer across toggle")
    await audit.raw("<A-с>")
    await audit.wait_for('vim.bo.filetype~="snacks_terminal"')


async def blink_cmp(audit):
    await audit.cmd('lua require("util.preferences").set("autosave",false)')

    # 1. Buffer word completion + Rust fuzzy matcher + <C-n>/<CR>.
    (audit.project / "words.lua").write_text("local supercalifragilistic = 1\n\n")
    await audit.reset("words.lua")
    await audit.cmd("2")
    await audit.raw("isuperc", delay=0.5)
    await audit.wait_for('require("blink.cmp").is_visible()', timeout=8)
    await audit.raw("<C-n>", delay=0.2)
    await audit.wait_for('require("blink.cmp.completion.list").selected_item_idx ~= nil', timeout=5)
    await audit.raw("<CR>", delay=0.4)
    await audit.raw("<Esc>")
    line2 = await audit.lua("vim.api.nvim_buf_get_lines(0,1,2,false)[1]")
    equal(line2, "supercalifragilistic", "blink.cmp completes buffer word with <C-n><CR>")

    # Verify Rust fuzzy implementation is loaded (not Lua fallback warning).
    fuzzy_ok = await audit.lua('pcall(require, "blink.cmp.fuzzy.rust")')
    equal(fuzzy_ok, True, "blink.cmp Rust fuzzy binary loads cleanly")

    # 2. nvim-autopairs still works in Insert mode without nvim-cmp.
    await audit.cmd("enew!")
    await audit.cmd("setfiletype lua")
    await audit.raw("ilocal x = (<Esc>", delay=0.3)
    equal(await audit.lua("vim.api.nvim_buf_get_lines(0,0,1,false)[1]"), "local x = ()", "nvim-autopairs closes parentheses")

    # 3. Custom LuaSnip `main` snippets expand through blink.cmp for Java, Go, Python.
    snippet_cases = [
            ("Main.java", "public static void main(String[] args)"),
            ("main.go", "func main() {"),
            ("main.py", 'if __name__ == "__main__":'),
    ]
    for filename, expected_substr in snippet_cases:
        (audit.project / filename).write_text("\n")
        await audit.reset(filename)
        await audit.raw("imain", delay=0.5)
        await audit.wait_for('require("blink.cmp").is_visible()', timeout=8)
        # Select the snippet item explicitly (preselect = false by config).
        idx = await audit.lua(
                '(function() local list=require("blink.cmp.completion.list"); '
                'for i,item in ipairs(list.items or {}) do '
                'if item.label=="main" and item.source_id=="snippets" then return i end end return 0 end)()'
        )
        assert idx > 0, f"blink.cmp did not surface custom main snippet for {filename}"
        await audit.cmd(f'lua require("blink.cmp").accept({{ index = {idx} }})')
        await asyncio.sleep(0.3)
        await audit.raw("<Esc>")
        content = "\n".join(await audit.lua("vim.api.nvim_buf_get_lines(0,0,-1,false)"))
        assert expected_substr in content, f"Snippet expansion for {filename} missing {expected_substr!r}; got {content!r}"

    # 4. Cmdline completion menu appears on `:hel` and hides on `<C-e>`.
    await audit.raw(":hel", delay=0.5)
    await audit.wait_for('require("blink.cmp").is_menu_visible()', timeout=8)
    await audit.raw("<C-e><Esc>", delay=0.3)
    equal(await audit.lua('vim.api.nvim_get_mode().mode'), "n", "Cmdline exited cleanly to normal mode")


async def treesj(audit):
    await audit.cmd('lua require("util.preferences").set("autosave",false)')

    # 1. Lua table single-level split (EN <leader>cj) and join (RU <leader>со).
    (audit.project / "table.lua").write_text("local cfg = { alpha = 1, beta = 2, gamma = 3 }\n")
    await audit.reset("table.lua")
    await audit.cmd("lua vim.api.nvim_win_set_cursor(0, {1, 14})")
    await audit.keys(" cj")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) > 1")
    await audit.keys(" со")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) == 1")

    # 2. Nested Lua table recursive split (EN <leader>cJ) and join (RU <leader>сО).
    (audit.project / "nested.lua").write_text("local nested = { a = { x = 1, y = 2 }, b = { z = 3 } }\n")
    await audit.reset("nested.lua")
    await audit.cmd("lua vim.api.nvim_win_set_cursor(0, {1, 17})")
    await audit.keys(" cJ")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) >= 7")
    await audit.keys(" сО")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) == 1")

    # 3. JSON object split/join.
    (audit.project / "data.json").write_text('{"one": 1, "two": 2}\n')
    await audit.reset("data.json")
    await audit.cmd("lua vim.api.nvim_win_set_cursor(0, {1, 2})")
    await audit.keys(" cj")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) > 1")
    await audit.keys(" cj")
    await audit.wait_for("vim.api.nvim_buf_line_count(0) == 1")


async def treesitter_autotag_colors(audit):
    await audit.cmd('lua require("util.preferences").set("autosave",false)')

    # 1. nvim-treesitter-context: sticky header + [C jump + EN/RU <leader>uc / <leader>гс toggle.
    body_lines = ["local function outer_context_fn()"] + [f"  local v{i} = {i}" for i in range(1, 70)] + ["  return v69", "end"]
    (audit.project / "long.lua").write_text("\n".join(body_lines) + "\n")
    await audit.reset("long.lua")
    await audit.cmd("60")
    await audit.wait_for('require("treesitter-context").enabled() == true')
    await audit.wait_for(
            '(function() for _,w in ipairs(vim.api.nvim_list_wins()) do '
            'if vim.w[w].treesitter_context then return true end end return false end)()',
            timeout=8,
    )
    await audit.keys("[C")
    await audit.wait_for('vim.fn.line(".") == 1')
    await audit.keys(" uc")
    equal(await audit.lua('require("treesitter-context").enabled()'), False, "English <leader>uc disables context")
    await audit.keys(" гс")
    equal(await audit.lua('require("treesitter-context").enabled()'), True, "Russian <leader>гс re-enables context")

    # 2. nvim-ts-autotag: auto-close HTML tag and auto-rename closing tag.
    (audit.project / "index.html").write_text("\n")
    await audit.reset("index.html")
    await audit.raw("i<lt>section>hello<Esc>", delay=0.5)
    equal(await audit.lua("vim.api.nvim_buf_get_lines(0,0,1,false)[1]"), "<section>hello</section>", "nvim-ts-autotag closes tag")
    await audit.cmd("lua vim.api.nvim_win_set_cursor(0, {1, 1})")
    await audit.raw("ciwarticle<Esc>", delay=0.6)
    await audit.wait_for('vim.api.nvim_buf_get_lines(0,0,1,false)[1] == "<article>hello</article>"', timeout=5)

    # 3. nvim-highlight-colors: renders inline hex color swatches in CSS.
    (audit.project / "style.css").write_text("body {\n  color: #98c379;\n  background: #e06c75;\n}\n")
    await audit.reset("style.css")
    await audit.wait_for(
            '(function() local ns=vim.api.nvim_get_namespaces()["nvim-highlight-colors"]; '
            'return ns and #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) >= 2 or false end)()',
            timeout=8,
    )


async def overseer(audit):
    (audit.project / "work.txt").write_text("task fixture\n")
    await audit.reset("work.txt")
    await audit.keys(" Tt")
    await audit.wait_for('vim.bo.filetype=="OverseerList"')
    await audit.keys(" Ее")
    await audit.wait_for('vim.bo.filetype~="OverseerList"')

    await audit.cmd(
            'lua _G.e2e_task_status=nil; '
            'local t=require("overseer").new_task({cmd={"sh","-c","echo overseer_e2e_ok"},name="e2e-echo"}); '
            't:subscribe("on_complete", function(_, s) _G.e2e_task_status=s end); '
            't:start()'
    )
    await audit.wait_for('_G.e2e_task_status == "SUCCESS"', timeout=10)
    await audit.keys(" Tt")
    await audit.wait_for('vim.bo.filetype=="OverseerList"')
    listed = await audit.lua(
            '(function() for _,l in ipairs(vim.api.nvim_buf_get_lines(0,0,-1,false)) do '
            'if l:find("e2e-echo",1,true) then return true end end return false end)()'
    )
    equal(listed, True, "OverseerList displays completed task")
    await audit.keys(" Tt")
    await audit.wait_for('vim.bo.filetype~="OverseerList"')


async def lazydev_schemastore(audit):
    # 1. lazydev.nvim loads on Lua files and exposes blink provider.
    (audit.project / "init_probe.lua").write_text("local b = vim.api.nvim_get_current_buf()\n")
    await audit.reset("init_probe.lua")
    await audit.wait_for('package.loaded["lazydev"] ~= nil', timeout=8)
    blink_provider_ok = await audit.lua('pcall(require, "lazydev.integrations.blink")')
    equal(blink_provider_ok, True, "lazydev.integrations.blink loads cleanly")

    # 2. SchemaStore.nvim provides schemas to jsonls (and validates package.json if jsonls is installed).
    (audit.project / "package.json").write_text(json.dumps({"name": "e2e-pkg", "version": 123}) + "\n")
    await audit.reset("package.json")
    counts = await audit.lua(
            '(function() local s=require("schemastore"); '
            'return {json=#s.json.schemas(), yaml=vim.tbl_count(s.yaml.schemas())} end)()'
    )
    assert counts["json"] > 100 and counts["yaml"] > 100, f"SchemaStore returned too few schemas: {counts}"
    if await audit.lua('vim.fn.executable("vscode-json-language-server") == 1'):
        await audit.wait_for(
                'vim.tbl_contains(vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients({bufnr=0})), "jsonls")',
                timeout=20,
        )
        await audit.wait_for("#vim.diagnostic.get(0) > 0", timeout=20)


CASES = {
        "removed": removed_plugins,
        "snacks-ui": snacks_ui,
        "blink-cmp": blink_cmp,
        "treesj": treesj,
        "ts-autotag-colors": treesitter_autotag_colors,
        "overseer": overseer,
        "lazydev-schemastore": lazydev_schemastore,
}
