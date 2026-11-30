local length=GetInt("length",120)
local width=GetInt("width",106)

function init()
    local asphalt=CreateMaterial("masonry",.19,.19,.18)
    local yellow=CreateMaterial("masonry",.73,.60,.29)
    local white=CreateMaterial("masonry",.61,.61,.57)
    local center=math.floor(width/2)

    Vox(0,0,0)
    Material(asphalt)
    Box(0,0,0,length,5,width)
    Material(yellow)
    Box(12,4,center-1,44,5,center+1)
    Material(white)
    Box(0,4,6,length,5,7)
    Box(0,4,width-7,length,5,width-6)
end
