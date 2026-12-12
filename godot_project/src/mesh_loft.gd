class_name MeshLoft
extends RefCounted

## Mesh lisce generate da codice per i modelli procedurali.
## loft(): sezioni a superellisse fatte scorrere lungo +Z, chiuse alle estremita'.
## membrane(): sagoma piatta da un contorno 2D (piano XZ), con un piccolo spessore su Y.
## Input non valido -> ArrayMesh vuota (nessuna superficie), mai NaN.

## Gruppo di smussatura dei tappi: non condivide le normali con il fianco.
const CAP_SMOOTH_GROUP: int = 1
const FLAT_SMOOTH_GROUP: int = 0xFFFFFFFF


## sections: Array di Vector4(z, semi_larghezza, semi_altezza, y_offset), z crescente.
## power: esponente della superellisse (2 = ellisse, ~3-4 = scatola arrotondata).
static func loft(sections: Array, ring_segments: int = 16, power: float = 2.0) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if sections.size() < 2 or ring_segments < 3 or not is_finite(power) or power <= 0.0:
		return mesh
	var any_radius := false
	for s: Variant in sections:
		if not (s is Vector4):
			return mesh
		var v: Vector4 = s
		if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and is_finite(v.w)):
			return mesh
		if v.y < 0.0 or v.z < 0.0:
			return mesh
		if v.y > 0.0 or v.z > 0.0:
			any_radius = true
	if not any_radius:
		return mesh
	var e := 2.0 / power
	var ring_dirs: Array = []
	for j in range(ring_segments):
		var t := TAU * float(j) / float(ring_segments)
		var c := cos(t)
		var sn := sin(t)
		ring_dirs.append(Vector2(signf(c) * pow(absf(c), e), signf(sn) * pow(absf(sn), e)))
	var rings: Array = []
	for s: Vector4 in sections:
		var ring := PackedVector3Array()
		for d: Vector2 in ring_dirs:
			ring.append(Vector3(d.x * s.y, d.y * s.z + s.w, s.x))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in range(rings.size() - 1):
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		for j in range(ring_segments):
			var k := (j + 1) % ring_segments
			_tri(st, a[j], b[j], b[k])
			_tri(st, a[j], b[k], a[k])
	st.set_smooth_group(CAP_SMOOTH_GROUP)
	var first: Vector4 = sections[0]
	var last: Vector4 = sections[sections.size() - 1]
	var r0: PackedVector3Array = rings[0]
	var r1: PackedVector3Array = rings[rings.size() - 1]
	var c0 := Vector3(0.0, first.w, first.x)
	var c1 := Vector3(0.0, last.w, last.x)
	for j in range(ring_segments):
		var k := (j + 1) % ring_segments
		_tri(st, c0, r0[j], r0[k])
		_tri(st, c1, r1[k], r1[j])
	st.index()
	st.generate_normals()
	st.commit(mesh)
	return mesh


## outline: contorno semplice (non intrecciato) nel piano XZ: Vector2.x -> X, Vector2.y -> Z.
static func membrane(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if outline.size() < 3 or not is_finite(thickness) or thickness <= 0.0:
		return mesh
	for p in outline:
		if not (is_finite(p.x) and is_finite(p.y)):
			return mesh
	var pts := outline
	if not Geometry2D.is_polygon_clockwise(pts):
		pts = outline.duplicate()
		pts.reverse()
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		return mesh
	var h := thickness * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(FLAT_SMOOTH_GROUP)
	for t in range(0, idx.size(), 3):
		var p0 := pts[idx[t]]
		var p1 := pts[idx[t + 1]]
		var p2 := pts[idx[t + 2]]
		_tri(st, Vector3(p0.x, h, p0.y), Vector3(p1.x, h, p1.y), Vector3(p2.x, h, p2.y))
		_tri(st, Vector3(p0.x, -h, p0.y), Vector3(p2.x, -h, p2.y), Vector3(p1.x, -h, p1.y))
	for i in range(pts.size()):
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var at := Vector3(a.x, h, a.y)
		var bt := Vector3(b.x, h, b.y)
		var ab := Vector3(a.x, -h, a.y)
		var bb := Vector3(b.x, -h, b.y)
		_tri(st, at, bb, ab)
		_tri(st, at, bt, bb)
	st.generate_normals()
	st.commit(mesh)
	return mesh


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
