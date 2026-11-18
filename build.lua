local Efile = require "efile"

---@class Project.Settings
local settings = {
    name      = "jedy",
    version   = "0.0.1",

    efile     = Efile,

    cole      = "cole-v0.1.8-fast-linux-x86_64 ",
    coleflags = "--supress-warnings "
                .."-I vendor/termbox2/ "
                .."-I ../Cole/stdlib "
                .."-I src/ "
                .."-o jedy ",

    vendor    = {
        ["termbox2"] = {
            enabled  = true,
            modules = { },
        },
    }
}

local function install_termbox2()
    if not settings.vendor["termbox2"].enabled then
        return {
            Efile.Step
                .init("termbox2"),
        }
    end

    local termbox2 = {}

    local file = io.open("vendor/termbox2/termbox2.h", "r")
    if file then
        termbox2 = {
            Efile.Step
                .init("termbox2")
                :action("echo 'termbox2 is already installed'"),
        }

        file:close()
    else
        termbox2 = {
            Efile.Step
                .init("termbox2")
                :dependOnFiles("build.lua")
                :action("mkdir -p vendor/termbox2")
                :action("echo 'Downloading termbox2...'")
                :action("curl -fsSL https://raw.githubusercontent.com/termbox/termbox2/41ac0b673331069a036c10d4a2fd02a2552a9f04/termbox2.h -o vendor/termbox2/termbox2.h"),
        }
    end

    return termbox2
end

local project = Efile.Project
    .init(settings.name)

project
    :multiStep(install_termbox2())

    :step(Efile.Step
        .init("all")
        :dependOnStep("termbox2")
        :action((function()
            if arg[2] == "run" then
                return settings.cole..settings.coleflags.." main.cole && build/c/jedy"
            else
                return settings.cole..settings.coleflags.." main.cole"
            end
        end)()))

    :step(Efile.Step
        .init("clean")
        :action("rm -rf build")
        :action((function()
            if arg[2] == "all" then
                return "rm -rf vendor"
            end
        end)()))

    :step(Efile.Step
        .init("help")
        :action(function()
            print("Available Steps:")
            for name, _ in pairs(project.steps) do
                print("    "..name)
            end
        end))


print(project:build(arg[1]) or "Success")
