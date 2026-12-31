// Haltung einer Figur (scripts/view/rig.gd): je Gelenk drei Zeilen, UV2.y sagt
// jeder Ecke, zu welchem Gelenk sie gehört.
#ifndef ROWS
#define ROWS 120
#endif
uniform vec4 bones[ROWS];

void pose(float joint, inout vec3 at, inout vec3 n) {
	int i = int(joint + 0.5) * 3;
	mat3 m = transpose(mat3(bones[i].xyz, bones[i + 1].xyz, bones[i + 2].xyz));
	at = m * at + vec3(bones[i].w, bones[i + 1].w, bones[i + 2].w);
	n = m * n;
}
