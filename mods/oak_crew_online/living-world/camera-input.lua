function NewCameraDescentInput()
    local bindings="options.input.gamepad.bindings.player"
    local button,toggle="gamepad_button_b",true
    for _,id in ipairs(ListKeys(bindings)) do
        local action,flag=GetString(bindings.."."..id):match("^(%S+)%s+(%d+)")
        if action=="crouch" then
            button,toggle=id,flag=="1"
            break
        end
    end

    local physicalSeen=false
    local previous=InputDown("crouch")
    local stepUntil=0
    return function()
        local physical=InputDown(button) or InputPressed(button)
        physicalSeen=physicalSeen or physical
        local logical=InputDown("crouch")
        if physicalSeen then return physical end
        if not toggle then return logical end

        -- Some input layers only expose the latched crouch action.
        -- Treat either change as a short tap when physical button state is absent.
        local now=GetTime()
        if logical~=previous then stepUntil=now+.14 end
        previous=logical
        return now<stepUntil
    end
end
