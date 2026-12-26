-- The /rs command. Each module adds its own subcommand with ns.addCommand.
local _, ns = ...

local PREFIX = "|cff33ff99Rosetta|r "
local list, byName = {}, {}
ns.commands = list -- in the order they were added, for the help text

---Adds "/rs name". usage shows the arguments, run gets the text after the name.
function ns.addCommand(name, usage, help, run)
    local command = { name = name, usage = usage, help = help, run = run }
    list[#list + 1] = command
    byName[name] = command
end

SLASH_ROSETTA1, SLASH_ROSETTA2 = "/rs", "/rosetta"
SlashCmdList.ROSETTA = function(msg)
    if issecretvalue and issecretvalue(msg) then return end
    local name, args = (msg or ""):match("^%s*(%S+)%s?(.*)$")
    if not name then return ns.Window.toggle() end
    local command = byName[name:lower()]
    if not command then
        print(PREFIX .. "There is no /rs " .. name .. ". /rs opens the window, where Overview lists them all.")
        return
    end
    command.run(args)
end

---Gives /rs up at login when the game or another addon already uses it.
function ns.checkSlashCommand()
    for name, value in pairs(_G) do
        if type(name) == "string" and (name:find("^SLASH_") or name:find("^EMOTE%d+_CMD"))
            and name ~= "SLASH_ROSETTA1" and type(value) == "string"
            and not (issecretvalue and issecretvalue(value)) and value:lower() == "/rs" then
            SLASH_ROSETTA1, SLASH_ROSETTA2 = "/rosetta", nil
            print(PREFIX .. "/rs is already taken by " .. name .. ". Use /rosetta instead.")
            return
        end
    end
end
