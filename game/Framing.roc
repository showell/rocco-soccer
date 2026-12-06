## Where a point of the pitch lands in the broadcast's picture: through a
## camera (eye, target, up and vertical field, as Rocco draws it) onto the
## 16:9 picture the page shows (game/web/index.html). The director's tests
## read it to hold the ball and the players in the frame.
import linalg.Vec3
import pf.Vocabulary

Framing := [].{

	## The picture's width over its height.
	aspect : F32
	aspect = 16.0 / 9.0

	## Where `p` lands: `x` and `y` from -1 to 1 across the picture's width
	## and height when it is in it (y up), `depth` its distance ahead of the
	## camera along the line of sight (negative behind it).
	projected : Vocabulary.Camera, Vec3.Vec3 -> { x : F32, y : F32, depth : F32 }
	projected = |camera, p| {
		ahead = Vec3.normalize(Vec3.sub(camera.target, camera.eye))
		right = Vec3.normalize(Vec3.cross(ahead, camera.up))
		up = Vec3.cross(right, ahead)
		d = Vec3.sub(p, camera.eye)
		depth = Vec3.dot(d, ahead)
		half = (camera.fov_y / 2.0).tan()
		{
			x: Vec3.dot(d, right) / (depth * half * Framing.aspect),
			y: Vec3.dot(d, up) / (depth * half),
			depth,
		}
	}

	## Whether `p` is in the picture with `margin` of each half's width kept
	## clear at every edge (0.1 keeps it out of the outer tenth).
	in_frame : Vocabulary.Camera, Vec3.Vec3, F32 -> Bool
	in_frame = |camera, p, margin| {
		at = Framing.projected(camera, p)
		at.depth > 0.0 and at.x.abs() <= 1.0 - margin and at.y.abs() <= 1.0 - margin
	}
}

straight_on : Vocabulary.Camera
straight_on = {
	eye: { x: 0.0, y: 0.0, z: 0.0 },
	target: { x: 0.0, y: 0.0, z: 10.0 },
	up: { x: 0.0, y: 1.0, z: 0.0 },
	fov_y: 1.0,
}

# The line of sight lands in the middle; a point behind the camera is out;
# a point up at the edge of the field lands at the top.
half_field : F32
half_field = 0.5

expect Framing.projected(straight_on, { x: 0.0, y: 0.0, z: 5.0 }) == { x: 0.0, y: 0.0, depth: 5.0 }
expect !Framing.in_frame(straight_on, { x: 0.0, y: 0.0, z: -5.0 }, 0.0)
expect {
	top = Framing.projected(straight_on, { x: 0.0, y: 4.0 * half_field.tan(), z: 4.0 })
	(top.y - 1.0).abs() < 0.001 and Framing.in_frame(straight_on, { x: 0.0, y: 3.9 * half_field.tan(), z: 4.0 }, 0.0)
}
