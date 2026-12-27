shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float night=0.0;
uniform sampler2D granite : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tiles : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D facade : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lumber : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stucco : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D granite_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tiles_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D facade_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 rgb;
varying vec3 at;

void vertex(){
    rgb=pow(COLOR.rgb,vec3(2.18));
    at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float seam(vec2 xy,vec2 size){
    vec2 aliasing=max(fwidth(xy),vec2(0.0001));
    vec2 line=abs(fract(xy+0.5)-0.5);
    vec2 cov=(1.0-smoothstep(size*0.5,size*0.5+aliasing,line))*(1.0-smoothstep(vec2(0.08),vec2(0.45),aliasing));
    return max(cov.x,cov.y);
}

float hash(vec2 a){
    vec3 r=fract(vec3(a,a.x)*vec3(0.1031,0.1030,0.0973));
    r+=dot(r,r.yzx+33.33);
    return fract((r.x+r.y)*r.z);
}

// The shop grilles and counter are modelled in the street. Beyond the
// glazing, shelf rows shift in relation to these frames as the visitor moves.
vec3 shelves(vec2 p,float style){
    vec2 q=p*vec2(style<0.5?9.21:4.93,2.514);
    q.x+=floor(q.y)*0.46;
    vec2 cell=floor(q);
    float r=hash(cell);
    float hue=hash(cell+15.9);
    vec2 local=fract(q);
    float x=abs(local.x-0.5);
    float y=local.y;
    vec3 back=mix(vec3(0.089,0.036,0.017),vec3(0.742,0.453,0.206),exp(-2.93*y));
    float edge=1.0-smoothstep(0.845,0.899,y);
    back*=0.53+0.47*edge;
    vec3 stock=mix(vec3(0.27,0.024,0.013),vec3(0.017,0.085,0.081),r);
    stock=mix(stock,vec3(0.722,0.449,0.204),step(0.765,hue));
    float size=0.427+0.396*r;
    float mask=0.0;
    if(style<0.5){
        // Books with paper labels and two gilt spine rules.
        mask=(1.0-smoothstep(0.412,0.464,x))*step(0.897-size,y);
        float label=step(0.943-size,y)*step(y,1.067-size)*step(x,0.296);
        stock=mix(stock,vec3(0.861,0.641,0.292),label*0.81+step(0.777, y)*step(y,0.804)*0.53);
    }else{
        // Tea tins and rows of bowls on the food counters.
        float t=(0.899-y)/size;
        float radius=0.327;
        if(style<1.5){
            radius=0.311+0.033*smoothstep(0.76,0.85,t);
            stock=mix(stock,vec3(0.756,0.532,0.254),step(0.819,t));
            stock=mix(stock,vec3(0.851,0.692,0.437),step(0.271,t)*step(t,0.711)*step(x,0.187));
        }else{
            radius=0.185+0.238*fract(t*3.0);
            stock=mix(vec3(0.329,0.519,0.529),vec3(0.84,0.787,0.681),hue);
            stock*=1.0-0.66*step(0.839,fract(t*3.0));
        }
        mask=(1.0-smoothstep(radius-0.018,radius+0.018,x))*step(0.0,t)*step(t,1.0);
        stock*=0.591+0.425*cos(x*4.3);
    }
    mask*=1.0-step(0.909,r);
    vec3 result=mix(back,stock,mask);
    result=mix(result,vec3(0.129,0.061,0.029),step(0.898,y));
    return result;
}

void fragment(){
    int kind=int(UV2.x+0.5);
    float light=UV2.y;
    vec3 albedo=rgb;
    float rough=0.76,met=0.0;
    vec3 glow=vec3(0.0);
    vec2 slope=vec2(0.0);
    vec2 basis_uv=UV;
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    float falloff=1.0-smoothstep(30.0,115.0,length(VERTEX));
    if(kind==1){
        vec3 t=texture(granite,UV/2.55).rgb;
        albedo*=clamp(0.255+3.94*t,vec3(0.295),vec3(1.445));
        slope=texture(granite_n,UV/2.55).rg-0.5;
    }else if(kind==2||kind==4){
        vec2 st=UV/(kind==2?3.03:2.062);
        if(kind==2){
            albedo*=clamp(texture(brick,st).rgb*4.64+0.117,vec3(0.16),vec3(1.62));
            slope=texture(brick_n,st).rg-0.5;
        }else{
            float gray=dot(texture(facade,st).rgb,vec3(0.28,0.57,0.15));
            albedo*=clamp(gray*7.283+0.27,0.439,1.433);
            slope=texture(facade_n,st).rg-0.5;
        }
        float damp=texture(granite,UV*vec2(0.318,0.091)).g;
        float height=fract((at.y-7.0)/7.0);
        float stain=(0.48+0.52*(1.0-smoothstep(0.03,0.38,height)))*smoothstep(0.06,0.33,damp);
        albedo*=mix(vec3(1.0),vec3(0.57,0.645,0.461),stain);
        rough=0.837;
    }else if(kind==3||kind==18){
        vec2 p=UV;
        if(kind==18)p=at.xz;
        basis_uv=p;
        float t=dot(texture(tiles,p/2.73).rgb,vec3(0.26,0.63,0.11));
        albedo*=clamp(t*8.63+0.427,0.32,1.441);
        vec2 st=p/vec2(1.115,0.486);
        st.x+=0.5*mod(floor(st.y),2.0);
        float rand=hash(floor(st));
        albedo*=0.861+0.288*rand;
        albedo*=1.0-0.45*seam(st,vec2(0.007,0.012));
        slope=texture(tiles_n,p/2.73).rg-0.5;
        float wet=texture(granite,p/5.31).g;
        rough=0.476+0.39*wet-night*0.112;
        if(kind==18){
            // Warm reflected light directly below shop signs, cool at the curb.
            float x=abs(fract((at.x-1.0)*0.105)-0.5)*1.7;
            float z=fract((at.z-1064.0)/10.2);
            float roll=1.0-smoothstep(0.034,0.568,abs(z-0.416));
            glow+=albedo*vec3(1.0,0.45,0.132)*night*(0.108+0.766*roll*(1.0-x));
        }
    }else if(kind==5){
        vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
        float reflection=smoothstep(-0.09,0.537,ray.y);
        float variation=0.75+0.25*sin(UV.x*17.12+sin(UV.y*4.6));
        albedo*=0.82+0.253*variation+0.29*reflection;
        glow=rgb*(0.047+night*0.086)*reflection;
        if(light>0.0){
            glow+=vec3(1.0,0.49,0.172)*light*(0.127+night)*variation;
            light=0.0;
        }
        rough=0.258;
        met=0.251;
    }else if(kind==6){
        rough=0.364;
        met=0.57;
        albedo*=0.62+texture(granite,UV/0.656).g*1.77;
    }else if(kind==7){
        rough=0.287;
        met=0.074;
    }else if(kind==9){
        float linen=texture(stucco,UV*vec2(1.375,0.678)).g;
        albedo*=0.678+0.997*linen;
        rough=0.63;
    }else if(kind==10){
        albedo*=clamp(texture(moss,UV/2.11).rgb*5.42+0.22,vec3(0.33),vec3(1.432));
        rough=0.918;
    }else if(kind==11){
        vec2 st=UV/1.664;
        albedo*=clamp(texture(lumber,st).rgb*5.29+0.168,vec3(0.21),vec3(1.384));
        slope=(texture(wood_n,st).rg-0.5)*0.626;
        rough=0.627;
    }else if(kind==12){
        albedo*=clamp(2.437*texture(stucco,UV/3.556).rgb+0.133,vec3(0.36),vec3(1.425));
        albedo*=0.795+0.997*texture(granite,UV*vec2(0.283,0.071)).r;
        rough=0.882;
    }else if(kind==13){
        // Rows of overlapping clay pan tiles follow the roof's own coordinates.
        vec2 row=UV/vec2(0.212,0.294);
        float tile=hash(floor(row));
        float ridges=cos(6.28318*row.x);
        float near=1.0-smoothstep(0.11,0.54,fwidth(row.x));
        albedo*=mix(0.954,0.88+0.227*tile+0.179*ridges,near);
        albedo*=1.0-0.31*seam(row,vec2(0.029,0.042));
        float weather=texture(asphalt,UV/2.166).g;
        albedo*=0.618+3.012*weather;
        slope.x=sin(6.28318*row.x)*near*0.297;
        slope.y=0.032;
        rough=0.541;
    }else if(kind==14){
        vec2 p=UV/vec2(1.443,0.52);
        p.x+=mod(floor(p.y),2.0)*0.45;
        float tone=hash(floor(p));
        float stone=texture(granite,UV/2.6).r;
        albedo*=clamp(3.19*stone+0.335,0.274,1.37)*(0.792+tone*0.31);
        albedo*=1.0-0.536*seam(p,vec2(0.014,0.033));
        slope=texture(granite_n,UV/2.3).rg-0.5;
        rough=0.851;
    }else if(kind==22){
        vec3 direction=mat3(INV_VIEW_MATRIX)*(-VIEW);
        vec2 offset=clamp(vec2(direction.x,-direction.y)/max(0.34,abs(direction.z)),vec2(-1.72),vec2(1.72));
        vec3 product=shelves(UV+offset*0.252+vec2(0.0,0.058),floor(light));
        float shimmer=0.024+0.011*cos(direction.x*15.3)+0.039*smoothstep(-0.11,0.34,-direction.y);
        float edge=pow(1.0-abs(dot(n,VIEW)),3.3);
        vec3 interior=mix(vec3(0.309,0.204,0.098),product,1.0-smoothstep(15.0,57.0,length(VERTEX)));
        albedo=interior*0.68+vec3(0.471,0.581,0.598)*(shimmer+edge*0.104);
        glow=interior*vec3(1.0,0.839,0.618)*fract(light)*(0.218+1.752*night);
        light=0.0;
        rough=0.261;
        met=0.145;
    }else if(kind==19||kind==20||kind==21){
        // Underglaze cobalt brushwork follows the turning of the porcelain.
        float y=UV.y;
        vec2 wobble=texture(stucco,UV*vec2(4.0,1.03)).rg;
        if(kind==19){
            float u=UV.x*9.0;
            vec2 p=vec2(fract(u)-0.5,y-0.525)+(wobble-0.56)*0.043;
            float phase=atan(p.y,p.x+0.00001);
            float petal=0.138+0.046*cos(5.0*phase+0.47);
            float disk=length(p*vec2(1.02,1.37));
            float blossom=1.0-smoothstep(petal-0.02,petal+0.02,disk);
            float vine=abs(p.y-0.154*cos(6.2831853*u));
            float scroll=1.0-smoothstep(0.015,0.037,vine);
            float line=abs(y-0.52);
            float band=1.0-smoothstep(0.021,0.034,abs(line-0.276));
            band+=smoothstep(0.361,0.383,line);
            float pigment=max(max(blossom,band),scroll);
            vec3 blue=mix(vec3(0.009,0.056,0.126),vec3(0.043,0.173,0.291),wobble.r);
            albedo=mix(albedo,blue,clamp(pigment,0.0,1.0));
            albedo=mix(albedo,vec3(0.83,0.689,0.375),1.0-smoothstep(0.032,0.048,disk));
        }
        float edge=pow(1.0-abs(dot(n,VIEW)),3.0);
        vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
        float window=smoothstep(0.904,0.997,dot(reflection,normalize(vec3(0.278,0.511,-0.842))));
        rough=0.203;
        met=0.076;
        if(kind==20){
            albedo*=0.89+0.204*wobble.r;
            rough=0.43;
            window*=0.39;
        }
        float warm=0.865+0.22*max(0.0,reflection.y);
        albedo*=warm;
        glow=vec3(0.209,0.165,0.122)*(window+edge*0.166)*(0.6+night*0.4);
    }else if(kind==17){
        float silk=texture(stucco,UV*vec2(2.7,1.05)).g;
        float ribs=seam(UV*vec2(18.0,1.0),vec2(0.063,0.036));
        float ridges=seam(UV*vec2(1.0,32.0),vec2(0.009,0.135));
        float belly=1.0-abs(2.0*UV.y-1.0);
        albedo*=clamp(0.635+0.78*silk,0.67,1.08);
        albedo*=1.0-0.38*ribs-0.097*ridges;
        albedo.g+=0.047*belly*belly;
        light*=0.462+0.891*belly;
        rough=0.636;
    }else if(kind==16){
        rough=0.172;
        met=0.099;
    }
    if(falloff>0.001&&dot(slope,slope)>0.0000001){
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec2 ax=dFdx(basis_uv),ay=dFdy(basis_uv);
        vec3 s=cross(dy,n)*ax.x+cross(n,dx)*ay.x;
        vec3 t=cross(dy,n)*ax.y+cross(n,dx)*ay.y;
        float h=inversesqrt(max(1e-11,max(dot(s,s),dot(t,t))));
        n=normalize(n+(s*slope.x+t*slope.y)*h*falloff*1.51);
    }
    NORMAL=n;
    ALBEDO=albedo;
    METALLIC=met;
    ROUGHNESS=rough;
    EMISSION=glow+albedo*(light<0.0?-light:light*night);
}
