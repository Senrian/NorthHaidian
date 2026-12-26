shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform sampler2D current_map : filter_linear_mipmap, repeat_enable;
uniform vec3 sky_reflect : source_color=vec3(.44,.56,.68);
uniform vec3 sun_glint : source_color=vec3(.98,.89,.72);
uniform vec3 sun_dir=vec3(.43,.65,.396);
uniform float breeze=.75;
uniform float shower=0.;
uniform float autumn=0.;
uniform vec4 ducks;
uniform mat4 mirror_matrix;
uniform float mirror_plane=168.42;
uniform float mirror_gain=0.;
uniform sampler2D mirror_map:source_color,filter_linear,repeat_disable;
uniform float sluice=0.;
uniform vec4 vessel;
uniform vec4 oar_tips;
uniform float scull_speed=0.;
uniform float oar_age=10.;
varying vec3 site;

void vertex(){
    site=VERTEX;
}

// Trace across successively larger shells beyond the far bank. Their
// elevations come directly from the same two-metre field as the hills.
float shell(vec3 radial,float radius){
    return max(.0,(sqrt(max(.0,radial.y*radial.y+(radius*radius-radial.z)*radial.x))-radial.y)/radial.x);
}
float horizon(vec3 radial,vec3 ray,float radius,vec2 p,float foliage,float soft){
    float travel=shell(radial,radius);
    vec2 sample_pos=p+travel*ray.xz;
    vec2 map_uv=(sample_pos+vec2(2043.,536.))/vec2(6146.,4098.);
    vec4 land=textureLod(terrain,map_uv,0.);
    float elevation=dot(land.rg,vec2(1.9921875,510.))-168.42;
    float forest=land.a*foliage;
    return smoothstep(-soft,soft,elevation+forest-travel*ray.y);
}
vec2 wake(vec2 d,float t){
    float r=length(d);
    return d/max(r,.001)*sin(37.*r-4.9*t)*.048*(1.-smoothstep(.093,.817,r));
}
vec2 scull_rings(vec2 p,float age){
 float r=length(p);
 float edge=r-.73*sqrt(age);
 float front=sin(edge*63.)*exp(-abs(edge+.12)*5.3);
 return p/max(r,.001)*.182*front*(1.-smoothstep(.21,2.42,age));
}

