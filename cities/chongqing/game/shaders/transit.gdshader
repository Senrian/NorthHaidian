shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night = 0.0;
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pavement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_pt;
varying vec3 tint;

// UV is in meters. UV2 holds the finish index and the lamp gain.
// Negative gain identifies powered fixtures that stay on throughout the day.
void vertex(){
    world_pt=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    tint=pow(COLOR.rgb,vec3(2.18));
}

float seam(vec2 coords,vec2 size){
    vec2 d=abs(fract(coords+0.5)-0.5);
    vec2 px=max(fwidth(coords), vec2(0.0001));
    vec2 edge=(1.0-smoothstep(size*0.5,size*0.5+px,d))*(1.0-smoothstep(vec2(0.10),vec2(0.47),px));
    return max(edge.x,edge.y);
}

void fragment(){
    int k=int(UV2.x+0.5);
    float gain=UV2.y;
    vec3 col=tint;
    float metal=0.0, rough=0.78;
    vec3 glow=vec3(0.0);
    vec3 n=NORMAL;
    if (!FRONT_FACING) n=-n;
    vec2 slope=vec2(0.0);
    if(k==1){
        vec3 t = texture(concrete,UV/4.25).rgb;
        vec3 coarse = texture(concrete,UV/11.15).rgb;
        col*=clamp(0.33+3.13*t+0.62*coarse,vec3(0.33),vec3(1.48));
        slope=(texture(rock_normal,UV/4.25).rg-0.5)*1.6;
        rough=0.84;
    }else if(k==2){
        vec2 auv=UV/vec2(0.235,0.085);
        vec3 t=texture(plaster,UV/5.2).rgb;
        float wet=texture(concrete,UV*vec2(0.53,0.085)).r;
        col*=clamp(0.22+1.76*t+0.95*wet,vec3(0.42),vec3(1.35));
        col*=1.0-seam(auv,vec2(0.018,0.041))*0.34;
        rough=0.54;
    }else if(k==3){
        col*=clamp(texture(pavement,UV/4.2).rgb*3.6+0.18,vec3(0.2),vec3(1.58));
        slope=(texture(pave_normal,UV/4.2).rg-0.5)*1.9;
        rough=0.74;
    }else if(k==4){
        col*=clamp(texture(brick,UV/4.0).rgb*5.7+0.28,vec3(0.2),vec3(1.7));
        vec3 stain=texture(grass,UV*vec2(0.181,0.064)).rgb;
        float moisture=smoothstep(0.174,0.474,texture(concrete,UV*vec2(0.103,0.051)).r+stain.g*0.87);
        col*=0.65+texture(concrete,UV/12.3).g*1.4;
        col*=mix(vec3(1.0),vec3(0.49,0.67,0.38),moisture);
        slope=(texture(rock_normal,UV/2.8).rg-0.5)*2.7;
        rough=0.92;
    }else if(k==5){
        // Opaque windows on the upper storeys. The veiling reflection follows
        // the real camera while shutters and curtains stay on the facade.
        vec3 rv=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
        float blind=0.92+0.08*smoothstep(-0.22,0.22,sin(world_pt.y*66.0));
        float curtain=0.64+0.36*smoothstep(-0.8,0.6,cos((UV.x+0.16*UV.y)*22.0));
        float sky=smoothstep(-0.05,0.55,rv.y);
        float block=0.05+0.35*step(0.12,fract(0.055*world_pt.x+0.38*world_pt.z+rv.x*8.0));
        col=col*(0.49+sky*0.27+block)*blind;
        metal=0.37;
        rough=0.21;
        glow=vec3(0.041,0.067,0.091)*(1.0-night)*(sky+0.15);
        if(gain>0.0){
            glow+=mix(vec3(1.0,0.57,0.23),vec3(0.65,0.84,1.0),step(0.69,gain))*night*gain*curtain*blind;
            gain=0.0;
        }
    }else if(k==6){
        metal=0.69;
        rough=0.396;
        float grain=texture(concrete,UV*vec2(0.13,4.75)).g;
        float brushed=sin(UV.x*8.7+UV.y*0.083)*0.046+sin(UV.x*0.66+UV.y*1.14)*0.045;
        col*=0.867+0.47*grain+brushed;
    }else if(k==16){
        // Brushed stainless steel on the passenger lifts. The cool reflection
        // rolls across the surface as the observer walks along the platform.
        vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
        float tilt=reflected.x+reflected.y*0.094;
        float strip=pow(0.5+0.5*cos(tilt*15.14),8.0);
        float grain=texture(concrete,UV*vec2(0.471,7.616)).g;
        col*=0.739+0.331*grain+0.142*strip+0.155*cos(tilt*5.16);
        glow=vec3(0.142,0.167,0.194)*(0.29+strip)*(0.39+reflected.y*0.15);
        rough=0.4;
        metal=0.52;
    }else if(k==7){
        vec3 t=texture(pavement,UV/2.75).rgb;
        col*=(0.74+1.12*t)*(1.0-0.33*seam(UV/0.8,vec2(0.007)));
        rough=0.32;
    }else if(k==9){
        metal=0.17;
        rough=0.245;
    }else if(k==10){
        col*=clamp(texture(grass,UV/3.2).rgb*5.1+0.22,vec3(0.3),vec3(1.36));
        rough=0.93;
    }else if(k==11){
        col*=clamp(texture(wood,UV/1.5).rgb*4.1+0.23,vec3(0.24),vec3(1.4));
        rough=0.63;
    }else if(k==12){
        col*=clamp(texture(plaster,UV/4.2).rgb*2.44+0.24,vec3(0.3),vec3(1.47));
        rough=0.86;
    }else if(k==13){
        col*=clamp(texture(asphalt,UV/4.0).rgb*5.8+0.22,vec3(0.4),vec3(1.5));
        rough=0.72;
    }else if(k==14){
        col*=0.84+texture(pavement,UV*1.7).g*0.75;
        rough=0.53;
    }
    if(k==1 || k==3 || k==4){
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec2 stx=dFdx(UV),sty=dFdy(UV);
        vec3 u=cross(dy,n)*stx.x+cross(n,dx)*sty.x;
        vec3 v=cross(dy,n)*stx.y+cross(n,dx)*sty.y;
        float h=inversesqrt(max(1e-13,max(dot(u,u),dot(v,v))));
        n=normalize(n+(u*slope.x+v*slope.y)*h);
    }
    NORMAL=n;
    ALBEDO=col;
    ROUGHNESS=rough;
    METALLIC=metal;
    EMISSION=glow+col*((gain<0.0)?-gain:gain*night);
}
