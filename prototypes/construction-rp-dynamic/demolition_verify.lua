local done=false
local impact=nil
local impactResult=""
function tick(dt)
 if InputPressed("f11") and not impact then
  local wall=FindShape("crp_impactwall",true)
  local a,b=GetShapeBounds(wall) local center=VecScale(VecAdd(a,b),0.5)
  local axis=1 for i=2,3 do if b[i]-a[i]<b[axis]-a[axis] then axis=i end end
  local dir=Vec(0,0,0) dir[axis]=1
  local at=VecSub(center,VecScale(dir,4))
  local entities=Spawn('<body dynamic="true"><voxbox size="8 8 8" material="metal" color="0.8 0.3 0.1"/></body>',Transform(at))
  for _,e in ipairs(entities) do if GetEntityType(e)=="body" then SetBodyVelocity(e,VecScale(dir,20)) end end
  impact={wall=wall,before=GetShapeVoxelCount(wall),elapsed=0,entities=entities}
 end
 if impact and impact.elapsed<3 then
  impact.elapsed=impact.elapsed+dt
  if impact.elapsed>=3 then
   local after=IsHandleValid(impact.wall) and GetShapeVoxelCount(impact.wall) or 0
   impactResult="Physical impact "..(after<impact.before and "PASS" or "FAIL").." ("..impact.before.." -> "..after.." voxels)"
   DebugPrint("[DEMOLITION QA] "..impactResult)
   for _,e in ipairs(impact.entities) do if IsHandleValid(e) then Delete(e) end end
  end
 end
 if InputPressed("f10") and not done then
  done=true
  local s=FindShape("crp_testwall",true)
  local before=GetShapeVoxelCount(s)
  local a,b=GetShapeBounds(s)
  local p=VecScale(VecAdd(a,b),0.5)
  local neighbors=FindShapes("crp_house",true) local total=0
  for _,h in ipairs(neighbors) do total=total+GetShapeVoxelCount(h) end
  MakeHole(p,0.8,0.8,0.8)
  local after=IsHandleValid(s) and GetShapeVoxelCount(s) or 0
  local protectedAfter=0
  for _,h in ipairs(neighbors) do if IsHandleValid(h) then protectedAfter=protectedAfter+GetShapeVoxelCount(h) end end
  local result="Wall damage "..(after<before and "PASS" or "FAIL").." ("..before.." -> "..after.." voxels); protected geometry "..(protectedAfter==total and "PASS" or "FAIL")
  SetString("level.crp.demolitionresult",result)
  DebugPrint("[DEMOLITION QA] "..result)
 end
end
function draw()
 if impactResult~="" then UiPush() UiTranslate(20,235) UiFont("bold.ttf",23) UiColor(1,1,0.3,1) UiText(impactResult) UiPop() end
 local result=GetString("level.crp.demolitionresult")
 if result~="" then UiPush() UiTranslate(20,200) UiFont("bold.ttf",23) UiColor(1,1,0.3,1) UiText(result) UiPop() end
end