void fragment(){
    float t=TIME;
    vec2 p=site.xz;
    float fade=1.-smoothstep(15.,142.,length(VERTEX));
    vec4 roll=texture(current_map,p*.077+vec2(.027,-.021)*t);
    vec4 swell=texture(current_map,p*.197-vec2(.063,.025)*t+.087*roll.rg);
    vec4 wind=texture(current_map,p*.761+vec2(-.159,.041)*t+.032*swell.rg);
    vec2 slope=(.101*(roll.rg-.5)+.077*(swell.rg-.5)+.066*(wind.rg-.5)*fade)*(.397+.422*breeze+.718*shower);
    slope*=.729+.597*roll.b;
    vec2 world_p=p+vec2(-5910.,-2085.);
    vec2 rel=world_p-vessel.xy;
    if(fade>.33 && length(rel)<17.){
        vec2 side=vec2(vessel.w,-vessel.z);
        float aft=2.03-dot(rel,vessel.zw)*sign(scull_speed);
        float lateral=dot(rel,side);
        float band=abs(lateral)-.219-.398*aft+.076*(roll.b-.5);
        float strength=smoothstep(.02,2.73,abs(scull_speed))*smoothstep(.03,1.18,aft)*(1.-smoothstep(4.,15.,aft));
        slope+=.218*strength*sin(21.*band+wind.b)*exp(-abs(band+.29)*3.04)*(side*sign(lateral)+vessel.zw*.39);
        if(oar_age<2.42) slope+=scull_rings(world_p-oar_tips.xy,oar_age)+scull_rings(world_p-oar_tips.zw,oar_age);
    }
    if(fade>.33){
        slope+=wake(p-ducks.xy,t)+wake(p-ducks.zw,t+.364);
        if(shower>.01){
            vec2 cell=fract(p*1.71)-.5;
            float age=fract(t*1.733+dot(floor(p*1.71),vec2(.736,.344)));
            slope+=cell*.24*shower*sin(length(cell)*96.-age*34.)*exp(-abs(length(cell)-age*.417)*19.)*(1.-age);
        }
    }
    // Water kicked up by the moving buckets where the wheel breaks the surface.
    vec2 wheel=p-vec2(130.73,-6.65);
    float foam=0.;
    if(sluice>.0 && dot(wheel,wheel)<18.){
        float r=length(wheel*vec2(.94,1.23));
        float pulse=sin(r*19.-t*9.5+wind.b*4.);
        float froth=(1.-smoothstep(.5,3.75,r))*sluice;
        slope+=.14*froth*pulse*wheel/max(.01,r);
        foam=froth*smoothstep(.57,.87,wind.b+.09*pulse);
    }
    vec3 up=normalize(vec3(slope.x,1.,slope.y));
    NORMAL=mat3(VIEW_MATRIX)*up;
    vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 ray=reflect(-eye,up);
    float fresnel=pow(1.-clamp(dot(up,eye),.0,1.),4.);
    vec2 d=ray.xz/vec2(159.,87.);
    vec2 xz=p/vec2(159.,87.);
    vec3 radial=vec3(max(.0000001,dot(d,d)),dot(xz,d),dot(xz,xz));
    float foliage=6.74+3.19*wind.b;
    float remote=horizon(radial,ray,3.4,p,foliage,4.13);
    float ridge=horizon(radial,ray,2.03,p,foliage,2.07);
    float shore=horizon(radial,ray,1.364,p,foliage,1.18);
    float distant=max(remote,ridge);
    vec3 sky=sky_reflect*(.731+.209*roll.b+.197*max(.0,ray.y));
    vec3 slope_color=mix(vec3(.133,.21,.215),vec3(.072,.147,.13),ridge);
    slope_color=mix(slope_color,vec3(.135,.108,.057),autumn*.473);
    vec3 reflection=mix(sky,slope_color,distant);
    vec3 edge=mix(vec3(.052,.096,.062),vec3(.128,.104,.047),autumn);
    reflection=mix(reflection,edge,shore*.917);
    // Reed groups and the pile rows project into different ray heights.
    float hit=shell(radial,1.026);
    vec2 rim=p+ray.xz*hit;
    float reed=texture(current_map,rim*.118).b;
    float fringe=1.-smoothstep(.34,1.39+reed*.817,hit*max(.0,ray.y));
    reflection=mix(reflection,vec3(.136,.128,.063),fringe*smoothstep(.373,.697,reed)*.727);
    if(abs(p.x)<14.&&p.y>56.){
        float height=max(.028,ray.y);
        vec2 landing=p+ray.xz*.711/height;
        float under=step(abs(landing.x),3.41)*step(abs(landing.y-72.81),2.16);
        under=max(under,step(abs(landing.x),1.39)*step(abs(landing.y-84.12),9.23));
        vec2 hand=p+ray.xz*1.721/height;
        float rail=step(abs(abs(hand.x)-1.296),.092)*step(abs(hand.y-84.12),9.22);
        rail=max(rail,step(abs(hand.x),3.336)*step(abs(hand.y-70.74),.103));
        reflection=mix(reflection,vec3(.064,.038,.016),max(under,rail)*.767);
    }
    float sun=pow(max(.0,dot(ray,normalize(sun_dir))),317.);
    float dark=.76+.25*roll.b;
    vec3 pool=mix(vec3(.021,.084,.083),vec3(.072,.143,.096),smoothstep(.815,1.084,length(xz)))*dark;
    // The narrow water band directly under a timber pier receives less skylight.
    vec2 edge_dist=abs(p)-vec2(5.5,5.);
    float contact=max(edge_dist.x,edge_dist.y);
    edge_dist=abs(p-vec2(-9.,73.))-vec2(5.5,5.);
    contact=min(contact,max(edge_dist.x,edge_dist.y));
    edge_dist=abs(p-vec2(0.,-72.))-vec2(5.5,5.);
    contact=min(contact,max(edge_dist.x,edge_dist.y));
    vec2 sides=vec2(min(abs(p.x-134.),abs(p.x+138.)),abs(p.y))-vec2(5.,5.5);
    contact=min(contact,max(sides.x,sides.y));
    float occlusion=mix(.38,1.,smoothstep(-.45,1.39,contact));
    float strength=.293+.582*fresnel;
    ALBEDO=mix(pool,reflection,strength)*occlusion;
    ROUGHNESS=.098+.142*shower;
    SPECULAR=.396;
    EMISSION=sky*(1.-max(shore,distant))*(.076+.135*fresnel)+sun_glint*sun*.43;
    if(mirror_gain>.001){
        vec4 clip=mirror_matrix*vec4(world_p.x,mirror_plane,world_p.y,1.);
        vec2 proj=.5+clip.xy*vec2(.5,-.5)/max(clip.w,.001);
        float shift=(mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y)).x;
        proj+=vec2(shift,-dot(eye.xz,slope))*(.48-.29*fresnel);
        vec2 bounds=smoothstep(vec2(0.),vec2(.034),min(proj,1.-proj));
        vec4 bounce=texture(mirror_map,proj);
        float weight=bounce.a*bounds.x*bounds.y*mirror_gain;
        float reflectance=(.31+.56*fresnel)*weight;
        ALBEDO*=1.-reflectance;
        EMISSION=EMISSION*(1.-weight)+bounce.rgb*vec3(.71,.82,.87)*reflectance;
        SPECULAR*=1.-.87*weight;
    }
    ALBEDO=mix(ALBEDO,vec3(.55,.62,.58),foam);
}
