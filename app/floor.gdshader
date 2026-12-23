shader_type spatial;
varying vec3 pos;
void vertex(){pos = VERTEX;}
void fragment(){
	vec2 p = pos.xz;
	vec2 grid = abs(fract(p*2.-.5)-.5)/max(fwidth(p*2.),vec2(.0001));
	float line = 1.-smoothstep(.0,1.15,min(grid.x,grid.y));
	float edge = max(abs(p.x)-1.,abs(p.y)-.5);
	vec3 base = mix(vec3(.028,.075,.135),vec3(.095,.25,.30),exp(-.12*dot(p,p)));
	base += vec3(.04,.08,.085)*line;
	base += vec3(.06,.45,.40)*(1.-smoothstep(.004,.014,abs(edge)));
	base += vec3(.025,.035,.04)*step(edge,0.);
	float r = length(p);
	base += vec3(.16,.33,.36)*(1.-smoothstep(.004,.013,abs(r-.21)));
	ALBEDO = base;
	ROUGHNESS = 1.;
}
