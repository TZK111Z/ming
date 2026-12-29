extends RefCounted
## Wind erodes the edges where a blue fracture meets older compacted snow.
## Smooth only the normals on the local route's copies. Preserve vertex
## positions, the geometry library and all silhouettes used by other maps.
static func coat(mesh:Mesh,mat:Material,softness:float) -> Mesh:
	var surface:=ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var mean:Dictionary={}
		for j in v.size():
			var p:=v[j]
			mean[p]=mean.get(p,Vector3.ZERO)+n[j]
		for j in v.size():
			var smoothed:Vector3=mean[v[j]].normalized()
			var weight:=smoothstep(-.27,.48,smoothed.dot(n[j]))*softness
			n[j]=n[j].lerp(smoothed,weight).normalized()
		a[Mesh.ARRAY_NORMAL]=n
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		surface.surface_set_material(i,mat)
	return surface

