class_name MeshLoft
extends RefCounted

## Mesh lisce generate da codice per i modelli procedurali.
## loft(): sezioni a superellisse fatte scorrere lungo +Z, chiuse alle estremita'.
## membrane(): sagoma piatta da un contorno 2D (piano XZ), con un piccolo spessore su Y.
## Input non valido -> ArrayMesh vuota (nessuna superficie), mai NaN.
## Le mesh sono memorizzate per parametri e CONDIVISE tra chiamate: non modificarle
## (i materiali vanno su material_override dell'istanza).

static var _cache: Dictionary = {}

## Gruppo di smussatura dei tappi: non condivide le normali con il fianco.
const CAP_SMOOTH_GROUP: int = 1
const FLAT_SMOOTH_GROUP: int = 0xFFFFFFFF


## sections: Array di Vector4(z, semi_larghezza, semi_altezza, y_offset), z crescente.
## power: esponente della superellisse (2 = ellisse, ~3-4 = scatola arrotondata).
static func loft(sections: Array, ring_segments: int = 16, power: float = 2.0) -> ArrayMesh:
	var key := "loft" + var_to_str([sections, ring_segments, power])
	if not _cache.has(key):
		_cache[key] = _build_loft(sections, ring_segments, power)
	return _cache[key]


static func _build_loft(sections: Array, ring_segments: int, power: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not _sections_valid(sections, ring_segments, power):
		return mesh
	var e := 2.0 / power
	var ring_dirs: Array = []
	for j in range(ring_segments):
		ring_dirs.append(_ring_dir(TAU * float(j) / float(ring_segments), e))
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


## Inserisce steps sezioni tra ogni coppia (spline di Catmull-Rom): profili morbidi con poche
## sezioni scritte a mano. Passa per gli originali; raggi limitati a >= 0.
static func smooth_sections(sections: Array, steps: int) -> Array:
	if steps <= 0 or sections.size() < 2:
		return sections.duplicate()
	var out: Array = []
	var n := sections.size()
	for i in range(n - 1):
		var p0: Vector4 = sections[maxi(i - 1, 0)]
		var p1: Vector4 = sections[i]
		var p2: Vector4 = sections[i + 1]
		var p3: Vector4 = sections[mini(i + 2, n - 1)]
		out.append(p1)
		for k in range(1, steps + 1):
			var t := float(k) / float(steps + 1)
			var v := 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
			# z lineare: niente inversioni lungo l'asse.
			v.x = lerpf(p1.x, p2.x, t)
			v.y = maxf(v.y, 0.0)
			v.z = maxf(v.z, 0.0)
			out.append(v)
	out.append(sections[n - 1])
	return out


## Fascia aperta della superficie di loft() sull'arco [arc_from, arc_to] (rad; 0 = +X, PI/2 = +Y),
## senza tappi: per visiere e pannelli a filo di un guscio. ring_segments suddivide l'arco.
static func loft_patch(sections: Array, ring_segments: int, power: float, arc_from: float, arc_to: float) -> ArrayMesh:
	var key := "patch" + var_to_str([sections, ring_segments, power, arc_from, arc_to])
	if not _cache.has(key):
		_cache[key] = _build_loft_patch(sections, ring_segments, power, arc_from, arc_to)
	return _cache[key]


static func _build_loft_patch(sections: Array, ring_segments: int, power: float, arc_from: float, arc_to: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not (is_finite(arc_from) and is_finite(arc_to)) or arc_to - arc_from <= 0.0001 or not _sections_valid(sections, ring_segments, power):
		return mesh
	var e := 2.0 / power
	var rows: Array = []
	for s: Vector4 in sections:
		var row := PackedVector3Array()
		for j in range(ring_segments + 1):
			var t := lerpf(arc_from, arc_to, float(j) / float(ring_segments))
			var d := _ring_dir(t, e)
			row.append(Vector3(d.x * s.y, d.y * s.z + s.w, s.x))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in range(rows.size() - 1):
		var a: PackedVector3Array = rows[i]
		var b: PackedVector3Array = rows[i + 1]
		for j in range(ring_segments):
			_tri(st, a[j], b[j], b[j + 1])
			_tri(st, a[j], b[j + 1], a[j + 1])
	st.index()
	st.generate_normals()
	st.commit(mesh)
	return mesh


static func _ring_dir(t: float, e: float) -> Vector2:
	var c := cos(t)
	var sn := sin(t)
	return Vector2(signf(c) * pow(absf(c), e), signf(sn) * pow(absf(sn), e))


static func _sections_valid(sections: Array, ring_segments: int, power: float) -> bool:
	if sections.size() < 2 or ring_segments < 3 or not is_finite(power) or power <= 0.0:
		return false
	var any_radius := false
	for s: Variant in sections:
		if not (s is Vector4):
			return false
		var v: Vector4 = s
		if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and is_finite(v.w)) or v.y < 0.0 or v.z < 0.0:
			return false
		if v.y > 0.0 or v.z > 0.0:
			any_radius = true
	return any_radius


## outline: contorno semplice (non intrecciato) nel piano XZ: Vector2.x -> X, Vector2.y -> Z.
static func membrane(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
	var key := "membrane" + var_to_str([outline, thickness])
	if not _cache.has(key):
		_cache[key] = _build_membrane(outline, thickness)
	return _cache[key]


static func _build_membrane(outline: PackedVector2Array, thickness: float) -> ArrayMesh:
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
