shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float dark = 0.;
varying vec3 position;
varying vec3 normal_ws;

void vertex() {
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_ws = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	int m=int(floor(COLOR.a*255.+.5));
	vec3 c=pow(max(COLOR.rgb,vec3(.0001)),vec3(2.2));
	vec3 n=abs(normal_ws);
	vec2 q=n.y>max(n.x,n.z) ? position.xz : (n.x>n.z ? position.zy : position.xy);
	vec3 glow=vec3(0.);
	float rough=.66;
	float met=.0;
	if (m==0 || m==3 || m==4 || m==5 || m==12) {
		// Weathered dressed stone with narrow mortar beds, polished only
		// on the monument. The wash comes from the base of each pilaster.
		vec3 gravel=texture(rock,q*.31).rgb;
		float sculpt=m==4 || m==5 ? .58 : .91;
		c*=clamp(vec3(1.)+(gravel-.225)*sculpt,vec3(.63),vec3(1.38));
		vec2 width=m==0 ? vec2(2.1,1.12) : vec2(1.44,.71);
		vec2 aa=max(fwidth(q),vec2(.003));
		vec2 joint=abs(fract(q/width+.5)-.5)*width;
		vec2 fade=(1.-smoothstep(vec2(.004),.008+aa,joint))*min(vec2(1.),.015/aa);
		c*=1.-(m==4 ? .12 : .29)*max(fade.x,fade.y);
		rough=m==12 ? .4 : .68;
		if (m==4 || m==5) {
			float height=position.y-53.;
			float phase=sin(atan(position.x+.00001,position.z-285.)*8.+.81);
			float wash=.19+.31*exp(-abs(height-8.)*.32)+.17*exp(-abs(height-20.)*.83);
			wash*=.91+.14*phase+.28*max(dot(normal_ws,vec3(.41,.57,-.57)),.0);
			c*=.85+.15*smoothstep(.01,.36,abs(fract(height*.71)-.5));
			glow=c*dark*wash*vec3(1.4,.846,.383);
			if(m==5)glow+=dark*vec3(.051,.025,.011);
		}
	} else if(m==1 || m==15) {
		met=m==15 ? .57 : .43;
		rough=m==15 ? .32 : .45;
		glow=c*dark*(m==15 ? .14 : .043);
	} else if(m==2) {
		c*=.77+texture(wood,q*vec2(.43,.89)).rgb*2.1;
		rough=.53;
		glow=c*dark*vec3(.081,.032,.013);
	} else if(m==6 || m==7 || m==8 || m==9 || m==13 || m==14) {
		float base=m==7 ? .46 : (m==8 ? .21 : .03);
		float radiance=m==7 ? 4.2 : (m==8 ? 2.2 : (m==6 ? 1.63 : (m==9 ? .36 : .198)));
		if(m==13) radiance=1.75+1.5*smoothstep(.8,.99,sin(TIME*3.04+position.x*.7));
		glow=c*(base+dark*radiance);
		rough=.32;
	} else if(m==10) {
		c=vec3(.092,.213,.039)*(.63+.35*COLOR.g);
		glow=c*dark*.22;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS=rough;
	METALLIC=met;
	ALBEDO=c;
	EMISSION=glow;
}
