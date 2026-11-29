local prefix = "mod/"

local function source(path, active)
    assert(not active[path], "Circular include: " .. path)
    active[path] = true
    local lines = {}
    for line in io.lines(prefix .. path) do
        local include = line:match('^#include "([^\"]+)"%s*$')
        if include then
            assert(not include:match("^MOD/"), "Use a relative Lua include: " .. include)
            assert(not include:find("..",1,true), "Include outside the mod: " .. include)
            lines[#lines+1] = source(include,active)
        elseif not line:match("^#version %d+%s*$") then
            lines[#lines+1] = line
        end
    end
    active[path] = nil
    return table.concat(lines,"\n")
end

assert((loadstring or load)(source("main.lua",{}), "@mod/main.lua"))
print("PASS: Teardown runtime and relative includes compile")
