shader_type spatial;
render_mode diffuse_burley;
uniform float night=.8;
varying vec3 wp;
varying vec3 local;
varying vec3 span;
varying float seed;
varying vec3 wn;
float hash(vec2 p){
	vec3 x=fract(p.xyx*vec3(.1031,.1030,.0973));
	x+=dot(x,x.yzx+33.33);
	return fract((x.x+x.y)*x.z);
}
void vertex(){
	local=VERTEX;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
	span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	seed=hash(MODEL_MATRIX[3].xz);
}
void fragment(){
	vec3 base=COLOR.rgb;
	if(abs(wn.y)>.47){
		ALBEDO=base*.67;
		ROUGHNESS=.8;
	}else{
		vec2 layer=vec2(abs(wn.z)>.5 ? local.x : local.z,local.y);
		vec2 wh=vec2(abs(wn.z)>.5?span.x:span.z,span.y);
		vec2 count=floor(wh/vec2(mix(1.41,2.84,seed),3.21+.54*seed));
		vec2 uv=(layer+.5)*count;
		vec2 cell=floor(uv);
		vec2 v=fract(uv);
		float tint=hash(cell+floor(seed*363.));
		float room=hash(cell*vec2(3.,1.)+floor(seed*822.));
		float floor_j=hash(vec2(cell.y,seed));
		float border=seed>.68?.06:.153;
		vec2 px=max(vec2(.008),fwidth(uv)*.52);
		vec2 b=smoothstep(vec2(border,.177)-px,vec2(border,.177)+px,min(v,1.-v));
		float bay=b.x*b.y;
		float dusk=smoothstep(.65,.89,tint+.09*floor_j);
		float bar=.43+.57*smoothstep(.015-max(px.x,.01),.035+px.x,abs(v.x-.56));
		float horizontal=1.-.74*(1.-smoothstep(.02-px.y,.035+px.y,abs(v.y-.59)));
		vec3 warm=mix(vec3(.32,.52,.8),vec3(1.,.62,.27),step(.35,room));
		vec3 glass=vec3(.052,.093,.12)*(.67+.8*tint);
		float slat=1.-.34*smoothstep(.78,.86,fract(uv.y*7.));
		float stripes=seed>.71 ? (1.-smoothstep(.002,.012,min(v.x,1.-v.x)))*step(.6,fract(cell.x*.16)):.0;
		vec3 interior=mix(vec3(.07,.105,.139),glass,bar);
		ALBEDO=mix(base*(.74+.27*floor_j),interior,bay);
		EMISSION=(warm*bay*dusk*bar*horizontal*slat*(.38+room*.83)+stripes*vec3(.18,.62,.83))*(.045+night*1.21);
		ROUGHNESS=mix(.81,.22,bay);
		METALLIC=bay*.34;
	}
}
