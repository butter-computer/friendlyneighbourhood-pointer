#include <metal_stdlib>
using namespace metal;

// Metal equivalents of Tagalong render.js VERT, BLUR and COMP.
// A packed part is fifteen float4s. All matrices use column-major storage.
struct Part {
    float4x4 local, parent;
    float4 turn, origin, pivot, color, jelly, contact, tip;
};
struct Out { float4 pos [[position]]; float4 color; };
vertex Out body(uint i [[vertex_id]], device const float4 *vertices [[buffer(0)]],
                device const Part *parts [[buffer(1)]]) {
    float4 v=vertices[i];
    device const Part& b=parts[uint(v.w)];
    if (b.color.a==0) return {float4(2,2,2,1),float4(0)};
    float3 p=(b.local*float4(v.xyz,1)).xyz;
    float d=length(p);
    if (b.color.a>1) {
        float w=smoothstep(b.origin.w,b.pivot.w,d);
        float a=b.turn.w*w, c=cos(a);
        float3 k=b.turn.xyz;
        p=p*c+cross(k,p)*sin(a)+k*dot(k,p)*(1-c);
        p=(b.parent*float4(p+mix(b.origin.xyz,b.pivot.xyz,w),1)).xyz;
    }
    float h=max(p.y,0.f);
    p.xz+=b.jelly.xy*(h*h/(h+0.9));
    p.y*=b.jelly.z;
    p.xz*=1+(1-b.jelly.z)*0.5;
    p.x+=sin(h*2.4)*b.jelly.w*h*0.4;
    float2 screen=float2(p.x,(p.y-1.12)*cos(0.36f)-p.z*sin(0.36f))/(2.05*4/3);
    float depth=0.5-((p.y-1.12)*sin(0.36f)+p.z*cos(0.36f))/16;
    if (b.contact.z>0) {
        float w=smoothstep(0.015f,b.contact.z,d);
        float2 delta=b.contact.xy+(screen*float2(80,-80)-b.tip.xy)*float2(0.21,-0.13)*b.contact.w;
        screen+=w*delta/float2(80,-80);
        depth-=0.025*b.tip.z*w*w;
    }
    return {float4(screen,depth,1),float4(b.color.rgb,1)};
}
fragment float4 coat(Out in [[stage_in]]) { return in.color; }

constexpr sampler linearSampler(coord::normalized, address::clamp_to_edge, filter::linear);
kernel void blur(texture2d<float,access::sample> src [[texture(0)]],
                 texture2d<float,access::write> dst [[texture(1)]],
                 constant float2& dir [[buffer(0)]], uint2 i [[thread_position_in_grid]]) {
    float2 uv=(float2(i)+0.5)/float(dst.get_width());
    float4 a=0;
    float s=0;
    for (int j=-10;j<=10;j++) {
        float w=exp(-float(j*j)/40);
        a+=src.sample(linearSampler,uv+dir*float(j))*w;
        s+=w;
    }
    dst.write(a/s,i);
}
kernel void melt(texture2d<float,access::sample> coat [[texture(0)]],
                 texture2d<float,access::sample> soft [[texture(1)]],
                 texture2d<float,access::write> dst [[texture(2)]], uint2 i [[thread_position_in_grid]]) {
    float2 uv=(float2(i)+0.5)/float(dst.get_width());
    float4 c=coat.sample(linearSampler,uv), near=soft.sample(linearSampler,uv);
    float fill=smoothstep(0.515f,0.535f,near.a), al=max(c.a,fill);
    float3 col=c.rgb/max(c.a,0.001f);
    if (c.a<0.98 && fill>c.a) {
        float3 pick=near.rgb/max(near.a,0.001f);
        bool found=false;
        for (int r=1;r<=8 && !found;r++) for (int j=0;j<12;j++) {
            float a=float(j)*0.5235988;
            float4 q=coat.sample(linearSampler,uv+float2(cos(a),sin(a))*(r*0.055*0.75/8));
            if (q.a>0.95) { pick=q.rgb; found=true; break; }
        }
        col=mix(pick,col,c.a);
    }
    dst.write(float4(col*al,al),i);
}

// Average exactly four samples in premultiplied space at native pixel size.
kernel void resolveFrame(texture2d<float,access::sample> src [[texture(0)]],
                         texture2d<float,access::write> dst [[texture(1)]],
                         uint2 i [[thread_position_in_grid]]) {
    dst.write(src.sample(linearSampler,(float2(i)+0.5)/float(dst.get_width())),i);
}
