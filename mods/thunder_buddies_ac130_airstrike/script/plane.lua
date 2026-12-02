function InitGameplayPlane()
	plane = {}
	plane.pos = Vec(0, 0 ,0)
	plane.rot = QuatRotateQuat(Quat(), QuatEuler(-90, -90, 0))

	plane.barrel = {}
	plane.barrel.rot = Quat()

	plane.pos[2] = 150
	plane.pos[1] = plane.pos[1] + 150
	UpdateGameplayPlaneBarrel()
end

function UpdateGameplayPlaneBarrel()
	plane.barrel.pos = TransformToParentPoint(plane, Vec(2.5, 4.5, 0))
end

function AdvanceGameplayPlane()
	local planefwdpos = TransformToParentPoint(plane, Vec(-0.15, 0, 0))
	local planerotation = QuatRotateQuat(plane.rot, QuatEuler(0, 0, 0.05))
	plane.pos = planefwdpos
	plane.rot = planerotation
	UpdateGameplayPlaneBarrel()
end
