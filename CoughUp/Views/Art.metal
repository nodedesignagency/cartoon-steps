#include <metal_stdlib>
using namespace metal;

// Josh's net of triangles, moved by his bones, and the things that fall out of him.
// tools/preview/preview.html has the same in GLSL: change both.

struct NetPoint {
    packed_float2 rest;     // where it was drawn, in the drawing's points
    packed_float2 art;      // where it is on the picture, from 0 to 1
    packed_float4 on;       // which four bones it follows
    packed_float4 share;    // and how much of each
};

struct NetBone {
    float4 root;            // where the bone turns now, how far it's turned, how far it's stretched
    float4 home;            // where it turned when he was drawn, and the way it pointed
};

struct Page {
    float2 origin;          // the drawing's corner, on the screen
    float2 size;            // the screen
    float2 art;             // the picture's size
    float scale;
    float cover;            // the arm is hidden above this
    float beat;             // the line is redrawn eight times a second
    float boil;             // by how much
    float opacity;
    float spare;
};

struct Squash {
    float4 towards;         // the point he's squashed towards, and by how much across and down
};

struct Bit {
    float4 place;           // where its middle is, how it's turned, how squashed it is
    float4 shape;           // how wide and tall, and how far its foot is from its middle
};

struct Speck {
    float4 position [[position]];
    float2 art;
    float2 page;
    float arm;
};

static float2 turned(float2 p, float2 half_turn) {
    float c = half_turn.x * half_turn.x - half_turn.y * half_turn.y;
    float s = 2.0 * half_turn.x * half_turn.y;
    return float2(p.x * c - p.y * s, p.x * s + p.y * c);
}

static float4 onScreen(float2 p, constant Page &page) {
    float2 q = (page.origin + p * page.scale) / page.size;
    return float4(q.x * 2.0 - 1.0, 1.0 - q.y * 2.0, 0.0, 1.0);
}

/// Turns are blended as turns, not as a mix of where things end up, or his joints would pinch.
vertex Speck netVertex(uint index [[vertex_id]],
                       const device NetPoint *net [[buffer(0)]],
                       constant NetBone *bones [[buffer(1)]],
                       constant Page &page [[buffer(2)]],
                       constant Squash &squash [[buffer(3)]]) {
    NetPoint point = net[index];
    float2 rest = float2(point.rest);
    float4 on = float4(point.on), share = float4(point.share);
    float2 turn = float2(0.0), move = float2(0.0), spot = float2(0.0);
    float arm = 0.0;
    for (int i = 0; i < 4; i++) {
        NetBone bone = bones[int(on[i] + 0.5)];
        float2 home = bone.home.xy, along = bone.home.zw;
        float2 q = float2(cos(bone.root.z * 0.5), sin(bone.root.z * 0.5));
        float2 go = bone.root.xy - turned(home, q);
        turn += share[i] * q;
        move += share[i] * float2(go.x * q.x + go.y * q.y, go.y * q.x - go.x * q.y);
        spot += share[i] * (rest + along * dot(rest - home, along) * (bone.root.w - 1.0));
        if (on[i] < 0.5) { arm += share[i]; }
    }
    float size = length(turn);
    turn /= size;
    move /= size;

    Speck out;
    out.page = turned(spot, turn) + float2(move.x * turn.x - move.y * turn.y, move.x * turn.y + move.y * turn.x);
    out.page = squash.towards.xy + (out.page - squash.towards.xy) * squash.towards.zw;
    out.position = onScreen(out.page, page);
    out.art = float2(point.art);
    out.arm = arm;
    return out;
}

vertex Speck bitVertex(uint index [[vertex_id]],
                       constant Bit &bit [[buffer(0)]],
                       constant Page &page [[buffer(2)]]) {
    float2 corner = float2(float(index & 1), float(index >> 1));
    float2 p = (corner - 0.5) * bit.shape.xy;
    float c = cos(bit.place.z), s = sin(bit.place.z), squash = bit.place.w, foot = bit.shape.z;
    p = float2(p.x * c - p.y * s, p.x * s + p.y * c);
    p = float2(p.x * (1.0 + 0.16 * squash), foot + (p.y - foot) * (1.0 - 0.24 * squash));

    Speck out;
    out.page = bit.place.xy + p;
    out.position = onScreen(out.page, page);
    out.art = corner;
    out.arm = 0.0;
    return out;
}

static float hash(float2 p, float beat) {
    p = fract(p * float2(0.1031, 0.1030) + beat * 0.137);
    p += dot(p, p.yx + 33.33);
    return fract((p.x + p.y) * p.x);
}

static float wander(float2 p, float beat) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float top = mix(hash(i, beat), hash(i + float2(1.0, 0.0), beat), f.x);
    float bottom = mix(hash(i + float2(0.0, 1.0), beat), hash(i + float2(1.0, 1.0), beat), f.x);
    return mix(top, bottom, f.y) - 0.5;
}

fragment float4 artFragment(Speck in [[stage_in]],
                            texture2d<float> art [[texture(0)]],
                            constant Page &page [[buffer(2)]]) {
    if (in.arm > 0.5 && in.page.y < page.cover) { discard_fragment(); }
    constexpr sampler ink(filter::linear, mip_filter::linear, address::clamp_to_edge, max_anisotropy(4));
    float2 q = in.art * page.art / 46.0;
    float2 off = float2(wander(q, page.beat), wander(q + 71.0, page.beat)) * page.boil / page.art;
    return art.sample(ink, in.art + off) * page.opacity;
}
