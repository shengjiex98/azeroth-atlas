-- Run with lua5.1 from the repository root.
local said, SAVED_PRINT = {}, print
function print(text) said[#said + 1] = text end
SlashCmdList = {}

local ns = { Window = dofile("tests/rosetta/window_stub.lua") }
assert(loadfile("Interface/AddOns/Rosetta/Commands.lua"))("Rosetta", ns)
local got
ns.addCommand("note", "[text]", "help", function(args) got = args end)

assert(SLASH_ROSETTA1 == "/rs" and SLASH_ROSETTA2 == "/rosetta", "both names")
SlashCmdList.ROSETTA("  NoTe Buy  Silk ")
assert(got == "Buy  Silk ", "arguments keep their case and spaces")
SlashCmdList.ROSETTA("note")
assert(got == "", "no arguments")
SlashCmdList.ROSETTA(" ")
assert(ns.Window.last() == "toggle nil", "no command opens the window")
SlashCmdList.ROSETTA("nope")
assert(said[1]:find("There is no /rs nope", 1, true), "unknown command")
local secret = "note secret"
function issecretvalue(v) return v == secret end
got = nil
SlashCmdList.ROSETTA(secret)
assert(got == nil, "hidden text is ignored")

ns.checkSlashCommand()
assert(SLASH_ROSETTA1 == "/rs" and #said == 1, "free")
SLASH_RAIDSTUFF2 = "/RS"
ns.checkSlashCommand()
assert(SLASH_ROSETTA1 == "/rosetta" and SLASH_ROSETTA2 == nil, "gives way")
assert(said[2]:find("SLASH_RAIDSTUFF2", 1, true), "names the owner")
SAVED_PRINT("commands tests passed")
