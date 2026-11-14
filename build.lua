local Efile = require "efile"

---@class Project.Settings
local settings = {
    name      = "jedy",
    version   = "0.0.1",
    cc        = "gcc ",
    ccxx      = "g++ ",
    ld        = "g++ ",
    cflags    = " ",
    cxxflags  = "-std=c++26 -fmodules -c -Wall -Wextra -Werror -fconcepts-diagnostics-depth=5 ",
    ldflags   = " ",

    efile     = Efile,

    cole      = "cole-v0.1.6-fast-linux-x86_64 ",
    coleflags = "--debug --supress-warnings "
                .."-I vendor/termbox2/ "
                .."-I ../Cole/stdlib "
                .."-I migration/ "
                .."-o jedy ",

    vendor    = {
        ["termbox2"] = {
            enabled  = true,
            modules = { },
        },
        ["ftxui"]    = {
            enabled  = true,
            modules  = {
                "ftxui-modules",
                "ftxui-screen",
                "ftxui-dom",
                "ftxui-component"
            }
        }
    }
}

local ccxx_version = ""

local file = io.popen(settings.ccxx.."-dumpversion", "r")
if not file then
    print("Failed to get "..settings.ccxx.."version")
    os.exit(1)
end

ccxx_version = file:read("l")
file:close()

local function install_termbox2()
    if not settings.vendor["termbox2"].enabled then
        return {
            Efile.Step
                .init("termbox2"),
        }
    end

    local termbox2 = {}

    file = io.open("vendor/termbox2/termbox2.h", "r")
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

local function install_ftxui()
    if not settings.vendor["ftxui"].enabled then
        return {
            Efile.Step
                .init("ftxui"),
        }
    end

    local ftxui = {}

    file = io.open("vendor/ftxui/ftxui.zip", "r")
    if file then
        ftxui = {
            Efile.Step
                .init("ftxui")
                :action("echo 'ftxui is already installed'"),
        }

        file:close()
    else
        ftxui = {
            Efile.Step
                .init("ftxui-install")
                :dependOnFiles("build.lua")
                :action("mkdir -p vendor/ftxui")
                :action("curl -fsSL https://github.com/ArthurSonzogni/FTXUI/archive/refs/tags/v7.0.3.zip -o vendor/ftxui/ftxui.zip")
                :action("echo 'Downloading FTXUI...'")
                :action("unzip -o vendor/ftxui/ftxui.zip -d vendor/ftxui")
                :action("mv -f -n vendor/ftxui/FTXUI-7.0.3/* vendor/ftxui")
                :action("rm -rf vendor/ftxui/FTXUI-7.0.3"),

            Efile.Step
                .init("ftxui")
                :dependOnStep("ftxui-install")
                :action("cmake -S vendor/ftxui/ -B vendor/ftxui/build -G Ninja -DFTXUI_BUILD_MODULES=ON -DCMAKE_CXX_STANDARD=26")
                :action("cmake --build vendor/ftxui/build")
                :action("mkdir -p gcm.cache/CMakeFiles/ftxui-modules.dir")
                :action("cp -rf vendor/ftxui/build/CMakeFiles/ftxui-modules.dir/*.gcm gcm.cache/CMakeFiles/ftxui-modules.dir/")
                :action("cp -rf vendor/ftxui/build/CMakeFiles/ftxui-modules.dir/*.gcm gcm.cache/"),
        }
    end

    return ftxui
end

local project = Efile.Project
    .init(settings.name)

project
    :step(Efile.Step
        .init("prerequisites")
        :dependOnFile("/usr/include/c++/"..ccxx_version.."/bits/std.cc")
        :action(settings.ccxx.."-std=c++26 -fmodules -fmodule-only -c /usr/include/c++/"..ccxx_version.."/bits/std.cc"))

    :multiStep(install_ftxui())

    :step(Efile.Step
        .init("setup")
        :dependOnSteps({
            "prerequisites",
            "ftxui"
        })
        :dependOnFiles({
            "build.lua",
            "src/build.lua",
            "src/core/build.lua"
        }))

    :step(Efile.Step
        .init("all")
        :dependOnSteps({
            "src",
        }))

    :multiStep(install_termbox2())

    :step(Efile.Step
        .init("cole")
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
        :action("rm -rf migration/build")
        :action((function()
            if arg[2] == "all" then
                return "rm -rf vendor"
            end
        end)())
        :action((function()
            if arg[2] == "all" then
                return "rm -rf gcm.cache"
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


require("src.build").build(settings, project)

print(project:build(arg[1]) or "Success")
